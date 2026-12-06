//
//  BarberService.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 05/12/2026.
//

import Foundation
import Supabase

protocol BarberServiceProtocol {
    func fetchBarbers() async throws -> [Barber]
    func submitApplication(_ application: BarberApplication) async throws
}

final class BarberService: BarberServiceProtocol {
    private let client = SupabaseManager.shared.client
    
    func fetchBarbers() async throws -> [Barber] {
        try await client
            .from("barbers")
            .select()
            .order("rating", ascending: false)
            .execute()
            .value
    }
    
    func submitApplication(_ application: BarberApplication) async throws {
        try await client
            .from("barber_applications")
            .insert(application)
            .execute()
    }
}
