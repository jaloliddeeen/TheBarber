//
//  HomeViewModel.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 23/11/2026.
//

import SwiftUI

import SwiftUI

@MainActor
final class HomeViewModel: ObservableObject {
    @Published private(set) var barbers: [Barber] = []
    @Published var filterOptions = FilterOptions()
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    
    private let service: BarberServiceProtocol
    
    private let cacheKey = "cachedBarbers.v1"
    
    init(service: BarberServiceProtocol = BarberService()) {
        self.service = service
        
        loadCachedBarbers()
    }
    
    func loadBarbers() async {
        guard !isLoading else { return }
        
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            let fetchedBarbers = try await service.fetchBarbers()

            barbers = fetchedBarbers

            saveBarbersToCache(fetchedBarbers)
        } catch {
            errorMessage = error.localizedDescription
        }
        
    }
    
    private func loadCachedBarbers() {
        guard let cachedData = UserDefaults.standard.data(forKey: cacheKey) else {
            return
        }

        do {
            barbers = try JSONDecoder().decode([Barber].self, from: cachedData)
        } catch {
            UserDefaults.standard.removeObject(forKey: cacheKey)
        }
    }

    private func saveBarbersToCache(_ barbers: [Barber]) {
        do {
            let data = try JSONEncoder().encode(barbers)

            UserDefaults.standard.set(data, forKey: cacheKey)
        } catch {
            print("Failed to cache barbers:", error.localizedDescription)
        }
    }
        
    var filteredBarbers: [Barber] {
        var list = barbers.filter { barber in
            Double(barber.price) <= filterOptions.maxPrice &&
            barber.rating >= filterOptions.minRating
        }
        
        switch filterOptions.sortBy {
            case .recommended:
                break
            case .highestRated:
                list.sort { $0.rating > $1.rating }
            case .priceLowToHigh:
                list.sort { $0.price < $1.price }
            case .priceHighToLow:
                list.sort { $0.price > $1.price }
            }
            
            return list
    }
    
    var isFiltered: Bool {
        filterOptions.isFiltered
    }
    
    func resetFilters() {
        filterOptions.reset()
    }
}

