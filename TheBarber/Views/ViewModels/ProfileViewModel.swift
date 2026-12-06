//
//  ProfileViewModel.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 25/11/2026.
//

import SwiftUI
import Combine

@MainActor
public final class ProfileViewModel: ObservableObject {
    
    @Published public private(set) var userProfile: UserProfile = UserProfile()
    
    @Published public var showEditProfile: Bool = false
    @Published public var showRegisterSheet: Bool = false
    @Published public var showLogoutConfirmation: Bool = false
    @Published public var showDeleteAccountConfirmation: Bool = false
    
    private let keyRegistration = "hasCompletedRegistration"
    private let keyName = "userName"
    private let keyPhone = "userPhone"
    private let keyAvatar = "userAvatarData"
    
    private let userDefaults: UserDefaults
    
    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        loadProfile()
    }
    
    
    func loadProfile() {
        Task {
            do {
                if let cloudProfile = try await AuthService.shared.fetchCurrentProfile() {
                    self.userProfile = cloudProfile
                } else {
                    self.userProfile = UserProfile(isRegistered: false)
                }
            } catch {
                print("❌ Failed to load profile:", error)
            }
        }
    }
    
    func logout() {
        Task {
            try? await AuthService.shared.signOut()
            self.userProfile = UserProfile(isRegistered: false)
        }
    }
    
    public func deleteAccount() {
        userDefaults.removeObject(forKey: keyRegistration)
        userDefaults.removeObject(forKey: keyName)
        userDefaults.removeObject(forKey: keyPhone)
        userDefaults.removeObject(forKey: keyAvatar)
        
        loadProfile()
    }
}
