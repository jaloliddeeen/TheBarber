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
        guard
            let urlString = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
            let url = URL(string: urlString),
            let anonKey = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String,
            !urlString.isEmpty,
            !anonKey.isEmpty
        else {
            fatalError("Missing SUPABASE_URL or SUPABASE_ANON_KEY in Info.plist / Secrets.xcconfig.")
        }
        
        client = SupabaseClient(
            supabaseURL: url,
            supabaseKey: anonKey
        )
    }
}
