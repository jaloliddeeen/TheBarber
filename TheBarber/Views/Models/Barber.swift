//
//  Barber.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 05/12/2026.
//

import Foundation

struct Barber: Identifiable, Hashable, Codable {
    let id: UUID
    let name: String
    let location: String
    let price: Int
    let rating: Double
    let latitude: Double
    let longitude: Double
    let imageURL: String
    let portfolioURLs: [String]
    
    var distance: String { "2 km" }
    var imageName: String { imageURL }
    
    enum CodingKeys: String, CodingKey {
        case id, name, location, price, rating, latitude, longitude
        case imageURL = "image_url"
        case portfolioURLs = "portfolio_urls"
    }
    
    init(
        id: UUID = UUID(),
        name: String,
        location: String,
        price: Int,
        rating: Double,
        latitude: Double = 52.2297,
        longitude: Double = 21.0122,
        imageURL: String,
        portfolioURLs: [String] = []
    ) {
        self.id = id
        self.name = name
        self.location = location
        self.price = price
        self.rating = rating
        self.latitude = latitude
        self.longitude = longitude
        self.imageURL = imageURL
        self.portfolioURLs = portfolioURLs
    }
    
    init(
        name: String,
        location: String,
        price: Int,
        distance: String,
        rating: Double,
        imageName: String
    ) {
        self.init(
            name: name,
            location: location,
            price: price,
            rating: rating,
            imageURL: imageName
        )
    }
}
