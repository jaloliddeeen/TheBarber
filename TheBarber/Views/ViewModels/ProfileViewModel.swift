//
//  ProfileViewModel.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 25/11/2026.
//

import SwiftUI

@MainActor
public final class ProfileViewModel: ObservableObject {
    @Published public private(set) var userProfile = UserProfile()
    @Published public var avatarVersion = UUID()

    @Published public var showEditProfile = false
    @Published public var showRegisterSheet = false
    @Published public var showLogoutConfirmation = false
    @Published public var showDeleteAccountConfirmation = false
    
    @Published public private(set) var isDeletingAccount = false
    @Published public var deleteAccountError: String?

    private let userDefaults: UserDefaults
    private let profileCacheKey = "cachedUserProfile.v1"

    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        loadCachedProfile()
        loadProfile()
    }

    func loadProfile() {
        Task {
            do {
                if let cloudProfile = try await AuthService.shared.fetchCurrentProfile() {
                    print("☁️ fetchCurrentProfile -> name: \(cloudProfile.name), avatarURL: \(cloudProfile.avatarURL ?? "nil")")
                    userProfile = cloudProfile
                    saveProfileToCache(cloudProfile)
                } else {
                    clearCachedProfile()
                    userProfile = UserProfile(isRegistered: false)
                }
            } catch {
                print("Failed to load profile:", error.localizedDescription)
            }
        }
    }

    func logout() {
        Task {
            do {
                try await AuthService.shared.signOut()
            } catch {
                print("Failed to sign out:", error.localizedDescription)
            }

            clearCachedProfile()
            userProfile = UserProfile(isRegistered: false)
        }
    }

    private func loadCachedProfile() {
        guard let data = userDefaults.data(forKey: profileCacheKey) else {
            return
        }

        guard let cachedProfile = try? JSONDecoder().decode(
            UserProfile.self,
            from: data
        ) else {
            clearCachedProfile()
            return
        }

        guard cachedProfile.isRegistered else {
            return
        }

        userProfile = cachedProfile
    }

    private func saveProfileToCache(_ profile: UserProfile) {
        guard let data = try? JSONEncoder().encode(profile) else {
            return
        }

        userDefaults.set(data, forKey: profileCacheKey)
    }

    private func clearCachedProfile() {
        userDefaults.removeObject(forKey: profileCacheKey)
    }
    
    func applyUpdatedProfile(_ profile: UserProfile) {
        let avatarBytes = profile.avatarData?.count ?? 0
        print("✅ applyUpdatedProfile -> name: \(profile.name), avatarURL: \(profile.avatarURL ?? "nil"), avatarDataBytes: \(avatarBytes)")
        userProfile = profile
        avatarVersion = UUID()
        saveProfileToCache(profile)
    }
    
    func deleteAccount() {
        guard !isDeletingAccount else { return }

        isDeletingAccount = true
        deleteAccountError = nil

        Task {
            defer { isDeletingAccount = false }

            do {
                try await AuthService.shared.deleteCurrentAccount()
                clearCachedProfile()
                userProfile = UserProfile(isRegistered: false)
            } catch {
                deleteAccountError = "Could not delete account: \(error.localizedDescription)"
            }
        }
    }
}
