//
//  BookingsManager.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 29/10/2026.
//

import SwiftUI
import Supabase

@MainActor
final class BookingsManager: ObservableObject {
    @Published private(set) var bookings: [Booking] = []
    private let client = SupabaseManager.shared.client
    
    var activeBookings: [Booking] {
        bookings.filter { $0.status.lowercased() == "active" }
    }
    
    var inactiveBookings: [Booking] {
        bookings.filter { $0.status.lowercased() != "active" }
    }
    
    func syncBookings() async {
        guard let userId = AuthService.shared.currentUserId else {
            bookings = []
            return
        }
        
        struct BookingRow: Decodable {
            let id: UUID
            let booking_date: String // "YYYY-MM-DD"
            let time_slot: String
            let price: Int
            let payment_method: String
            let status: String
            let barber: Barber
        }
        
        do {
            let rows: [BookingRow] = try await client
                .from("bookings")
                .select("id, booking_date, time_slot, price, payment_method, status, barber:barbers(*)")
                .eq("user_id", value: userId)
                .order("booking_date", ascending: true)
                .execute()
                .value
            
            let inputFmt = DateFormatter()
            inputFmt.dateFormat = "yyyy-MM-dd"
            let monthFmt = DateFormatter()
            monthFmt.dateFormat = "MMM"
            let dayFmt = DateFormatter()
            dayFmt.dateFormat = "dd"
            
            self.bookings = rows.map { row in
                let date = inputFmt.date(from: row.booking_date) ?? Date()
                return Booking(
                    id: row.id,
                    month: monthFmt.string(from: date),
                    day: dayFmt.string(from: date),
                    time: row.time_slot,
                    barber: row.barber,
                    price: "$\(row.price)",
                    status: row.status.capitalized,
                    paymentMethod: row.payment_method,
                    phoneNumber: "+48 982-422-312"
                )
            }
        } catch {
            print("❌ Sync bookings failed:", error)
        }
    }
    
    func createBooking(barber: Barber, date: Date, time: String, paymentMethod: String) async throws {
        guard let userId = AuthService.shared.currentUserId else {
            throw NSError(domain: "Auth", code: 401, userInfo: [NSLocalizedDescriptionKey: "Please sign in to book."])
        }
        
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        
        struct BookingInsert: Encodable {
            let user_id: UUID
            let barber_id: UUID
            let booking_date: String
            let time_slot: String
            let price: Int
            let payment_method: String
            let status: String
        }
        
        let payload = BookingInsert(
            user_id: userId,
            barber_id: barber.id,
            booking_date: fmt.string(from: date),
            time_slot: time,
            price: barber.price,
            payment_method: paymentMethod,
            status: "active"
        )
        
        try await client
            .from("bookings")
            .insert(payload)
            .execute()
        
        await syncBookings()
    }
    
    func cancelBooking(id: UUID) async throws {
        try await client
            .from("bookings")
            .update(["status": "cancelled"])
            .eq("id", value: id)
            .execute()

        await syncBookings()
    }
    
    func removeBooking(id: UUID) async throws {
        struct DeletedBooking: Decodable {
            let id: UUID
        }

        let deletedRows: [DeletedBooking] = try await client
            .from("bookings")
            .delete()
            .eq("id", value: id)
            .select("id")
            .execute()
            .value

        guard deletedRows.contains(where: { $0.id == id }) else {
            throw NSError(
                domain: "Bookings",
                code: 404,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Booking could not be removed. Please try again."
                ]
            )
        }

        await syncBookings()
    }
}
