//
//  AddExerciseView.swift
//  strength-training
//

import SwiftUI
import SwiftData

struct AddExerciseView: View {
    var editing: Exercise? = nil
    var preselectedDayIDs: Set<UUID> = []
    var onSaved: ((Exercise) -> Void)? = nil
    /// Off when opened from a picker: the day being edited decides membership on its own Save.
    var showsDays = true

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.sortOrder) private var allExercises: [Exercise]
    @Query(sort: \WorkoutDay.sortOrder) private var days: [WorkoutDay]

    @State private var name = ""
    @State private var muscleGroup = ""
    @State private var dayIDs: Set<UUID> = []
    @FocusState private var nameFocused: Bool

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }

    private var nameTaken: Bool {
        allExercises.contains { $0.id != editing?.id && $0.name.caseInsensitiveCompare(trimmedName) == .orderedSame }
    }

    /// Existing muscle groups not already typed, as one-tap fills.
    private var muscleSuggestions: [String] {
        var seen = Set<String>()
        let typed = muscleGroup.trimmingCharacters(in: .whitespaces)
        return allExercises.map(\.muscleGroup).filter { muscle in
            !muscle.isEmpty && muscle != typed && seen.insert(muscle).inserted
                && (typed.isEmpty || muscle.localizedCaseInsensitiveContains(typed))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SheetHeader(
                title: editing == nil ? "New exercise" : "Edit exercise",
                confirm: editing == nil ? "Add" : "Save",
                canConfirm: !trimmedName.isEmpty && !nameTaken,
                onCancel: { dismiss() },
                onConfirm: save
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 8) {
                        FormField("Name") {
                            TextField("Hammer Curl", text: $name)
                                .focused($nameFocused)
                                .submitLabel(.next)
                        }
                        if nameTaken {
                            Text("\(trimmedName) is already in your library.")
                                .font(.uplift.text(13, weight: .medium))
                                .foregroundStyle(Color.uplift.down)
                                .padding(.leading, 4)
                                .settleTransition()
                        }
                    }
                    .motion(Motion.snappy, value: nameTaken)

                    VStack(alignment: .leading, spacing: 10) {
                        FormField("Muscle group") {
                            TextField("Optional", text: $muscleGroup)
                                .textInputAutocapitalization(.words)
                        }
                        if !muscleSuggestions.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(muscleSuggestions, id: \.self) { muscle in
                                        FilterChip(label: muscle, isSelected: false) {
                                            withMotion(Motion.snappy) { muscleGroup = muscle }
                                        }
                                    }
                                }
                                .padding(.vertical, 12)
                                .padding(.horizontal, 4)
                            }
                            .scrollClipDisabled()
                        }
                    }

                    if showsDays, !days.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            FormLabel("Days")
                            FlowLayout(spacing: 10) {
                                ForEach(days) { day in
                                    DayToggle(style: day.style, isOn: dayIDs.contains(day.id)) {
                                        withMotion(Motion.snappy) {
                                            if dayIDs.contains(day.id) { dayIDs.remove(day.id) } else { dayIDs.insert(day.id) }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.uplift.bgElev.opacity(0.88))
        .sensoryFeedback(.selection, trigger: dayIDs)
        .presentationDetents([showsDays ? .height(540) : .height(380), .large])
        .presentationBackground(.thinMaterial)
        .presentationCornerRadius(28)
        .presentationDragIndicator(.visible)
        .onAppear {
            if let editing {
                name = editing.name
                muscleGroup = editing.muscleGroup
                dayIDs = Set(editing.days.map(\.id))
            } else {
                dayIDs = preselectedDayIDs
            }
        }
    }

    private func save() {
        let exercise: Exercise
        if let editing {
            exercise = editing
        } else {
            exercise = Exercise(
                name: trimmedName,
                sortOrder: (allExercises.map(\.sortOrder).max() ?? -1) + 1,
                isCustom: true
            )
            modelContext.insert(exercise)
        }
        exercise.name = trimmedName
        exercise.muscleGroup = muscleGroup.trimmingCharacters(in: .whitespaces)

        for day in days where showsDays {
            let current = day.orderedExercises
            let isIn = current.contains { $0.id == exercise.id }
            if dayIDs.contains(day.id), !isIn {
                day.setExercises(current + [exercise], in: modelContext)
            } else if !dayIDs.contains(day.id), isIn {
                day.setExercises(current.filter { $0.id != exercise.id }, in: modelContext)
            }
        }
        try? modelContext.save()
        onSaved?(exercise)
        dismiss()
    }
}

/// A day the exercise can belong to: raised when off, washed in the day's ink when on.
struct DayToggle: View {
    let style: DayStyle
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Circle()
                    .fill(style.palette.ink)
                    .frame(width: 8, height: 8)
                Text(style.name)
                    .font(.uplift.text(15, weight: .semibold))
                    .foregroundStyle(isOn ? style.palette.ink : Color.uplift.fgMuted)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 40)
            .background {
                Capsule().fill(isOn ? AnyShapeStyle(.neuInset) : AnyShapeStyle(.neuRaised))
                    .overlay { Capsule().fill(style.palette.wash.opacity(isOn ? 1 : 0)) }
            }
            .motion(Motion.snappy, value: isOn)
        }
        .buttonStyle(.neuPress)
        .accessibilityLabel(style.name)
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}
