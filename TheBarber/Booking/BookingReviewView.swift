//
//  BookReviewView.swift
//  TheBarber
//
//  Created by Jaloliddin Esonboyev on 13/08/2026.
//

import SwiftUI

struct BookingReviewView: View {
    @StateObject private var viewModel: BookingReviewViewModel

    @Binding var selectedTab: Int
    @Binding var navPath: NavigationPath

    @EnvironmentObject var bookingsManager: BookingsManager
    @EnvironmentObject var notificationsViewModel: NotificationsViewModel

    @State private var showCreateProfilePrompt = false
    @State private var showRegisterSheet = false
    @State private var presentRegisterAfterPrompt = false

    init(
        barber: Barber,
        selectedDate: Date,
        selectedTime: String,
        selectedTab: Binding<Int>,
        navPath: Binding<NavigationPath>
    ) {
        _viewModel = StateObject(
            wrappedValue: BookingReviewViewModel(
                barber: barber,
                selectedDate: selectedDate,
                selectedTime: selectedTime
            )
        )

        self._selectedTab = selectedTab
        self._navPath = navPath
    }

    var body: some View {
        VStack {
            Form {
                Section {
                    LabeledContent(
                        "Barber / Shop Name",
                        value: viewModel.barber.name
                    )

                    LabeledContent(
                        "Price Range",
                        value: "$\(viewModel.barber.price) - $\(viewModel.barber.price + 50)"
                    )

                    LabeledContent(
                        "Phone Number",
                        value: viewModel.contactPhone
                    )

                    LabeledContent(
                        "Appointment Time",
                        value: viewModel.appointmentTimeDisplay
                    )
                }

                Section {
                    Picker(
                        "Payment method",
                        selection: $viewModel.paymentMethod
                    ) {
                        ForEach(viewModel.paymentMethods, id: \.self) { method in
                            Text(method).tag(method)
                        }
                    }
                }
            }
            .listSectionSpacing(.compact)

            PrimaryButton(title: "Confirm booking") {
                guard AuthService.shared.currentUserId != nil else {
                    showCreateProfilePrompt = true
                    return
                }

                Task {
                    await viewModel.confirmBooking(
                        bookingsManager: bookingsManager,
                        notificationsViewModel: notificationsViewModel
                    ) {
                        navPath.append(AppRoute.success)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .navigationTitle("Confirm booking")
        .navigationBarTitleDisplayMode(.inline)
        .alert(
            "Create a profile to book",
            isPresented: $showCreateProfilePrompt
        ) {
            Button("Create Profile") {
                presentRegisterAfterPrompt = true
            }

            Button("Not now", role: .cancel) { }
        } message: {
            Text(
                "In order to book an appointment, you need to create a profile."
            )
        }
        .sheet(isPresented: $showRegisterSheet) {
            RegisterView()
        }
        .onChange(of: showCreateProfilePrompt) { _, isShowingPrompt in
            guard !isShowingPrompt, presentRegisterAfterPrompt else {
                return
            }

            presentRegisterAfterPrompt = false
            showRegisterSheet = true
        }
    }
}

#Preview {
    NavigationStack {
        BookingReviewView(
            barber: Barber(
                name: "John Barber",
                location: "Charlie street",
                price: 120,
                distance: "7km",
                rating: 4.5,
                imageName: "barber1"
            ),
            selectedDate: Date(),
            selectedTime: "12:00",
            selectedTab: .constant(0),
            navPath: .constant(NavigationPath())
        )
        .environmentObject(BookingsManager())
        .environmentObject(NotificationsViewModel())
    }
}
