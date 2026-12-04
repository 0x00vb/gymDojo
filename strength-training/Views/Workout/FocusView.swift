//
//  FocusView.swift
//  strength-training
//
//  Per-exercise logging screen: glass header, live HK card, title, history
//  strip, sets card, sticky steppers + Log set pill bar.
//

import SwiftUI
import SwiftData

struct FocusView: View {
    @Bindable var workoutVM: WorkoutViewModel
    let exercise: Exercise
    let liftIndex: Int      // 1-based position in the session list
    let totalLifts: Int

    @Environment(\.dismiss) private var dismiss
    @Environment(\.weightUnit) private var weightUnit
    @State private var focusVM: FocusViewModel?

    private var loggedSets: [SetRecord] {
        (workoutVM.currentRecord(for: exercise)?.setsArray ?? [])
            .sorted { $0.setNumber < $1.setNumber }
    }

    /// Prior completed sessions of this exercise in the current mode,
    /// oldest-first, warmups excluded.
    private var historyEntries: [PrevSessionsStripData.Entry] {
        let modeRaw = workoutVM.selectedMode.rawValue
        let sessions = exercise.recordsArray
            .filter { $0.trainingMode.rawValue == modeRaw && $0.session?.isCompleted == true }
            .sorted { ($0.session?.date ?? .distantPast) < ($1.session?.date ?? .distantPast) }
            .map { record in
                PrevSessionsStripData.SessionSets(
                    id: record.id,
                    date: record.session?.date ?? .distantPast,
                    sets: record.setsArray
                        .filter { !$0.isWarmup }
                        .sorted { $0.setNumber < $1.setNumber }
                        .map { .init(weight: $0.weightLbs, reps: $0.reps) }
                )
            }
        return PrevSessionsStripData.entries(from: sessions)
    }

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Color.clear.frame(height: 56)   // glass-header clearance
                    titleSection
                        .reveal()
                    PrevSessionsStrip(entries: historyEntries)
                        .padding(.bottom, 14)
                        .reveal(delay: 0.06)
                    FocusSetsCard(sets: loggedSets) { set in
                        let countBefore = loggedSets.count
                        withMotion(Motion.smooth) {
                            workoutVM.deleteSet(set, from: exercise)
                        }
                        updateLiveActivity(setNumber: max(0, countBefore - 1))
                    }
                    .padding(.horizontal, 20)
                    .reveal(delay: 0.1)
                }
                .padding(.bottom, 16)
            }
            .appBackground()
            .scrollIndicators(.hidden)
            .safeAreaPadding(.top, 8)

            GlassHeader {
                CircleButton(icon: "chevron.left", accessibilityLabel: "Back to exercise list") {
                    dismiss()
                }
                Spacer()
                Text("\(liftIndex) / \(totalLifts)")
                    .font(.uplift.mono(13, weight: .semibold))
                    .foregroundStyle(Color.uplift.fgMuted)
                Spacer()
                overflowMenu
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let focusVM {
                VStack(spacing: 12) {
                    stepperFooter(focusVM)
                    actionBar(focusVM)
                }
                .padding(.top, 8)
                .background {
                    // Content fades out under the sticky footer
                    LinearGradient(   // design-ok: content fades under the sticky footer
                        colors: [Color.uplift.bgElev.opacity(0), Color.uplift.bgElev],
                        startPoint: .top, endPoint: .bottom
                    )
                    .ignoresSafeArea(edges: .bottom)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .fullScreenCover(item: $workoutVM.pendingCelebration) { context in
            PRCelebrationView(context: context) {
                workoutVM.pendingCelebration = nil
            }
        }
        .onAppear {
            if focusVM == nil {
                let vm = FocusViewModel(prefill: currentPrefill(), unit: weightUnit)
                focusVM = vm
                updateLiveActivity(restStartedAt: vm.restAnchor)
            } else {
                updateLiveActivity()
            }
        }
        .onChange(of: workoutVM.selectedMode) {
            focusVM?.apply(prefill: currentPrefill(), unit: weightUnit)
            updateLiveActivity()
        }
    }

    // MARK: - Live Activity

    /// Planned exercises plus anything added during this session, in the same
    /// order the workout list uses.
    private var sessionExercises: [Exercise] {
        guard let session = workoutVM.activeSession else { return [] }
        let planned = session.day?.orderedExercises ?? []
        let plannedIDs = Set(planned.map(\.id))
        let added = session.exerciseRecordsArray
            .sorted { $0.sortOrder < $1.sortOrder }
            .compactMap(\.exercise)
            .filter { !plannedIDs.contains($0.id) }
        return planned + added
    }

    private func updateLiveActivity(restStartedAt: Date? = nil, setNumber: Int? = nil) {
        guard let session = workoutVM.activeSession else { return }
        let list = sessionExercises
        guard !list.isEmpty else { return }

        let index = (list.firstIndex(where: { $0.id == exercise.id }) ?? 0) + 1
        let next = index < list.count ? list[index] : nil
        let sets = setNumber ?? workoutVM.currentRecord(for: exercise)?.setsArray.count ?? 0
        let anchor = restStartedAt ?? focusVM?.restAnchor ?? .now

        Task {
            await WorkoutLiveActivityService.shared.startOrUpdate(
                sessionID: session.id,
                dayName: session.style.name,
                paletteRaw: session.style.palette.rawValue,
                currentExercise: exercise.name,
                nextExercise: next?.name,
                exerciseIndex: index,
                totalExercises: list.count,
                setNumber: sets,
                restStartedAt: anchor
            )
        }
    }

    // MARK: - Sections

    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let style = workoutVM.activeSession?.style {
                HStack(spacing: 8) {
                    Capsule()
                        .fill(style.palette.ink)
                        .frame(width: 4, height: 14)
                    Text(style.name)
                        .font(.uplift.text(13, weight: .semibold))
                        .foregroundStyle(style.palette.ink)
                }
            }
            Text(exercise.name)
                .font(.uplift.display(30, weight: .bold))
                .kerning(-0.7)
                .foregroundStyle(Color.uplift.fg)
                .lineLimit(2)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 14)
    }

    private var overflowMenu: some View {
        Menu {
            Button {
                workoutVM.selectedMode = workoutVM.selectedMode == .highWeightLowReps
                    ? .lowWeightHighReps
                    : .highWeightLowReps
            } label: {
                let next = workoutVM.selectedMode == .highWeightLowReps ? "Endurance" : "Strength"
                Label("Switch to \(next) mode", systemImage: "arrow.triangle.2.circlepath")
            }
        } label: {
            // Matches CircleButton visuals; Menu owns the tap.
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

    private func stepperFooter(_ focusVM: FocusViewModel) -> some View {
        @Bindable var vm = focusVM
        return HStack(spacing: 10) {
            UpliftStepper(
                label: "Weight", unit: weightUnit.label,
                value: weightBinding(focusVM),
                step: weightUnit.step,
                range: 0...weightUnit.displayValue(fromLbs: 1000),
                targetDelta: focusVM.weightDeltaText(unit: weightUnit),
                onUserEdit: { focusVM.userEdited() }
            )
            UpliftStepper(
                label: "Reps",
                value: $vm.reps, step: 1, range: 1...100,
                targetDelta: focusVM.repsDeltaText,
                onUserEdit: { focusVM.userEdited() }
            )
        }
        .padding(.horizontal, 12)
    }

    /// The stepper works in display units; the view model and storage stay in pounds.
    private func weightBinding(_ focusVM: FocusViewModel) -> Binding<Double> {
        Binding(
            get: { weightUnit.displayValue(fromLbs: focusVM.weight) },
            set: { focusVM.weight = weightUnit.lbs(fromDisplay: $0) }
        )
    }

    private func actionBar(_ focusVM: FocusViewModel) -> some View {
        PillBottomBar {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                HStack(spacing: 6) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.uplift.fgMuted)
                        .accessibilityHidden(true)
                    Text(WorkoutFormat.elapsed(context.date.timeIntervalSince(focusVM.restAnchor)))
                        .font(.uplift.mono(14, weight: .semibold))
                        .foregroundStyle(Color.uplift.fg)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Rest time")
                .accessibilityValue(WorkoutFormat.elapsed(context.date.timeIntervalSince(focusVM.restAnchor)))
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)

            Button {
                logSet(focusVM)
            } label: {
                HStack(spacing: 6) {
                    Text("Log set")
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

    // MARK: - Actions

    private func currentPrefill() -> FocusTargetLogic.Prefill {
        FocusTargetLogic.prefill(
            suggestion: workoutVM.suggestion(for: exercise, mode: workoutVM.selectedMode),
            recent: workoutVM.recentAverage(for: exercise, mode: workoutVM.selectedMode),
            lastBest: lastSessionBestSet()
        )
    }

    /// Best (heaviest) set of the most recent completed session in the current
    /// mode — the dress baseline. Sets are passed as-logged (warmups included),
    /// matching the algorithm's `bestSet` convention via FocusTargetLogic.lastBest.
    private func lastSessionBestSet() -> (weight: Double, reps: Int)? {
        let modeRaw = workoutVM.selectedMode.rawValue
        let lastRecord = exercise.recordsArray
            .filter { $0.trainingMode.rawValue == modeRaw && $0.session?.isCompleted == true }
            .max { ($0.session?.date ?? .distantPast) < ($1.session?.date ?? .distantPast) }
        guard let sets = lastRecord?.setsArray.map({ (weight: $0.weightLbs, reps: $0.reps) })
        else { return nil }
        return FocusTargetLogic.lastBest(from: sets)
    }

    private func logSet(_ focusVM: FocusViewModel) {
        let setsBefore = workoutVM.currentRecord(for: exercise)?.setsArray.count ?? 0
        workoutVM.addSet(exercise: exercise, weight: focusVM.weight, reps: Int(focusVM.reps))
        focusVM.setLogged()
        updateLiveActivity(restStartedAt: focusVM.restAnchor, setNumber: setsBefore + 1)
    }
}

#Preview {
    NavigationStack {
        FocusView(
            workoutVM: WorkoutViewModel(
                modelContext: previewContainer.mainContext,
                healthKitService: HealthKitWorkoutService()
            ),
            exercise: {
                let descriptor = FetchDescriptor<Exercise>(sortBy: [SortDescriptor(\.sortOrder)])
                return (try? previewContainer.mainContext.fetch(descriptor))?.first
                    ?? Exercise(name: "Back Squat", muscleGroup: "Quads", sortOrder: 0)
            }(),
            liftIndex: 1,
            totalLifts: 6
        )
    }
    .modelContainer(previewContainer)
    .preferredColorScheme(.dark)
}
