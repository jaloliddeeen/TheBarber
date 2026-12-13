//
//  EditProfileView.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 25/11/2026.
//

import SwiftUI
import PhotosUI

struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: EditProfileViewModel
    @FocusState private var focusedField: Field?
    let onSaved: (UserProfile) -> Void
    
    enum Field {
        case name, phone
    }
    
    init(
        currentProfile: UserProfile,
        onSaved: @escaping (UserProfile) -> Void
    ) {
        _viewModel = StateObject(wrappedValue: EditProfileViewModel(currentProfile: currentProfile))
        self.onSaved = onSaved
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: 8) {
                            avatarSection
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8)
                    .listRowBackground(Color.clear)
                }
                
                Section(
                    header: Text("Personal Details"),
                    footer: Text("Name is limited to \(viewModel.maxNameLength) characters. Phone number accepts up to \(viewModel.maxPhoneLength) digits (minimum \(viewModel.minPhoneLength)).")
                ) {
                    HStack {
                        TextField("Full Name", text: $viewModel.name)
                            .focused($focusedField, equals: .name)
                            .textContentType(.name)
                        
                        Text("\(viewModel.name.count)/\(viewModel.maxNameLength)")
                            .font(.caption2)
                            .foregroundColor(viewModel.name.count >= viewModel.maxNameLength ? .red : .secondary)
                    }
                    
                    HStack {
                        TextField("Phone Number", text: $viewModel.phone)
                            .focused($focusedField, equals: .phone)
                            .keyboardType(.phonePad)
                            .textContentType(.telephoneNumber)
                        
                        Text("\(viewModel.phone.count)/\(viewModel.maxPhoneLength)")
                            .font(.caption2)
                            .foregroundColor(viewModel.phone.count >= viewModel.maxPhoneLength ? .red : .secondary)
                    }
                }
                
                if let error = viewModel.errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Edit profile")
            .navigationBarTitleDisplayMode(.inline)
            .listSectionSpacing(.compact)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        Task { @MainActor in
                            if await viewModel.saveChanges(),
                               let updatedProfile = viewModel.savedProfile {
                                onSaved(updatedProfile)
                                dismiss()
                            }
                        }
                    }
                    .bold()
                    .disabled(!viewModel.isFormValid || !viewModel.hasChanges || viewModel.isProcessingImage || viewModel.isSaving)
                }
            }
        }
    }
    
    @MainActor
    private var avatarSection: some View {
        let currentAvatarImage = viewModel.avatarImage
        let currentAvatarURL = viewModel.avatarURL
        let hasExistingPhoto = currentAvatarImage != nil ||
            viewModel.avatarData != nil ||
            currentAvatarURL != nil
        
        return Group {
            ZStack(alignment: .bottomTrailing) {
                Group {
                    if let image = currentAvatarImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else if let url = currentAvatarURL, !url.isEmpty {
                        RemoteImageView(urlString: url)
                    } else {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable()
                            .foregroundColor(Color.blue.opacity(0.7))
                    }
                }
                .frame(width: 96, height: 96)
                .clipShape(Circle())
                .overlay {
                    if viewModel.isProcessingImage {
                        ProgressView()
                            .tint(.white)
                    }
                }
                
                ZStack {
                    Circle()
                        .fill(Color.blue)
                        .frame(width: 28, height: 28)
                    
                    Image(systemName: "camera.fill")
                        .font(.caption2.bold())
                        .foregroundColor(.white)
                }
            }
            .overlay {
                PhotosPicker(
                    selection: $viewModel.selectedPhotoItem,
                    matching: .images,
                    preferredItemEncoding: .compatible
                ) {
                    Color.clear
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Circle())
                }
            }
            
            PhotosPicker(
                selection: $viewModel.selectedPhotoItem,
                matching: .images,
                preferredItemEncoding: .compatible
            ) {
                Text(currentAvatarImage == nil && currentAvatarURL == nil
                     ? "Add photo"
                     : "Edit photo")
            }
            .onChange(of: viewModel.selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                
                Task { @MainActor in
                    await viewModel.loadAvatar(from: newItem)
                }
            }
            .buttonStyle(.plain)
            
            if hasExistingPhoto {
                Button(role: .destructive) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        viewModel.removeAvatar()
                    }
                } label: {
                    Text("Remove Photo")
                        .font(.subheadline)
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
    }
}

#Preview {
    EditProfileView(
        currentProfile: UserProfile(name: "John Doe", phone: "+48123456789", isRegistered: true),
        onSaved: { _ in }
    )
}
