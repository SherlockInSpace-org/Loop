//
//  FavoriteFoodsView.swift
//  Loop
//
//  Created by Noah Brauner on 7/12/23.
//  Copyright © 2023 LoopKit Authors. All rights reserved.
//

import SwiftUI
import LoopKit
import LoopKitUI

struct FavoriteFoodsView: View {
    @Environment(\.dismissAction) private var dismiss
    @StateObject private var viewModel = FavoriteFoodsViewModel()

    @State private var foodToConfirmDeleteId: String? = nil
    @State private var editMode: EditMode = .inactive

    var body: some View {
        NavigationView {
            VStack {
                favoritesList
                hiddenNavigationLinks
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { dismissButton }
            }
            .navigationBarTitle(
                String(localized: "Favorite Foods", comment: "Title for Favorite Foods view"),
                displayMode: .large
            )
        }
        .sheet(isPresented: $viewModel.isAddViewActive) {
            AddEditFavoriteFoodView(onSave: viewModel.onFoodSave(_:))
        }
        .onChange(of: editMode) { newValue in
            if !newValue.isEditing { foodToConfirmDeleteId = nil }
        }
    }

    // MARK: - Pieces

    private var favoritesList: some View {
        List {
            if viewModel.favoriteFoods.isEmpty {
                emptyStateSection
            } else {
                favoritesSection
            }
            addSection
        }
        .insetGroupedListStyle()
    }

    private var emptyStateSection: some View {
        Section {
            Text("Selecting a favorite food in the carb entry screen automatically fills in the carb quantity, food type, and absorption time fields! Tap the add button below to create your first favorite food!")
        }
    }

    private var favoritesSection: some View {
        Section(header: listHeader) {
            ForEach(viewModel.favoriteFoods) { food in
                row(for: food)
                    .environment(\.editMode, self.$editMode)
                    .listRowInsets(EdgeInsets())
            }
            // Avoid curried reference; disambiguate explicitly
            .onMove { indices, newOffset in
                viewModel.onFoodReorder(from: indices, to: newOffset)
            }
            .moveDisabled(!editMode.isEditing)
            .deleteDisabled(true)
        }
    }

    private func row(for food: StoredFavoriteFood) -> some View {
        FavoriteFoodListRow(
            food: food,
            foodToConfirmDeleteId: $foodToConfirmDeleteId,
            onFoodTap: onFoodTap(_:),
            onFoodDelete: { item in viewModel.onFoodDelete(item) },
            carbFormatter: viewModel.carbFormatter,
            absorptionTimeFormatter: viewModel.absorptionTimeFormatter,
            preferredCarbUnit: viewModel.preferredCarbUnit,
            thumbnail: thumbnailForFood(food)
        )
    }

    private var addSection: some View {
        Section {
            addFoodButton
                .listRowInsets(EdgeInsets())
        }
    }

    // Keep the NavigationLinks small & separate so body stays simple
    private var hiddenNavigationLinks: some View {
        Group {
            NavigationLink(
                destination: addEditDestination,
                isActive: $viewModel.isEditViewActive
            ) { EmptyView() }

            NavigationLink(
                destination: detailDestination,
                isActive: $viewModel.isDetailViewActive
            ) { EmptyView() }
        }
    }

    private var addEditDestination: some View {
        AddEditFavoriteFoodView(
            originalFavoriteFood: viewModel.selectedFood,
            onSave: viewModel.onFoodSave(_:)
        )
    }

    private var detailDestination: some View {
        FavoriteFoodDetailView(
            food: viewModel.selectedFood,
            onFoodDelete: { item in viewModel.onFoodDelete(item) },
            carbFormatter: viewModel.carbFormatter,
            absorptionTimeFormatter: viewModel.absorptionTimeFormatter,
            preferredCarbUnit: viewModel.preferredCarbUnit
        )
    }

    private func onFoodTap(_ food: StoredFavoriteFood) {
        viewModel.selectedFood = food
        if editMode.isEditing {
            viewModel.isEditViewActive = true
        } else {
            viewModel.isDetailViewActive = true
        }
    }
}

// MARK: - Subviews / Buttons

extension FavoriteFoodsView {
    private var listHeader: some View {
        HStack {
            Text("All Favorites", comment: "section header for list of existing FavoriteFoods")
                .font(.title3)
                .fontWeight(.semibold)
                .textCase(nil)
                .foregroundColor(.primary)
            Spacer()
            editButton
        }
        .listRowInsets(EdgeInsets(top: 20, leading: 4, bottom: 10, trailing: 4))
    }

    private var dismissButton: some View {
        Button(action: dismiss) { Text("Done") }
    }

    private var editButton: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.3)) { editMode.toggle() }
        } label: {
            Text(editMode.title).textCase(nil)
        }
    }

    private var addFoodButton: some View {
        Button(action: viewModel.addFoodTapped) {
            HStack {
                Image(systemName: "plus.circle.fill")
                Text("Add a new favorite food", comment: "Button label to open new favorite food view")
            }
        }
        .buttonStyle(ActionButtonStyle())
    }
}

// MARK: - Helpers

extension FavoriteFoodsView {
    private func thumbnailForFood(_ food: StoredFavoriteFood) -> UIImage? {
        let map = UserDefaults.standard.favoriteFoodImageIDs
        guard let id = map[food.id] else { return nil }
        return FavoriteFoodImageStore.loadThumbnail(id: id)
    }
}
