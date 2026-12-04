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
    @State private var deleting: Exercise?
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

    private var deleteMessage: String {
        guard let deleting else { return "" }
        let days = deleting.days.map(\.name)
        let sets = deleting.recordsArray.reduce(0) { $0 + $1.setsArray.count }
        var parts: [String] = []
        if !days.isEmpty { parts.append("It leaves \(days.joined(separator: ", ")).") }
        if sets > 0 { parts.append("Its \(sets) logged set\(sets == 1 ? "" : "s") will be deleted.") }
        return parts.isEmpty ? "This can't be undone." : parts.joined(separator: " ") + " This can't be undone."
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
                            .listRowBackground(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(.neuRaised)
                                    .padding(.vertical, 4)
                                    .padding(.horizontal, 20)
                            )
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 12, leading: 34, bottom: 12, trailing: 34))
                        }
                        .onDelete { indexSet in
                            deleting = indexSet.map { group.exercises[$0] }.first { $0.isCustom }
                        }
                    } header: {
                        Text(group.muscle.uppercased())
                            .font(.uplift.text(11, weight: .semibold))
                            .kerning(0.8)
                            .foregroundStyle(Color.uplift.fgDim)
                            .padding(.top, 4)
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
            .listSectionSpacing(18)
            .scrollContentBackground(.hidden)
            .appBackground()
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
            .confirmationDialog(
                "Delete \(deleting?.name ?? "exercise")?",
                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    if let deleting { modelContext.delete(deleting) }
                    try? modelContext.save()
                    deleting = nil
                }
            } message: {
                Text(deleteMessage)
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
