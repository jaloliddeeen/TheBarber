//
//  Booking.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 25/11/2026.
//

import Foundation

struct Booking: Identifiable, Hashable {
    let id: UUID
    let month: String
    let day: String
    let time: String
    let barber: Barber
    let price: String
    let status: String
    let paymentMethod: String
    let phoneNumber: String

    var fullTime: String { "\(month) \(day), \(time)" }
    var shopName: String { barber.name }

    init(
        id: UUID,
        month: String,
        day: String,
        time: String,
        barber: Barber,
        price: String,
        status: String,
        paymentMethod: String,
        phoneNumber: String
    ) {
        self.id = id
        self.month = month
        self.day = day
        self.time = time
        self.barber = barber
        self.price = price
        self.status = status
        self.paymentMethod = paymentMethod
        self.phoneNumber = phoneNumber
    }
}
