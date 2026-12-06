//
//  RemoteImageView.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 06/12/2026.
//

import SwiftUI
import Combine
import Supabase

private final class ImageMemoryCache {
    static let shared = NSCache<NSString, UIImage>()
}

@MainActor
private final class RemoteImageLoader: ObservableObject {
    @Published var image: UIImage?
    @Published var didFail = false
    
    private var currentURL: String?
    private var isLoading = false
    
    func load(urlString: String) {
        let clean = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean != currentURL || (image == nil && !isLoading) else { return }
        currentURL = clean
        
        if let cached = ImageMemoryCache.shared.object(forKey: clean as NSString) {
            self.image = cached
            self.didFail = false
            return
        }
        
        guard clean.hasPrefix("http") else { return }
        
        isLoading = true
        didFail = false
        
        Task {
            defer { self.isLoading = false }
            do {
                let data: Data
                
                if let range = clean.range(of: "/barber-images/") {
                    let filePath = String(clean[range.upperBound...])
                    data = try await SupabaseManager.shared.client.storage
                        .from("barber-images")
                        .download(path: filePath)
                } else if let range = clean.range(of: "/avatars/") {
                    let filePath = String(clean[range.upperBound...])
                    data = try await SupabaseManager.shared.client.storage
                        .from("avatars")
                        .download(path: filePath)
                } else if let url = URL(string: clean) {
                    let (fetched, _) = try await URLSession.shared.data(from: url)
                    data = fetched
                } else {
                    self.didFail = true
                    return
                }
                
                if let downloaded = UIImage(data: data) {
                    ImageMemoryCache.shared.setObject(downloaded, forKey: clean as NSString)
                    self.image = downloaded
                } else {
                    print("❌ Downloaded data is not a valid image for \(clean)")
                    self.didFail = true
                }
            } catch {
                print("❌ Supabase Storage download failed for \(clean):", error)
                self.didFail = true
            }
        }
    }
}

struct RemoteImageView: View {
    let urlString: String
    @StateObject private var loader = RemoteImageLoader()
    
    private var cleanURLString: String {
        urlString.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    var body: some View {
        Group {
            if cleanURLString.hasPrefix("http") {
                if let image = loader.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else if loader.didFail {
                    Image(systemName: "scissors")
                        .font(.title)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(.systemGray5))
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(.systemGray6))
                }
            } else {
                // Local Asset fallback (for #Preview or local asset names)
                Image(cleanURLString)
                    .resizable()
                    .scaledToFill()
            }
        }
        .onAppear {
            loader.load(urlString: cleanURLString)
        }
        .onChange(of: cleanURLString) { _, newValue in
            loader.load(urlString: newValue)
        }
    }
}
