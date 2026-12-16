import Foundation
import Security

/// API keys, from the environment or the Keychain.
public enum Secrets {
    static let service = "woodox"
    public static func get(_ env: String) -> String? {
        if let v = ProcessInfo.processInfo.environment[env], !v.isEmpty { return v }
        let q: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: env, kSecReturnData: true]
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
    public static func set(_ env: String, _ value: String) -> Bool {
        let q: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: env]
        SecItemDelete(q as CFDictionary)
        return SecItemAdd(q.merging([kSecValueData: Data(value.utf8)]) { $1 } as CFDictionary, nil) == errSecSuccess
    }
}
