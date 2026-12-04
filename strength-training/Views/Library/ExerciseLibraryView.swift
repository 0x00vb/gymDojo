//
//  ExerciseLibraryView.swift
//  strength-training
//

import SwiftUI
import SwiftData

struct ExerciseLibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Exercise.sortOrder) private var allExercises: [Exercise]
    @State private var showAddSheet = false
    @State private var editing: Exercise?
    @State private var searchText = ""

    private var groups: [(muscle: String, exercises: [Exercise])] {
        var order: [String] = []
        var byMuscle: [String: [Exercise]] = [:]
        for exercise in allExercises where searchText.isEmpty
            || exercise.name.localizedCaseInsensitiveContains(searchText)
            || exercise.muscleGroup.localizedCaseInsensitiveContains(searchText) {
            let muscle = exercise.muscleGroup.isEmpty ? "Other" : exercise.muscleGroup
            if byMuscle[muscle] == nil { order.append(muscle) }
            byMuscle[muscle, default: []].append(exercise)
        }
        return order.map { ($0, byMuscle[$0] ?? []) }
    }

    var body: some View {
        NavigationStack {
            List {
                SearchField(placeholder: "Search", text: $searchText)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 8, trailing: 20))

                ForEach(groups, id: \.muscle) { group in
                    Section {
                        ForEach(group.exercises) { exercise in
                            Button {
                                editing = exercise
                            } label: {
                                LibraryRow(exercise: exercise)
                            }
                            .buttonStyle(.neuPress)
                            .listRowBackground(Color.clear)
                            .listRowSeparatorTint(Color.uplift.hairlineStrong)
                            .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                        }
                        .onDelete { indexSet in
                            for index in indexSet where group.exercises[index].isCustom {
                                modelContext.delete(group.exercises[index])
                            }
                            try? modelContext.save()
                        }
                    } header: {
                        Text(group.muscle)
                            .font(.uplift.text(13, weight: .semibold))
                            .foregroundStyle(Color.uplift.fgMuted)
                            .padding(.top, 10)
                    }
                }

                if !searchText.isEmpty, groups.isEmpty {
                    Text("No matches.")
                        .font(.uplift.text(14, weight: .medium))
                        .foregroundStyle(Color.uplift.fgMuted)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.uplift.bgElev)
            .navigationTitle("Exercises")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.uplift.fg)
                    }
                    .accessibilityLabel("New exercise")
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddExerciseView()
            }
            .sheet(item: $editing) { exercise in
                AddExerciseView(editing: exercise)
            }
        }
    }
}

/// Name, then the days it belongs to as ink dots. Section headers carry the muscle.
private struct LibraryRow: View {
    let exercise: Exercise

    var body: some View {
        let days = exercise.days
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.name)
                    .font(.uplift.text(16, weight: .medium))
                    .foregroundStyle(Color.uplift.fg)
                if days.isEmpty {
                    Text("Not in a day")
                        .font(.uplift.text(13, weight: .medium))
                        .foregroundStyle(Color.uplift.fgDim)
                } else {
                    HStack(spacing: 10) {
                        ForEach(days) { day in
                            HStack(spacing: 5) {
                                Circle().fill(day.palette.ink).frame(width: 6, height: 6)
                                Text(day.name)
                                    .font(.uplift.text(13, weight: .medium))
                                    .foregroundStyle(Color.uplift.fgMuted)
                            }
                        }
                    }
                }
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.uplift.fgDim)
        }
        .frame(minHeight: 58)
        .contentShape(Rectangle())
        .deleteDisabled(!exercise.isCustom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(exercise.name), \(days.isEmpty ? "not in a day" : days.map(\.name).joined(separator: ", "))")
        .accessibilityHint("Edit")
    }
}
