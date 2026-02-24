import Foundation
import Security

final class KeychainService {
  static let shared = KeychainService(service: "com.chaspy.flux")

  private let service: String

  init(service: String) {
    self.service = service
  }

  func set(_ value: String, for account: String) throws {
    let data = Data(value.utf8)
    let query: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: service,
      kSecAttrAccount: account
    ]

    let status = SecItemCopyMatching(query as CFDictionary, nil)
    switch status {
    case errSecSuccess:
      let attributes: [CFString: Any] = [kSecValueData: data]
      let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
      guard updateStatus == errSecSuccess else {
        throw FluxError.keychainError(status: updateStatus)
      }
    case errSecItemNotFound:
      var createQuery = query
      createQuery[kSecValueData] = data
      let addStatus = SecItemAdd(createQuery as CFDictionary, nil)
      guard addStatus == errSecSuccess else {
        throw FluxError.keychainError(status: addStatus)
      }
    default:
      throw FluxError.keychainError(status: status)
    }
  }

  func get(_ account: String) throws -> String? {
    let query: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: service,
      kSecAttrAccount: account,
      kSecReturnData: true,
      kSecMatchLimit: kSecMatchLimitOne
    ]

    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    switch status {
    case errSecSuccess:
      guard
        let data = item as? Data,
        let value = String(data: data, encoding: .utf8)
      else {
        return nil
      }
      return value
    case errSecItemNotFound:
      return nil
    default:
      throw FluxError.keychainError(status: status)
    }
  }

  func delete(_ account: String) throws {
    let query: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: service,
      kSecAttrAccount: account
    ]

    let status = SecItemDelete(query as CFDictionary)
    guard status == errSecSuccess || status == errSecItemNotFound else {
      throw FluxError.keychainError(status: status)
    }
  }
}
