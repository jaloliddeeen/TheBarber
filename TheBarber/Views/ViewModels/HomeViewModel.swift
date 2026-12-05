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
    
    init(service: BarberServiceProtocol = BarberService()) {
        self.service = service
    }
    
    func loadBarbers() async {
        guard !isLoading else { return }
        
        isLoading = true
        errorMessage = nil
        
        do {
            barbers = try await service.fetchBarbers()
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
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

