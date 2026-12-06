//
//  UserProfile.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 25/11/2026.
//

import Foundation

public struct UserProfile: Equatable, Codable {
    public var id: UUID?
    public var name: String
    public var phone: String
    public var avatarURL: String?
    public var avatarData: Data?
    public var isRegistered: Bool
    
    enum CodingKeys: String, CodingKey {
        case id
        case name = "full_name"
        case phone
        case avatarURL = "avatar_url"
    }
    
    public init(
        id: UUID? = nil,
        name: String = "",
        phone: String = "",
        avatarURL: String? = nil,
        avatarData: Data? = nil,
        isRegistered: Bool = false
    ) {
        self.id = id
        self.name = name
        self.phone = phone
        self.avatarURL = avatarURL
        self.avatarData = avatarData
        self.isRegistered = isRegistered
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id)
        self.name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        self.phone = try container.decodeIfPresent(String.self, forKey: .phone) ?? ""
        self.avatarURL = try container.decodeIfPresent(String.self, forKey: .avatarURL)
        self.avatarData = nil
        self.isRegistered = !self.name.isEmpty
    }
    
    public var initials: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "?" }
        let components = trimmed.components(separatedBy: " ").filter { !$0.isEmpty }
        if components.count >= 2, let first = components[0].first, let second = components[1].first {
            return "\(first)\(second)".uppercased()
        } else if let single = components.first?.prefix(2) {
            return String(single).uppercased()
        }
        return "?"
    }
}
