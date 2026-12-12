//
//  AuthService.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 06/12/2026.
//

import Foundation
import Supabase

final class AuthService {
    static let shared = AuthService()
    private let client = SupabaseManager.shared.client
    
    private init() {}
    
    var currentUserId: UUID? {
        client.auth.currentUser?.id
    }
    
    func signUp(email: String, password: String, fullName: String, phone: String) async throws -> UserProfile {
        let authResponse = try await client.auth.signUp(email: email, password: password)
        let userId = authResponse.user.id
        
        struct ProfileInsert: Encodable {
            let id: UUID
            let full_name: String
            let phone: String
        }
        
        try await client
            .from("profiles")
            .insert(ProfileInsert(id: userId, full_name: fullName, phone: phone))
            .execute()
        
        return UserProfile(id: userId, name: fullName, phone: phone, isRegistered: true)
    }
    
    func signIn(email: String, password: String) async throws -> UserProfile {
        try await client.auth.signIn(email: email, password: password)
        return try await fetchCurrentProfile() ?? UserProfile(isRegistered: true)
    }
    
    func fetchCurrentProfile() async throws -> UserProfile? {
        guard let user = client.auth.currentUser else { return nil }
        let profile: UserProfile = try await client
            .from("profiles")
            .select()
            .eq("id", value: user.id)
            .single()
            .execute()
            .value
        return profile
    }
    
    func updateProfile(
        fullName: String,
        phone: String,
        avatarData: Data?,
        removeAvatar: Bool
    ) async throws -> UserProfile {
        guard let userId = client.auth.currentUser?.id else {
            throw NSError(
                domain: "Auth",
                code: 401,
                userInfo: [NSLocalizedDescriptionKey: "Not logged in."]
            )
        }

        let folder = userId.uuidString.lowercased()
        var finalAvatarURL: String? = nil

        if removeAvatar {
            if let existingFiles = try? await client.storage.from("avatars").list(path: folder),
               !existingFiles.isEmpty {
                let pathsToDelete = existingFiles.map { "\(folder)/\($0.name)" }
                _ = try? await client.storage.from("avatars").remove(paths: pathsToDelete)
            }
            finalAvatarURL = nil
        } else if let avatarData, !avatarData.isEmpty {
            let uniqueFileName = "avatar_\(UUID().uuidString.lowercased()).jpg"
            let filePath = "\(folder)/\(uniqueFileName)"

            let options = FileOptions(
                cacheControl: "3600",
                contentType: "image/jpeg",
                upsert: true
            )
            try await client.storage
                .from("avatars")
                .upload(filePath, data: avatarData, options: options)

            finalAvatarURL = try client.storage
                .from("avatars")
                .getPublicURL(path: filePath)
                .absoluteString

            Task {
                if let existingFiles = try? await client.storage.from("avatars").list(path: folder) {
                    let stalePaths = existingFiles
                        .filter { $0.name != uniqueFileName }
                        .map { "\(folder)/\($0.name)" }
                    if !stalePaths.isEmpty {
                        _ = try? await client.storage.from("avatars").remove(paths: stalePaths)
                    }
                }
            }
        }


        struct ProfileUpdate: Encodable {
            let full_name: String
            let phone: String
            let avatar_url: String?

            enum CodingKeys: String, CodingKey {
                case full_name
                case phone
                case avatar_url
            }

            func encode(to encoder: Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(full_name, forKey: .full_name)
                try container.encode(phone, forKey: .phone)
                try container.encode(avatar_url, forKey: .avatar_url)
            }
        }

        if removeAvatar || avatarData != nil {
            try await client
                .from("profiles")
                .update(
                    ProfileUpdate(
                        full_name: fullName,
                        phone: phone,
                        avatar_url: finalAvatarURL
                    )
                )
                .eq("id", value: userId)
                .execute()

            return UserProfile(
                id: userId,
                name: fullName,
                phone: phone,
                avatarURL: finalAvatarURL,
                avatarData: removeAvatar ? nil : avatarData,
                isRegistered: true
            )
        } else {
            try await client
                .from("profiles")
                .update(["full_name": fullName, "phone": phone])
                .eq("id", value: userId)
                .execute()

            return try await fetchCurrentProfile() ?? UserProfile(
                id: userId,
                name: fullName,
                phone: phone,
                isRegistered: true
            )
        }
    }

    
    func signOut() async throws {
        try await client.auth.signOut()
    }
    
    private struct DeleteAccountResponse: Decodable {
        let success: Bool
    }

    func deleteCurrentAccount() async throws {
        let response: DeleteAccountResponse = try await client.functions.invoke(
            "delete-my-account",
            options: FunctionInvokeOptions(method: .delete)
        )

        guard response.success else {
            throw NSError(
                domain: "Auth",
                code: 500,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Could not permanently delete the account."
                ]
            )
        }

        try? await client.auth.signOut()
    }
}


