//
//  DayEditorView.swift
//  strength-training
//
//  Create or edit a workout day. Edits happen on a draft and are written on
//  Save, so Cancel always leaves the day untouched.
//

import SwiftUI
import SwiftData

struct DayEditorView: View {
    var day: WorkoutDay? = nil

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \WorkoutDay.sortOrder) private var days: [WorkoutDay]

    @State private var name = ""
    @State private var palette: DayPalette = .blue
    @State private var exercises: [Exercise] = []
    @State private var showPicker = false
    @State private var confirmDelete = false
    @State private var loaded = false
    @FocusState private var nameFocused: Bool

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }

    private var nameTaken: Bool {
        days.contains { $0.id != day?.id && $0.name.caseInsensitiveCompare(trimmedName) == .orderedSame }
    }

    private var canSave: Bool { !trimmedName.isEmpty && !nameTaken }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(
                title: day == nil ? "New day" : "Edit day",
                confirm: "Save",
                canConfirm: canSave,
                onCancel: { dismiss() },
                onConfirm: save
            )
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        FormField("Name") {
                            TextField("Push", text: $name)
                                .focused($nameFocused)
                                .textInputAutocapitalization(.words)
                                .submitLabel(.done)
                        }
                        if nameTaken {
                            Text("You already have a day called \(trimmedName).")
                                .font(.uplift.text(13, weight: .medium))
                                .foregroundStyle(Color.uplift.down)
                                .padding(.leading, 4)
                                .settleTransition()
                        }
                    }
                    .motion(Motion.snappy, value: nameTaken)
                    .plainRow(top: 4)

                    VStack(alignment: .leading, spacing: 10) {
                        FormLabel("Color")
                        PalettePicker(selection: $palette)
                    }
                    .plainRow(top: 18)
                }

                Section {
                    ForEach(exercises) { exercise in
                        HStack(spacing: 12) {
                            Text(exercise.name)
                                .font(.uplift.text(16, weight: .medium))
                                .foregroundStyle(Color.uplift.fg)
                            Spacer(minLength: 8)
                            if !exercise.muscleGroup.isEmpty {
                                Text(exercise.muscleGroup)
                                    .font(.uplift.text(13, weight: .medium))
                                    .foregroundStyle(Color.uplift.fgMuted)
                            }
                        }
                        .frame(minHeight: 44)
                        .listRowBackground(Color.clear)
                        .listRowSeparatorTint(Color.uplift.hairlineStrong)
                        .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                    }
                    .onMove { from, to in
                        withMotion(Motion.smooth) { exercises.move(fromOffsets: from, toOffset: to) }
                    }
                    .onDelete { offsets in
                        withMotion(Motion.smooth) { exercises.remove(atOffsets: offsets) }
                    }

                    Button {
                        showPicker = true
                    } label: {
                        Label("Add exercises", systemImage: "plus")
                            .font(.uplift.text(16, weight: .semibold))
                            .foregroundStyle(Color.uplift.accent)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.neuRaised)
                            )
                    }
                    .buttonStyle(.neuPress)
                    .plainRow(top: 14)
                    .moveDisabled(true)
                    .deleteDisabled(true)
                } header: {
                    HStack {
                        FormLabel("Exercises")
                        Spacer()
                        if !exercises.isEmpty {
                            Text("\(exercises.count)")
                                .font(.uplift.mono(13, weight: .semibold))
                                .foregroundStyle(Color.uplift.fgMuted)
                                .contentTransition(.numericText(value: Double(exercises.count)))
                                .motion(Motion.snappy, value: exercises.count)
                        }
                    }
                    .padding(.top, 14)
                    .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 6, trailing: 24))
                }

                if day != nil {
                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        Text("Delete day")
                            .font(.uplift.text(16, weight: .medium))
                            .foregroundStyle(Color.uplift.down)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.neuPress)
                    .plainRow(top: 28)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .environment(\.editMode, .constant(.active))
            .scrollDismissesKeyboard(.immediately)
        }
        .background(Color.uplift.bgElev)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $showPicker) {
            ExercisePicker(
                title: trimmedName.isEmpty ? "Add exercises" : "Add to \(trimmedName)",
                excludedIDs: Set(exercises.map(\.id))
            ) { picked in
                withMotion(Motion.smooth) { exercises.append(contentsOf: picked) }
            }
        }
        .confirmationDialog("Delete \(day?.name ?? "day")?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete day", role: .destructive, action: deleteDay)
        } message: {
            Text("Its exercises stay in your library, and past workouts stay in History.")
        }
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let day {
            name = day.name
            palette = day.palette
            exercises = day.orderedExercises
        } else {
            palette = .next(after: days.map(\.palette))
            nameFocused = true
        }
    }

    private func save() {
        let target: WorkoutDay
        if let day {
            target = day
        } else {
            target = WorkoutDay(name: trimmedName, palette: palette, sortOrder: (days.map(\.sortOrder).max() ?? -1) + 1)
            modelContext.insert(target)
        }
        target.name = trimmedName
        target.palette = palette
        target.setExercises(exercises, in: modelContext)
        try? modelContext.save()
        dismiss()
    }

    private func deleteDay() {
        guard let day else { return }
        for session in day.sessions ?? [] {
            session.dayName = day.name
            session.dayPaletteRaw = day.paletteRaw
        }
        modelContext.delete(day)
        try? modelContext.save()
        dismiss()
    }
}

/// Six swatches; the chosen one sits in a ring.
struct PalettePicker: View {
    @Binding var selection: DayPalette

    var body: some View {
        HStack(spacing: 0) {
            ForEach(DayPalette.allCases) { palette in
                let isOn = palette == selection
                Button {
                    withMotion(Motion.snappy) { selection = palette }
                } label: {
                    Circle()
                        .fill(palette.ink)
                        .frame(width: 28, height: 28)
                        .padding(5)
                        .background { Circle().fill(isOn ? AnyShapeStyle(.neuInset) : AnyShapeStyle(.neuRaised)) }
                        .overlay {
                            Circle().strokeBorder(palette.ink.opacity(isOn ? 0.9 : 0), lineWidth: 2)
                        }
                        .scaleEffect(isOn ? 1 : 0.9)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.neuPress)
                .accessibilityLabel(String(describing: palette).capitalized)
                .accessibilityAddTraits(isOn ? [.isSelected] : [])
            }
        }
        .motion(Motion.snappy, value: selection)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

private extension View {
    /// A List row that shows only its own content: no background, separator or default inset.
    func plainRow(top: CGFloat) -> some View {
        listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: top, leading: 20, bottom: 0, trailing: 20))
            .moveDisabled(true)
            .deleteDisabled(true)
    }
}
