import Foundation
import Security

/// Keychain-backed token storage. kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly.
/// Access token in memory only after load; refresh token never leaves Keychain except to the auth endpoint.
actor TokenStore {
    private let keychain: KeychainStore
    private(set) var accessToken: String?
    init(keychain: KeychainStore) { self.keychain = keychain }
    func save(access: String, refresh: String) async {
        accessToken = access
        keychain.set(refresh, forKey: "refresh_token")
    }
    func clear() async { accessToken = nil; keychain.delete(forKey: "refresh_token") }
}
final class KeychainStore: Sendable {
    func set(_ value: String, forKey key: String) { /* SecItemAdd / SecItemUpdate — Phase 3 */ }
    func get(_ key: String) -> String? { nil }
    func delete(forKey key: String) { /* SecItemDelete */ }
}
final class DiskCache: Sendable { /* NSCache + FileManager, offline tiles / last-known stations */ }
