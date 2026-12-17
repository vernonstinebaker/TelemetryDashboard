import Foundation
import IOKit

/// Reads the sensors macOS exposes without a privileged helper:
/// - GPU utilisation from the IOAccelerator performance statistics
/// - SoC/PMU temperature from the AppleVendor HID temperature sensors
/// - total system power from AppleSMC, with IOReport's Energy Model as fallback
///
/// Not thread-safe: `MacSystemSampler` serialises every call under its lock.
final class MacSensorReader: @unchecked Sendable {
    // Every Create/Copy function returns +1; take those results with
    // `takeRetainedValue()` so ARC releases them on every path.
    private typealias CreateFn = @convention(c) (CFAllocator?) -> Unmanaged<CFTypeRef>?
    private typealias SetMatchingFn = @convention(c) (CFTypeRef, CFDictionary) -> Void
    private typealias CopyServicesFn = @convention(c) (CFTypeRef) -> Unmanaged<CFArray>?
    private typealias CopyPropertyFn = @convention(c) (CFTypeRef, CFString) -> Unmanaged<CFTypeRef>?
    private typealias CopyEventFn = @convention(c) (CFTypeRef, Int64, Int32, Int64) -> Unmanaged<CFTypeRef>?
    private typealias GetFloatFn = @convention(c) (CFTypeRef, Int32) -> Double

    private static let temperatureEventType: Int64 = 15

    private let create: CreateFn?
    private let setMatching: SetMatchingFn?
    private let copyServices: CopyServicesFn?
    private let copyProperty: CopyPropertyFn?
    private let copyEvent: CopyEventFn?
    private let getFloat: GetFloatFn?
    /// AppleVendor page, temperature-sensor usage: ~70 services instead of ~230.
    private let temperatureMatching = [
        "PrimaryUsagePage": 0xFF00,
        "PrimaryUsage": 5,
    ] as CFDictionary
    private let smcPower = SMCPowerReader()
    private lazy var powerReader = IOReportPowerReader()

    init() {
        let handle = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW)
        func symbol<T>(_ name: String, _ type: T.Type) -> T? {
            guard let pointer = dlsym(handle, name) else { return nil }
            return unsafeBitCast(pointer, to: T.self)
        }
        create = symbol("IOHIDEventSystemClientCreate", CreateFn.self)
        setMatching = symbol("IOHIDEventSystemClientSetMatching", SetMatchingFn.self)
        copyServices = symbol("IOHIDEventSystemClientCopyServices", CopyServicesFn.self)
        copyProperty = symbol("IOHIDServiceClientCopyProperty", CopyPropertyFn.self)
        copyEvent = symbol("IOHIDServiceClientCopyEvent", CopyEventFn.self)
        getFloat = symbol("IOHIDEventGetFloatValue", GetFloatFn.self)
    }

    func packagePowerWatts() -> Double? {
        // PSTR/PDTR are true system/DC-in power and work unprivileged for this
        // unsandboxed agent. IOReport is only a component-energy fallback and is
        // not subscribed unless SMC fails.
        smcPower?.watts() ?? powerReader?.watts()
    }

    func gpuUtilization() -> UInt8? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(
            kIOMainPortDefault,
            IOServiceMatching("IOAccelerator"),
            &iterator
        ) == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }

        while true {
            let service = IOIteratorNext(iterator)
            guard service != 0 else { return nil }
            defer { IOObjectRelease(service) }
            guard let property = IORegistryEntryCreateCFProperty(
                service,
                "PerformanceStatistics" as CFString,
                kCFAllocatorDefault,
                0
            )?.takeRetainedValue() as? [String: Any],
                let utilization = property["Device Utilization %"] as? Int
            else { continue }
            return UInt8(clamping: utilization)
        }
    }

    /// Hottest PMU die sensor (`tdev*`/`tdie*`). Returns Celsius. The client is
    /// created per read and released immediately; a long-lived client can stop
    /// returning services after the HID event system refreshes.
    func temperatureCelsius() -> Int16? {
        guard let create, let copyServices, let copyProperty, let copyEvent, let getFloat,
              let client = create(kCFAllocatorDefault)?.takeRetainedValue()
        else { return nil }

        let hottest: Double? = withExtendedLifetime(client) {
            setMatching?(client, temperatureMatching)
            guard let services = copyServices(client)?.takeRetainedValue() else { return nil }
            var hottest: Double?
            for index in 0..<CFArrayGetCount(services) {
                // Array elements are borrowed (+0), never released here.
                guard let element = CFArrayGetValueAtIndex(services, index) else { continue }
                let service = Unmanaged<CFTypeRef>.fromOpaque(element).takeUnretainedValue()
                guard let product = copyProperty(service, "Product" as CFString)?
                    .takeRetainedValue() as? String,
                    product.hasPrefix("PMU tdie") || product.hasPrefix("PMU tdev"),
                    let event = copyEvent(service, Self.temperatureEventType, 0, 0)?.takeRetainedValue()
                else { continue }
                let value = getFloat(event, Int32(Self.temperatureEventType << 16))
                guard value.isFinite, value > 0, value < 150 else { continue }
                hottest = max(hottest ?? value, value)
            }
            return hottest
        }
        guard let hottest else { return nil }
        return Int16(hottest.rounded())
    }
}
