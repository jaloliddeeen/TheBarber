//
//  SupabaseManager.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 05/12/2026.
//

import Foundation
import Supabase

final class SupabaseManager {
    static let shared = SupabaseManager()
    
    let client: SupabaseClient
    
    private init() {
        let urlString = (Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let anonKey = (Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        print("🔍 SUPABASE_URL =", urlString)
        print("🔍 SUPABASE_ANON_KEY count =", anonKey.count)
        
        guard let url = URL(string: urlString), url.scheme == "https", !anonKey.isEmpty else {
            fatalError("Invalid config -> URL: '\(urlString)', Key empty: \(anonKey.isEmpty)")
        }
        
        client = SupabaseClient(
            supabaseURL: url,
            supabaseKey: anonKey,
            options: SupabaseClientOptions(
                auth: .init(emitLocalSessionAsInitialSession: true)
            )
        )
    }
}


