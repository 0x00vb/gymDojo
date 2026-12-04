//
//  ExerciseListView.swift
//  strength-training
//
//  In-workout overview: glass header, live HK card, day title + progress,
//  mode toggle, exercise rows (+ Add exercise final row), Finish pill bar.
//

import SwiftUI
import SwiftData

struct ExerciseListView: View {
    @Bindable var workoutVM: WorkoutViewModel

    /// Last exercise opened in Focus this session — drives the active row.
    @State private var activeExerciseID: UUID?
    @State private var showFinishConfirmation = false
    @State private var showAddPicker = false

    private var session: WorkoutSession? { workoutVM.activeSession }

    private var style: DayStyle {
        session?.style ?? DayStyle(name: "Workout", palette: .blue)
    }

    private var planned: [Exercise] {
        session?.day?.orderedExercises ?? []
    }

    /// Exercises added during this session that aren't part of the day.
    private var added: [Exercise] {
        let plannedIDs = Set(planned.map(\.id))
        return (session?.exerciseRecordsArray ?? [])
            .sorted { $0.sortOrder < $1.sortOrder }
            .compactMap(\.exercise)
            .filter { !plannedIDs.contains($0.id) }
    }

    private var sections: [(title: String?, exercises: [Exercise])] {
        added.isEmpty ? [(nil, planned)] : [(nil, planned), ("Added today", added)]
    }

    private var flatExercises: [Exercise] {
        sections.flatMap(\.exercises)
    }

    private var completedCount: Int {
        flatExercises.filter { hasSets($0) }.count
    }

    private func hasSets(_ exercise: Exercise) -> Bool {
        workoutVM.currentRecord(for: exercise)?.setsArray.isEmpty == false
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        Color.clear.frame(height: 56)
                        titleSection
                            .reveal()
                        progressBar
                            .reveal(delay: 0.04)
                        modeToggle
                            .reveal(delay: 0.08)
                        exerciseListSection
                            .reveal(delay: 0.12)
                        addExerciseRow
                            .reveal(delay: 0.16)
                    }
                    .padding(.bottom, 110)   // pill bar clearance
                }
                .appBackground()
                .scrollIndicators(.hidden)
                .safeAreaPadding(.top, 8)

                GlassHeader {
                    CircleButton(icon: "chevron.down", accessibilityLabel: "Minimize workout") {
                        workoutVM.suspendSession()
                    }
                    Spacer()
                    if let session {
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            Text(WorkoutFormat.elapsed(context.date.timeIntervalSince(session.date)))
                                .font(.uplift.mono(13, weight: .semibold))
                                .foregroundStyle(Color.uplift.fgMuted)
                                .contentTransition(.numericText())
                                .accessibilityLabel("Elapsed workout time")
                                .accessibilityValue(WorkoutFormat.elapsed(context.date.timeIntervalSince(session.date)))
                        }
                    }
                    Spacer()
                    overflowMenu
                }
            }
            .safeAreaInset(edge: .bottom) {
                finishBar
            }
            .toolbar(.hidden, for: .navigationBar)
            .confirmationDialog(
                "Finish Workout?",
                isPresented: $showFinishConfirmation,
                titleVisibility: .visible
            ) {
                Button("Finish Workout") { workoutVM.finishSession() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You completed \(completedCount) exercise\(completedCount == 1 ? "" : "s") this session.")
            }
            .sheet(isPresented: $showAddPicker) {
                ExercisePicker(title: "Add exercise", excludedIDs: Set(flatExercises.map(\.id))) { picked in
                    withMotion(Motion.smooth) { picked.forEach(workoutVM.addExerciseToSession) }
                }
            }
        }
    }

    // MARK: - Sections

    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                DayChip(style: style, size: .sm)
                Text(style.name)
                    .font(.uplift.display(28, weight: .bold))
                    .kerning(-0.6)
                    .foregroundStyle(Color.uplift.fg)
            }
            (
                Text("\(completedCount) of \(flatExercises.count)")
                    .font(.uplift.mono(13, weight: .semibold))
                + Text(" complete")
                    .font(.uplift.text(13, weight: .medium))
            )
            .foregroundStyle(Color.uplift.fgMuted)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 12)
    }

    private var progressBar: some View {
        let fraction = flatExercises.isEmpty
            ? 0.0
            : Double(completedCount) / Double(flatExercises.count)
        return GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.uplift.fgFaint)
                Capsule().fill(style.palette.ink)
                    .frame(width: geo.size.width * fraction)
            }
        }
        .frame(height: 6)
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
        .motion(Motion.smooth, value: fraction)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(completedCount) of \(flatExercises.count) exercises complete")
    }

    private var modeToggle: some View {
        UpliftSegmentedControl(
            segments: [
                UpliftSegment(id: TrainingMode.highWeightLowReps.rawValue, label: "Strength"),
                UpliftSegment(id: TrainingMode.lowWeightHighReps.rawValue, label: "Endurance"),
            ],
            selection: Binding(
                get: { workoutVM.selectedMode.rawValue },
                set: { workoutVM.selectedMode = TrainingMode(rawValue: $0) ?? .highWeightLowReps }
            )
        )
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
    }

    private var exerciseListSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(sections.enumerated()), id: \.offset) { _, section in
                if let title = section.title {
                    Text(title)
                        .font(.uplift.text(13, weight: .semibold))
                        .foregroundStyle(Color.uplift.fgMuted)
                        .padding(.top, 10)
                        .padding(.leading, 4)
                }
                ForEach(Array(section.exercises.enumerated()), id: \.element.id) { index, exercise in
                    NavigationLink {
                        FocusView(
                            workoutVM: workoutVM,
                            exercise: exercise,
                            liftIndex: (flatExercises.firstIndex(where: { $0.id == exercise.id }) ?? 0) + 1,
                            totalLifts: flatExercises.count
                        )
                        .onAppear { activeExerciseID = exercise.id }
                    } label: {
                        let rowData = rowData(for: exercise)
                        ExerciseListRow(
                            name: exercise.name,
                            lastSets: rowData.lastSets,
                            targetWeight: rowData.targetWeight,
                            targetReps: rowData.targetReps,
                            state: rowState(for: exercise, number: index + 1)
                        )
                    }
                    .buttonStyle(.neuPress)
                    .settleTransition()
                }
            }
        }
        .padding(.horizontal, 20)
        .motion(Motion.smooth, value: flatExercises.map(\.id))
    }

    private var addExerciseRow: some View {
        Button {
            showAddPicker = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .semibold))
                Text("Add exercise")
                    .font(.uplift.text(15, weight: .semibold))
            }
            .foregroundStyle(Color.uplift.fgMuted)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.uplift.fgFaint, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
            }
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.neuPress)
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var finishBar: some View {
        PillBottomBar {
            Button {
                showFinishConfirmation = true
            } label: {
                HStack(spacing: 6) {
                    Text("Finish workout")
                        .font(.uplift.text(15, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.uplift.accent, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .foregroundStyle(Color.uplift.onAccent)
            }
            .buttonStyle(.neuPress)
        }
        .padding(.bottom, 12)
    }

    private var overflowMenu: some View {
        Menu {
            Button(role: .destructive) {
                // Cancel = suspend first, then run the existing destructive flow
                // from Today (which owns the confirmation dialogs).
                workoutVM.suspendSession()
                workoutVM.showCancelConfirmation = true
            } label: {
                Label("Cancel workout", systemImage: "xmark")
            }
        } label: {
            ZStack {
                Circle().fill(.neuRaised)
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.uplift.fg)
            }
            .frame(width: 36, height: 36)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("More options")
    }

    // MARK: - Row data

    private func rowState(for exercise: Exercise, number: Int) -> ExerciseListRow.RowState {
        if hasSets(exercise) { return .completed }
        if exercise.id == activeExerciseID { return .active }
        return .pending(number: number)
    }

    private func rowData(for exercise: Exercise) -> (lastSets: Int?, targetWeight: Double?, targetReps: Int?) {
        let modeRaw = workoutVM.selectedMode.rawValue
        let lastRecord = exercise.recordsArray
            .filter { $0.trainingMode.rawValue == modeRaw && $0.session?.isCompleted == true }
            .max { ($0.session?.date ?? .distantPast) < ($1.session?.date ?? .distantPast) }
        let lastSets = lastRecord.map { $0.setsArray.filter { !$0.isWarmup }.count }
        let recent = workoutVM.recentAverage(for: exercise, mode: workoutVM.selectedMode)
        let target = workoutVM.suggestion(for: exercise, mode: workoutVM.selectedMode)?.targetWeight
        return (
            lastSets: (lastSets ?? 0) > 0 ? lastSets : nil,
            targetWeight: target ?? recent?.weight,
            targetReps: recent?.reps
        )
    }
}

#Preview {
    ExerciseListView(workoutVM: {
        let vm = WorkoutViewModel(
            modelContext: previewContainer.mainContext,
            healthKitService: HealthKitWorkoutService()
        )
        return vm
    }())
    .modelContainer(previewContainer)
    .preferredColorScheme(.dark)
}
