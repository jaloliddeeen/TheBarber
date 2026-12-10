//
//  BookingsViewModel.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 25/11/2026.
//

import SwiftUI
import Supabase

@MainActor
class BookingsViewModel: ObservableObject {
    enum BookingTab: String, CaseIterable, Identifiable {
        case active = "Active"
        case inactive = "Inactive"
        
        var id: String { rawValue }
    }
    
    @Published var selectedTab: BookingTab = .active
    @Published var selectedBooking: Booking?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let client = SupabaseManager.shared.client
    
    func selectBooking(_ booking: Booking) {
        selectedBooking = booking
    }
    
    func dismissDetail() {
        selectedBooking = nil
    }
    
    func cancelBooking(
        _ booking: Booking,
        in manager: BookingsManager
    ) async {
        guard !isLoading else {
            return
        }

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            try await manager.cancelBooking(id: booking.id)

            withAnimation(.easeInOut(duration: 0.3)) {
                selectedBooking = nil
                selectedTab = .inactive
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func removeBooking(
        _ booking: Booking,
        in manager: BookingsManager
    ) async -> Bool {
        guard !isLoading else {
            return false
        }

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            try await manager.removeBooking(id: booking.id)

            withAnimation(.easeInOut(duration: 0.3)) {
                selectedBooking = nil
            }

            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
