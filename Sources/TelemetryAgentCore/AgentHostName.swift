import Foundation
import SystemConfiguration

/// The host label served in `stat` lines and `/healthz`.
///
/// Clients already store `<lowercased LocalHostName>.local` (e.g.
/// `example-mac.local`), so the label must keep that exact form. It is read
/// from the local configuration store, never from a reverse-DNS/mDNS lookup:
/// `gethostname()` alone is not usable because Tailscale or DHCP may set it to
/// another domain (`example-mac.<tailnet>.ts.net`); only its first label is
/// used, as a fallback.
public enum AgentHostName {
    public static func resolve() -> String? {
        resolve(
            localHostName: SCDynamicStoreCopyLocalHostName(nil) as String?,
            systemHostName: systemHostName()
        )
    }

    static func resolve(localHostName: String?, systemHostName: String?) -> String? {
        let candidates = [
            localHostName,
            systemHostName?.split(separator: ".", omittingEmptySubsequences: false).first.map(String.init),
        ]
        guard let label = candidates
            .compactMap({ $0?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
            .first(where: { $0.isEmpty == false && $0 != "localhost" })
        else { return nil }
        let name = label + ".local"
        return isValidStatHost(name) ? name : nil
    }

    /// Mirrors `StatLineParser`'s host rule so clients never reject the line.
    static func isValidStatHost(_ name: String) -> Bool {
        guard (1...63).contains(name.utf8.count) else { return false }
        return name.utf8.allSatisfy { byte in
            (byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "z"))
                || (byte >= UInt8(ascii: "A") && byte <= UInt8(ascii: "Z"))
                || (byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9"))
                || byte == UInt8(ascii: "-") || byte == UInt8(ascii: "_") || byte == UInt8(ascii: ".")
        }
    }

    private static func systemHostName() -> String? {
        var buffer = [CChar](repeating: 0, count: Int(MAXHOSTNAMELEN) + 1)
        guard gethostname(&buffer, buffer.count - 1) == 0 else { return nil }
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        return String(validating: bytes, as: UTF8.self)
    }
}
