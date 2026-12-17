import Foundation
import IOKit

/// Reads total system power from AppleSMC in user space.
///
/// The SMC user-client struct is 80 bytes. Its `UInt32` fields are native
/// endian; storing the fourcc big-endian (a common mistake) makes every key
/// lookup fail with 0x84. `PSTR` is system total power and `PDTR` is DC-in;
/// both are `flt ` values on Apple Silicon.
final class SMCPowerReader: @unchecked Sendable {
    private var connection: io_connect_t = 0
    private let lock = NSLock()
    private var keyInfoCache: [String: (size: UInt32, type: UInt32)] = [:]

    private static let keyInfoOffset = 28
    private static let typeOffset = 32
    private static let resultOffset = 40
    private static let commandOffset = 42
    private static let bytesOffset = 48

    init?() {
        let service = IOServiceGetMatchingService(
            kIOMainPortDefault,
            IOServiceMatching("AppleSMC")
        )
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        guard IOServiceOpen(service, mach_task_self_, 0, &connection) == KERN_SUCCESS else {
            return nil
        }
    }

    deinit {
        if connection != 0 { IOServiceClose(connection) }
    }

    /// Total system power in watts, preferring PSTR and falling back to PDTR.
    func watts() -> Double? {
        lock.lock()
        defer { lock.unlock() }

        for key in ["PSTR", "PDTR"] {
            guard let (type, bytes) = read(key), type == Self.fourcc("flt "), bytes.count == 4 else {
                continue
            }
            let bits = bytes.withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) }
            let value = Double(Float(bitPattern: bits))
            if value.isFinite, value > 0.1, value < 1_000 {
                return value
            }
        }
        return nil
    }

    private func read(_ key: String) -> (UInt32, [UInt8])? {
        guard let info = keyInfo(key) else { return nil }
        var input = [UInt8](repeating: 0, count: 80)
        Self.putU32(&input, 0, Self.fourcc(key))
        Self.putU32(&input, Self.keyInfoOffset, info.size)
        input[Self.commandOffset] = 5 // read key

        guard let output = call(input), output[Self.resultOffset] == 0 else { return nil }
        let size = Int(info.size)
        guard size > 0, size <= 32 else { return nil }
        return (info.type, Array(output[Self.bytesOffset..<(Self.bytesOffset + size)]))
    }

    private func keyInfo(_ key: String) -> (size: UInt32, type: UInt32)? {
        if let cached = keyInfoCache[key] { return cached }
        var input = [UInt8](repeating: 0, count: 80)
        Self.putU32(&input, 0, Self.fourcc(key))
        input[Self.commandOffset] = 9 // key info

        guard let output = call(input), output[Self.resultOffset] == 0 else { return nil }
        let size = Self.getU32(output, Self.keyInfoOffset)
        let type = Self.getU32(output, Self.typeOffset)
        guard size > 0, size <= 32 else { return nil }
        keyInfoCache[key] = (size, type)
        return (size, type)
    }

    private func call(_ input: [UInt8]) -> [UInt8]? {
        var output = [UInt8](repeating: 0, count: 80)
        var outputSize = 80
        let result = input.withUnsafeBytes { inputBytes in
            output.withUnsafeMutableBytes { outputBytes in
                IOConnectCallStructMethod(
                    connection,
                    2,
                    inputBytes.baseAddress,
                    80,
                    outputBytes.baseAddress,
                    &outputSize
                )
            }
        }
        return result == KERN_SUCCESS ? output : nil
    }

    private static func fourcc(_ value: String) -> UInt32 {
        value.utf8.reduce(0) { ($0 << 8) | UInt32($1) }
    }

    private static func putU32(_ buffer: inout [UInt8], _ offset: Int, _ value: UInt32) {
        buffer.withUnsafeMutableBytes {
            $0.storeBytes(of: value, toByteOffset: offset, as: UInt32.self)
        }
    }

    private static func getU32(_ buffer: [UInt8], _ offset: Int) -> UInt32 {
        buffer.withUnsafeBytes {
            $0.load(fromByteOffset: offset, as: UInt32.self)
        }
    }
}
