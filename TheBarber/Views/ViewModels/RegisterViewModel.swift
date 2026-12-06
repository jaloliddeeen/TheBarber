//
//  RegisterViewModel.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 23/11/2026.
//

import SwiftUI

@MainActor
final class RegisterViewModel: ObservableObject {
    @Published var name: String = ""
    @Published var phoneNumber: String = ""
    @Published var email: String = ""
    @Published var password: String = ""
    @Published var isLoginMode: Bool = false
    
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    
    var isFormValid: Bool {
        let validEmail = email.contains("@") && email.contains(".")
        let validPassword = password.count >= 6
        if isLoginMode {
            return validEmail && validPassword
        }
        return !name.trimmingCharacters(in: .whitespaces).isEmpty &&
               phoneNumber.count >= 9 &&
               validEmail &&
               validPassword
    }
    
    func submit() async -> Bool {
        guard isFormValid, !isLoading else { return false }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            if isLoginMode {
                _ = try await AuthService.shared.signIn(
                    email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                    password: password
                )
            } else {
                _ = try await AuthService.shared.signUp(
                    email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                    password: password,
                    fullName: name.trimmingCharacters(in: .whitespacesAndNewlines),
                    phone: phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
            UserDefaults.standard.set(true, forKey: "hasCompletedRegistration")
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    func skipRegistration() {
        UserDefaults.standard.set(true, forKey: "hasCompletedRegistration")
    }
}
