import Foundation
import Security

/// Small values that must not leave this phone (no iCloud sync, no backup to another device).
nonisolated enum Keychain {
    private static func query(_ key: String) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: "com.batuhan.overload.chatgpt", kSecAttrAccount: key]
    }

    static func data(_ key: String) -> Data? {
        var item = query(key)
        item[kSecReturnData] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(item as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    @discardableResult
    static func set(_ data: Data, for key: String) -> Bool {
        let change = [kSecValueData: data] as CFDictionary
        if SecItemUpdate(query(key) as CFDictionary, change) == errSecSuccess { return true }
        var item = query(key)
        item[kSecValueData] = data
        item[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    static func remove(_ key: String) { SecItemDelete(query(key) as CFDictionary) }
}
