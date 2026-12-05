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
}

final class BarberService: BarberServiceProtocol {
    private let client = SupabaseManager.shared.client
    
    func fetchBarbers() async throws -> [Barber] {
        let barbers: [Barber] = try await client
            .from("barbers")
            .select()
            .order("rating", ascending: false)
            .execute()
            .value
        
        return barbers
    }
}
