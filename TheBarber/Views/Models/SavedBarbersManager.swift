//
//  SavedBarbersManager.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 27/10/2026.
//

import SwiftUI
import Supabase

@MainActor
final class SavedBarbersManager: ObservableObject {
    @Published private(set) var savedBarbers: [Barber] = []
    private let client = SupabaseManager.shared.client
    
    func isSaved(_ barber: Barber) -> Bool {
        savedBarbers.contains(where: { $0.id == barber.id })
    }
    
    func syncSavedBarbers() async {
        guard let userId = AuthService.shared.currentUserId else {
            savedBarbers = []
            return
        }
        
        struct SavedRow: Decodable {
            let barber: Barber
        }
        
        do {
            let rows: [SavedRow] = try await client
                .from("saved_barbers")
                .select("barber:barbers(*)")
                .eq("user_id", value: userId)
                .execute()
                .value
            
            self.savedBarbers = rows.map { $0.barber }
        } catch {
            print("❌ Sync saved barbers failed:", error)
        }
    }
    
    func toggle(_ barber: Barber) {
        guard let userId = AuthService.shared.currentUserId else { return }
        let currentlySaved = isSaved(barber)
        
        // Optimistic UI update
        if currentlySaved {
            savedBarbers.removeAll { $0.id == barber.id }
        } else {
            savedBarbers.append(barber)
        }
        
        Task {
            do {
                if currentlySaved {
                    try await client
                        .from("saved_barbers")
                        .delete()
                        .eq("user_id", value: userId)
                        .eq("barber_id", value: barber.id)
                        .execute()
                } else {
                    struct InsertRow: Encodable {
                        let user_id: UUID
                        let barber_id: UUID
                    }
                    try await client
                        .from("saved_barbers")
                        .insert(InsertRow(user_id: userId, barber_id: barber.id))
                        .execute()
                }
            } catch {
                print("❌ Toggle save failed:", error)
                await syncSavedBarbers() // Revert on failure
            }
        }
    }
}
