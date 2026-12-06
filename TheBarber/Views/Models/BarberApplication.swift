//
//  BarberApplication.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 25/11/2026.
//

//
//  BarberApplication.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 30/10/2026.
//

import Foundation

public enum BarberSpecialization: String, CaseIterable, Identifiable, Codable {
    case allRound = "All-round Barber"
    case classic = "Classic Haircuts"
    case beardGrooming = "Beard Grooming"
    case hotTowelShave = "Hot Towel Shave"
    case hairColoring = "Hair Coloring"
    
    public var id: String { rawValue }
}

public struct BarberApplication: Identifiable, Equatable, Codable {
    public let id: UUID
    public let fullName: String
    public let email: String
    public let phoneNumber: String
    public let workPlace: String
    public let yearsOfExperience: Int
    public let specialization: BarberSpecialization
    public let instagramHandle: String?
    public let additionalNotes: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case fullName = "full_name"
        case email
        case phoneNumber = "phone_number"
        case workPlace = "work_place"
        case yearsOfExperience = "years_of_experience"
        case specialization
        case instagramHandle = "instagram_handle"
        case additionalNotes = "additional_notes"
    }
    
    public init(
        id: UUID = UUID(),
        fullName: String,
        email: String,
        phoneNumber: String,
        workPlace: String,
        yearsOfExperience: Int,
        specialization: BarberSpecialization,
        instagramHandle: String? = nil,
        additionalNotes: String? = nil
    ) {
        self.id = id
        self.fullName = fullName
        self.email = email
        self.phoneNumber = phoneNumber
        self.workPlace = workPlace
        self.yearsOfExperience = yearsOfExperience
        self.specialization = specialization
        self.instagramHandle = instagramHandle
        self.additionalNotes = additionalNotes
    }
}
