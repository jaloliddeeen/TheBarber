//
//  EditProfileViewModel.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 25/11/2026.
//

import SwiftUI
import PhotosUI
import UIKit

@MainActor
final class EditProfileViewModel: ObservableObject {
    let maxNameLength = 30
    let maxPhoneLength = 16
    let minPhoneLength = 9

    private let initialProfile: UserProfile

    @Published var name: String {
        didSet {
            if name.count > maxNameLength {
                name = String(name.prefix(maxNameLength))
            }
        }
    }

    @Published var phone: String {
        didSet {
            if phone.count > maxPhoneLength {
                phone = String(phone.prefix(maxPhoneLength))
            }
        }
    }

    @Published var selectedPhotoItem: PhotosPickerItem?

    @Published private(set) var avatarImage: UIImage?
    @Published private(set) var avatarData: Data?
    @Published private(set) var avatarURL: String?

    @Published private(set) var isProcessingImage = false
    @Published private(set) var isSaving = false
    @Published private(set) var didRemoveAvatar = false
    @Published private(set) var savedProfile: UserProfile?

    @Published var errorMessage: String?

    init(currentProfile: UserProfile) {
        initialProfile = currentProfile
        name = currentProfile.name
        phone = currentProfile.phone
        avatarURL = currentProfile.avatarURL

        if let data = currentProfile.avatarData {
            avatarData = data
            avatarImage = UIImage(data: data)
        }
    }

    var isFormValid: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)

        return !trimmedName.isEmpty &&
            (trimmedPhone.isEmpty || trimmedPhone.count >= minPhoneLength)
    }

    var hasChanges: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)

        return trimmedName != initialProfile.name ||
            trimmedPhone != initialProfile.phone ||
            avatarData != nil ||
            didRemoveAvatar
    }

    func loadAvatar(from item: PhotosPickerItem) async {
        isProcessingImage = true
        errorMessage = nil
        defer { isProcessingImage = false }

        do {
            guard let originalData = try await item.loadTransferable(type: Data.self) else {
                errorMessage = "Could not read the selected photo."
                return
            }

            let maxDimension: CGFloat = 360
            let processedResult: (preview: UIImage, jpegData: Data?)? = await Task.detached(
                priority: .userInitiated
            ) {
                guard let originalImage = UIImage(data: originalData) else {
                    return nil
                }

                let longestSide = max(originalImage.size.width, originalImage.size.height)
                let scale = min(1, maxDimension / longestSide)
                let targetSize = CGSize(
                    width: originalImage.size.width * scale,
                    height: originalImage.size.height * scale
                )

                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                format.opaque = true

                let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
                let resizedImage = renderer.image { _ in
                    originalImage.draw(
                        in: CGRect(origin: .zero, size: targetSize)
                    )
                }

                let jpegData = resizedImage.jpegData(compressionQuality: 0.7)
                return (resizedImage, jpegData)
            }.value

            guard let processedResult else {
                errorMessage = "Could not read the selected photo."
                return
            }

            avatarImage = processedResult.preview
            avatarURL = nil
            didRemoveAvatar = false
            avatarData = processedResult.jpegData
        } catch {
            errorMessage = "Could not load photo: \(error.localizedDescription)"
        }
    }


    func removeAvatar() {
        avatarImage = nil
        avatarData = nil
        avatarURL = nil
        selectedPhotoItem = nil
        didRemoveAvatar = true
    }

    func saveChanges() async -> Bool {
        guard isFormValid, !isSaving else { return false }

        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            let updatedProfile = try await AuthService.shared.updateProfile(
                fullName: name.trimmingCharacters(in: .whitespacesAndNewlines),
                phone: phone.trimmingCharacters(in: .whitespacesAndNewlines),
                avatarData: avatarData,
                removeAvatar: didRemoveAvatar
            )

            savedProfile = updatedProfile
            avatarURL = updatedProfile.avatarURL
            return true
        } catch {
            errorMessage = "Could not save profile: \(error.localizedDescription)"
            return false
        }
    }
}
