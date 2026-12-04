//
//  ContentView.swift
//  strength-training
//
//  Created by Daniel Kuhlwein on 2026-02-21.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var workoutViewModel: WorkoutViewModel?
    @State private var healthKitService = HealthKitWorkoutService()
    @State private var cloudKitSyncService = CloudKitSyncService()
    @State private var selectedTab = "workout"
    @AppStorage(WeightUnit.storageKey) private var weightUnitRaw = WeightUnit.kilograms.rawValue

    private var weightUnit: WeightUnit {
        WeightUnit(rawValue: weightUnitRaw) ?? .kilograms
    }

    var body: some View {
        Group {
            if let vm = workoutViewModel {
                TabView(selection: $selectedTab) {
                    Tab("Workout", systemImage: "dumbbell", value: "workout") {
                        WorkoutTabView(viewModel: vm)
                    }
                    Tab("History", systemImage: "calendar", value: "history") {
                        HistoryListView()
                    }
                    Tab("Progress", systemImage: "chart.line.uptrend.xyaxis", value: "progress") {
                        ProgressDashboardView()
                    }
                    Tab("Exercises", systemImage: "books.vertical", value: "exercises") {
                        ExerciseLibraryView()
                    }
                    Tab("Settings", systemImage: "gearshape", value: "settings") {
                        SettingsView(healthKitService: healthKitService, cloudKitSyncService: cloudKitSyncService)
                    }
                }
                .tabBarMinimizeBehavior(.onScrollDown)
                .sensoryFeedback(.selection, trigger: selectedTab)
            } else {
                // Mirrors the UILaunchScreen (LaunchBackground + LaunchGlyph) so the
                // handoff from the system launch screen is seamless.
                ZStack {
                    AppBackground()
                    Image("LaunchGlyph")
                }
            }
        }
        .tint(Color.uplift.accent)
        .environment(\.weightUnit, weightUnit)
        .onAppear {
            SeedData.migrateExerciseNames(context: modelContext)
            SeedData.deduplicateExercises(context: modelContext)
            SeedData.seedIfNeeded(context: modelContext)
            SeedData.seedDaysIfNeeded(context: modelContext)
            SeedData.deduplicateDays(context: modelContext)
            if workoutViewModel == nil {
                workoutViewModel = WorkoutViewModel(modelContext: modelContext, healthKitService: healthKitService)
            }
        }
        .task {
            if healthKitService.isAvailable && healthKitService.authorizationStatus == nil {
                _ = await healthKitService.requestAuthorization()
            }
        }
        .onOpenURL { url in
            if url.scheme == "uplift", url.host == "workout" {
                selectedTab = "workout"
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(previewContainer)
}
