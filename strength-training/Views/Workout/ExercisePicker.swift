//
//  ExercisePicker.swift
//  strength-training
//
//  Multi-select over the exercise library, grouped by muscle. Used to fill a
//  day and to add exercises mid-workout. Exercises created here arrive selected.
//

import SwiftUI
import SwiftData

struct ExercisePicker: View {
    let title: String
    /// Already in the day or session; not offered.
    let excludedIDs: Set<UUID>
    let onAdd: ([Exercise]) -> Void

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.sortOrder) private var allExercises: [Exercise]
    @State private var searchText = ""
    @State private var selectedIDs: [UUID] = []
    @State private var showNewExercise = false

    private var candidates: [Exercise] {
        allExercises.filter { exercise in
            !excludedIDs.contains(exercise.id)
                && (searchText.isEmpty || exercise.name.localizedCaseInsensitiveContains(searchText)
                    || exercise.muscleGroup.localizedCaseInsensitiveContains(searchText))
        }
    }

    private var groups: [(muscle: String, exercises: [Exercise])] {
        var order: [String] = []
        var byMuscle: [String: [Exercise]] = [:]
        for exercise in candidates {
            let muscle = exercise.muscleGroup.isEmpty ? "Other" : exercise.muscleGroup
            if byMuscle[muscle] == nil { order.append(muscle) }
            byMuscle[muscle, default: []].append(exercise)
        }
        return order.map { ($0, byMuscle[$0] ?? []) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            SearchField(placeholder: "Search", text: $searchText)
                .padding(.horizontal, 20)
                .padding(.bottom, 8)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    ForEach(groups, id: \.muscle) { group in
                        section(group.muscle, group.exercises)
                    }
                    if groups.isEmpty {
                        Text(searchText.isEmpty ? "Every exercise is already here." : "No matches.")
                            .font(.uplift.text(14, weight: .medium))
                            .foregroundStyle(Color.uplift.fgMuted)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 120)
                .motion(Motion.smooth, value: candidates.map(\.id))
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .background(Color.uplift.bgElev.opacity(0.90))
        .safeAreaInset(edge: .bottom) { addBar }
        .sensoryFeedback(.selection, trigger: selectedIDs)
        .presentationDetents([.fraction(0.82), .large])
        .presentationBackground(.thinMaterial)
        .presentationCornerRadius(28)
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $showNewExercise) {
            AddExerciseView(onSaved: { created in
                selectedIDs.append(created.id)
            }, showsDays: false)
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.uplift.display(22, weight: .bold))
                .kerning(-0.4)
                .foregroundStyle(Color.uplift.fg)
                .lineLimit(1)
            Spacer()
            Button("New exercise") { showNewExercise = true }
                .font(.uplift.text(15, weight: .semibold))
                .foregroundStyle(Color.uplift.accent)
                .buttonStyle(.neuPress)
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .padding(.bottom, 14)
    }

    private func section(_ muscle: String, _ exercises: [Exercise]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(muscle)
                .font(.uplift.text(13, weight: .semibold))
                .foregroundStyle(Color.uplift.fgMuted)
                .padding(.leading, 4)
            VStack(spacing: 0) {
                ForEach(Array(exercises.enumerated()), id: \.element.id) { index, exercise in
                    row(exercise)
                    if index < exercises.count - 1 {
                        Rectangle().fill(Color.uplift.hairline).frame(height: 0.5).padding(.leading, 16)
                    }
                }
            }
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.neuRaised))
        }
    }

    private func row(_ exercise: Exercise) -> some View {
        let isSelected = selectedIDs.contains(exercise.id)
        return Button {
            withMotion(Motion.snappy) {
                if isSelected {
                    selectedIDs.removeAll { $0 == exercise.id }
                } else {
                    selectedIDs.append(exercise.id)
                }
            }
        } label: {
            HStack(spacing: 12) {
                Text(exercise.name)
                    .font(.uplift.text(16, weight: .medium))
                    .foregroundStyle(Color.uplift.fg)
                Spacer(minLength: 8)
                CheckMark(isOn: isSelected)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.neuPress)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private var addBar: some View {
        let count = selectedIDs.count
        return PillBottomBar {
            Button {
                let byID = Dictionary(allExercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
                onAdd(selectedIDs.compactMap { byID[$0] })
                dismiss()
            } label: {
                Text(count == 0 ? "Select exercises" : "Add \(count) exercise\(count == 1 ? "" : "s")")
                    .font(.uplift.text(16, weight: .semibold))
                    .contentTransition(.numericText(value: Double(count)))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(
                        count == 0 ? Color.uplift.fgFaint : Color.uplift.accent,
                        in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                    )
                    .foregroundStyle(count == 0 ? Color.uplift.fgMuted : Color.uplift.onAccent)
            }
            .buttonStyle(.neuPress)
            .disabled(count == 0)
            .motion(Motion.snappy, value: count)
        }
        .padding(.bottom, 8)
    }
}

/// Selection mark: an empty well that fills with the accent and a check.
struct CheckMark: View {
    let isOn: Bool
    var tint: Color = .uplift.accent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle().fill(.neuInset)
            Circle()
                .fill(tint)
                .scaleEffect(isOn || reduceMotion ? 1 : 0.4)
                .opacity(isOn ? 1 : 0)
            Image(systemName: "checkmark")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.uplift.onAccent)
                .scaleEffect(isOn || reduceMotion ? 1 : 0.8)
                .opacity(isOn ? 1 : 0)
                .symbolEffect(.bounce, value: isOn)
        }
        .frame(width: 24, height: 24)
        .motion(Motion.snappy, value: isOn)
        .accessibilityHidden(true)
    }
}
