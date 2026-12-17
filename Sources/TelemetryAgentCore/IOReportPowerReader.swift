import Foundation
import IOKit

/// Sudoless package-power reader over the private IOReport "Energy Model"
/// group. Energy counters are cumulative; two snapshots give average watts.
/// Every failure path returns `nil` rather than guessing.
final class IOReportPowerReader: @unchecked Sendable {
    private typealias CopyChannelsFn = @convention(c) (CFString, CFString?, UInt64, UInt64, UInt64) -> Unmanaged<CFMutableDictionary>?
    private typealias CreateSubscriptionFn = @convention(c) (UnsafeMutableRawPointer?, CFMutableDictionary, UnsafeMutablePointer<Unmanaged<CFMutableDictionary>?>?, UInt64, UnsafeMutableRawPointer?) -> Unmanaged<CFTypeRef>?
    private typealias CreateSamplesFn = @convention(c) (CFTypeRef, CFMutableDictionary, UnsafeMutableRawPointer?) -> Unmanaged<CFDictionary>?
    private typealias CreateDeltaFn = @convention(c) (CFDictionary, CFDictionary, UnsafeMutableRawPointer?) -> Unmanaged<CFDictionary>?
    private typealias GetStringFn = @convention(c) (CFDictionary) -> Unmanaged<CFString>?
    private typealias GetIntFn = @convention(c) (CFDictionary, Int32) -> Int64

    private let createSamples: CreateSamplesFn
    private let createDelta: CreateDeltaFn
    private let getGroup: GetStringFn
    private let getName: GetStringFn
    private let getUnit: GetStringFn
    private let getInteger: GetIntFn

    private let subscription: CFTypeRef
    private let channels: CFMutableDictionary
    private let lock = NSLock()
    private var previousSample: CFDictionary?
    private var previousUptime: TimeInterval?

    init?() {
        guard let handle = dlopen("/usr/lib/libIOReport.dylib", RTLD_NOW) else { return nil }
        func symbol<T>(_ name: String, _ type: T.Type) -> T? {
            guard let pointer = dlsym(handle, name) else { return nil }
            return unsafeBitCast(pointer, to: T.self)
        }
        guard let copyChannels = symbol("IOReportCopyChannelsInGroup", CopyChannelsFn.self),
              let createSubscription = symbol("IOReportCreateSubscription", CreateSubscriptionFn.self),
              let createSamples = symbol("IOReportCreateSamples", CreateSamplesFn.self),
              let createDelta = symbol("IOReportCreateSamplesDelta", CreateDeltaFn.self),
              let getGroup = symbol("IOReportChannelGetGroup", GetStringFn.self),
              let getName = symbol("IOReportChannelGetChannelName", GetStringFn.self),
              let getUnit = symbol("IOReportChannelGetUnitLabel", GetStringFn.self),
              let getInteger = symbol("IOReportSimpleGetIntegerValue", GetIntFn.self),
              let rawChannels = copyChannels("Energy Model" as CFString, nil, 0, 0, 0)
        else { return nil }
        let channels = rawChannels.takeRetainedValue()
        var subscribed: Unmanaged<CFMutableDictionary>?
        guard let subscription = createSubscription(nil, channels, &subscribed, 0, nil)?.takeRetainedValue() else {
            return nil
        }
        self.subscription = subscription
        self.channels = subscribed?.takeRetainedValue() ?? channels
        self.createSamples = createSamples
        self.createDelta = createDelta
        self.getGroup = getGroup
        self.getName = getName
        self.getUnit = getUnit
        self.getInteger = getInteger
        // Prime the subscription so the first HTTP request does not pay the
        // first-sample cost.
        _ = watts()
    }

    /// Average package power over the interval since the previous call.
    func watts() -> Double? {
        lock.lock()
        defer { lock.unlock() }

        guard let sample = createSamples(subscription, channels, nil)?.takeRetainedValue() else {
            return nil
        }
        let now = ProcessInfo.processInfo.systemUptime
        defer {
            previousSample = sample
            previousUptime = now
        }
        guard let previousSample, let previousUptime, now > previousUptime else { return nil }
        guard let delta = createDelta(previousSample, sample, nil)?.takeRetainedValue() else { return nil }
        guard let entries = (delta as NSDictionary)["IOReportChannels"] as? NSArray else { return nil }

        var energy: [String: Double] = [:]
        for case let entry as NSDictionary in entries {
            let channel = unsafeBitCast(entry, to: CFDictionary.self)
            guard let group = getGroup(channel)?.takeUnretainedValue() as String?,
                  group == "Energy Model"
            else { continue }
            let name = getName(channel)?.takeUnretainedValue() as String? ?? ""
            let unit = getUnit(channel)?.takeUnretainedValue() as String? ?? ""
            let joules = Double(getInteger(channel, 0)) * Self.joulesPerUnit(unit)
            energy[name, default: 0] += joules
            if Self.debug { FileHandle.standardError.write(Data("power: \(name) unit=\(unit) joules=\(joules)\n".utf8)) }
        }

        func pick(_ names: [String]) -> Double? {
            for name in names where energy[name] != nil { return energy[name] }
            return nil
        }
        let parts = [
            pick(["CPU Energy", "CPU"]),
            pick(["GPU Energy", "GPU"]),
            pick(["ANE Energy", "ANE", "ANE0"]),
        ].compactMap { $0 }
        guard parts.isEmpty == false else { return nil }
        let watts = parts.reduce(0, +) / (now - previousUptime)
        if Self.debug { FileHandle.standardError.write(Data("power: parts=\(parts) watts=\(watts)\n".utf8)) }
        return watts.isFinite && watts > 0 ? watts : nil
    }

    private static let debug = ProcessInfo.processInfo.environment["TELEMETRY_POWER_DEBUG"] != nil

    private static func joulesPerUnit(_ unit: String) -> Double {
        switch unit.lowercased() {
        case "mj": return 1e-3
        case "uj", "µj": return 1e-6
        case "nj": return 1e-9
        case "j": return 1
        default: return 1e-3
        }
    }
}
