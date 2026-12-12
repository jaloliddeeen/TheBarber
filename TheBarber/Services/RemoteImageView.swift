//
//  RemoteImageView.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 06/12/2026.
//

import Foundation
import SwiftUI
import UIKit
import Supabase

private final class ImageMemoryCache {
    static let shared = NSCache<NSString, UIImage>()

    static func removeImage(forKey key: String) {
        shared.removeObject(forKey: key as NSString)
    }
}

private enum RemoteImageSession {
    static let shared: URLSession = {
        let configuration = URLSessionConfiguration.default

        configuration.requestCachePolicy = .useProtocolCachePolicy
        configuration.httpMaximumConnectionsPerHost = 4
        configuration.waitsForConnectivity = true

        configuration.urlCache = URLCache(
            memoryCapacity: 20 * 1024 * 1024,
            diskCapacity: 100 * 1024 * 1024,
            diskPath: "TheBarberImageCache"
        )

        return URLSession(configuration: configuration)
    }()
}

private enum ImageLoadError: LocalizedError {
    case invalidResponse
    case badStatusCode(Int)
    case invalidImageData

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The server returned an invalid response."

        case .badStatusCode(let statusCode):
            return "The image server returned HTTP status \(statusCode)."

        case .invalidImageData:
            return "The downloaded file is not a valid image."
        }
    }
}

private func resolvedPublicURL(from storedURL: String) -> URL? {
    let cleanURL = storedURL.trimmingCharacters(
        in: .whitespacesAndNewlines
    )

    do {
        if let range = cleanURL.range(of: "/barber-images/") {
            let filePath = String(cleanURL[range.upperBound...])

            return try SupabaseManager.shared.client.storage
                .from("barber-images")
                .getPublicURL(path: filePath)
        }

        if let range = cleanURL.range(of: "/avatars/") {
            let filePath = String(cleanURL[range.upperBound...])

            return try SupabaseManager.shared.client.storage
                .from("avatars")
                .getPublicURL(path: filePath)
        }
    } catch {
        print("Could not create public image URL:", error.localizedDescription)
        return nil
    }

    return URL(string: cleanURL)
}

@MainActor
private final class RemoteImageLoader: ObservableObject {
    @Published var image: UIImage?
    @Published var didFail = false

    private var currentURL: String?

    func load(urlString: String, forceReload: Bool = false) async {
        let cleanURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)

        guard cleanURL != currentURL || image == nil || forceReload else {
            return
        }

        currentURL = cleanURL
        didFail = false

        guard let publicURL = resolvedPublicURL(from: cleanURL) else {
            image = nil
            didFail = true
            return
        }

        let cacheKey = publicURL.absoluteString

        if forceReload {
            ImageMemoryCache.removeImage(forKey: cacheKey)
        } else if let cachedImage = ImageMemoryCache.shared.object(
            forKey: cacheKey as NSString
        ) {
            image = cachedImage
            return
        }

        do {
            let downloadedImage = try await downloadImage(
                from: publicURL,
                forceReload: forceReload
            )

            guard !Task.isCancelled, currentURL == cleanURL else {
                return
            }

            ImageMemoryCache.shared.setObject(
                downloadedImage,
                forKey: cacheKey as NSString
            )

            image = downloadedImage
        } catch is CancellationError {
        } catch {
            guard currentURL == cleanURL else {
                return
            }

            image = nil
            didFail = true
            print(
                "Image download failed for:",
                publicURL.absoluteString,
                "|",
                error.localizedDescription
            )
        }
    }

    private func downloadImage(from url: URL, forceReload: Bool) async throws -> UIImage {
        let request = URLRequest(
            url: url,
            cachePolicy: forceReload ? .reloadIgnoringLocalCacheData : .useProtocolCachePolicy,
            timeoutInterval: 30
        )

        var lastError: Error?

        for attempt in 0..<2 {
            do {
                let (data, response) = try await RemoteImageSession.shared.data(
                    for: request
                )

                guard let httpResponse = response as? HTTPURLResponse else {
                    throw ImageLoadError.invalidResponse
                }

                let cfCache = httpResponse.value(forHTTPHeaderField: "CF-Cache-Status") ?? "none"
                let age = httpResponse.value(forHTTPHeaderField: "Age") ?? "none"
                print("🌐 Avatar response -> bytes: \(data.count), CF-Cache-Status: \(cfCache), Age: \(age)")


                guard (200...299).contains(httpResponse.statusCode) else {
                    let serverMessage = String(data: data, encoding: .utf8)
                        ?? "The server returned non-text data."

                    print(
                        "Supabase image error:",
                        httpResponse.statusCode,
                        serverMessage
                    )

                    throw ImageLoadError.badStatusCode(httpResponse.statusCode)
                }

                guard let downloadedImage = UIImage(data: data) else {
                    throw ImageLoadError.invalidImageData
                }

                return downloadedImage
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                lastError = error

                if attempt == 0 {
                    try await Task.sleep(nanoseconds: 350_000_000)
                }
            }
        }

        throw lastError ?? ImageLoadError.invalidResponse
    }
}

struct RemoteImageView: View {
    let urlString: String
    var reloadTrigger: UUID? = nil

    @StateObject private var loader = RemoteImageLoader()

    private var cleanURLString: String {
        urlString.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private struct LoadKey: Equatable {
        let url: String
        let trigger: UUID?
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
                    Color(.systemGray6)
                }
            } else {
                Image(cleanURLString)
                    .resizable()
                    .scaledToFill()
            }
        }
        .task(id: LoadKey(url: cleanURLString, trigger: reloadTrigger)) {
            guard cleanURLString.hasPrefix("http") else {
                return
            }

            await loader.load(
                urlString: cleanURLString,
                forceReload: reloadTrigger != nil
            )
        }
    }
}

