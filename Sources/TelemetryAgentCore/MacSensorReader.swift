import Foundation
import IOKit

/// Reads the sensors macOS exposes without a privileged helper:
/// - GPU utilisation from the IOAccelerator performance statistics
/// - SoC/PMU temperature from the AppleVendor HID temperature sensors
/// - GPU/package power from IOReport's Energy Model where available
///
/// Package-wide system power still needs a privileged SMC helper, so the UI
/// labels the local value as GPU power rather than inventing a total.
final class MacSensorReader: @unchecked Sendable {
    private typealias CreateFn = @convention(c) (CFAllocator?) -> OpaquePointer?
    private typealias CopyServicesFn = @convention(c) (OpaquePointer?) -> CFArray?
    private typealias CopyPropertyFn = @convention(c) (OpaquePointer?, CFString) -> CFTypeRef?
    private typealias CopyEventFn = @convention(c) (OpaquePointer?, Int64, Int32, Int64) -> OpaquePointer?
    private typealias GetFloatFn = @convention(c) (OpaquePointer?, Int32) -> Double

    private let create: CreateFn?
    private let copyServices: CopyServicesFn?
    private let copyProperty: CopyPropertyFn?
    private let copyEvent: CopyEventFn?
    private let getFloat: GetFloatFn?
    private let powerReader = IOReportPowerReader()
    private let smcPower = SMCPowerReader()

    init() {
        let handle = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW)
        func symbol<T>(_ name: String, _ type: T.Type) -> T? {
            guard let pointer = dlsym(handle, name) else { return nil }
            return unsafeBitCast(pointer, to: T.self)
        }
        create = symbol("IOHIDEventSystemClientCreate", CreateFn.self)
        copyServices = symbol("IOHIDEventSystemClientCopyServices", CopyServicesFn.self)
        copyProperty = symbol("IOHIDServiceClientCopyProperty", CopyPropertyFn.self)
        copyEvent = symbol("IOHIDServiceClientCopyEvent", CopyEventFn.self)
        getFloat = symbol("IOHIDEventGetFloatValue", GetFloatFn.self)
    }

    func packagePowerWatts() -> Double? {
        // PSTR/PDTR are true system/DC-in power and work unprivileged for this
        // unsandboxed agent. IOReport is only a component-energy fallback.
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

        var service = IOIteratorNext(iterator)
        while service != 0 {
            defer {
                IOObjectRelease(service)
                service = IOIteratorNext(iterator)
            }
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
        return nil
    }

    /// Hottest PMU die sensor (`tdev*`/`tdie*`). Returns Celsius. The client is
    /// created per read and released immediately; a long-lived client can stop
    /// returning services after the HID event system refreshes.
    func temperatureCelsius() -> Int16? {
        guard let create, let copyServices, let copyProperty, let copyEvent, let getFloat,
              let client = create(kCFAllocatorDefault)
        else { return nil }
        defer { Unmanaged<AnyObject>.fromOpaque(UnsafeRawPointer(client)).release() }

        guard let array = copyServices(client) else { return nil }
        let count = CFArrayGetCount(array)
        var hottest: Double?
        for index in 0..<count {
            let service = unsafeBitCast(CFArrayGetValueAtIndex(array, index), to: OpaquePointer.self)
            guard let product = copyProperty(service, "Product" as CFString) as? String,
                  product.hasPrefix("PMU tdie") || product.hasPrefix("PMU tdev")
            else { continue }
            guard let event = copyEvent(service, 15, 0, 0) else { continue }
            let value = getFloat(event, Int32(15 << 16))
            guard value.isFinite, value > 0, value < 150 else { continue }
            hottest = max(hottest ?? value, value)
        }
        guard let hottest else { return nil }
        return Int16(hottest.rounded())
    }
}
