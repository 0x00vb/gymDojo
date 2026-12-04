//
//  TodayView.swift
//  strength-training
//
//  Workout-tab root when no session is active. Day picker + start/resume,
//  suspended-session UX, Yesterday row, This Week card.
//

import SwiftUI
import SwiftData

struct TodayView: View {
    @Bindable var workoutVM: WorkoutViewModel

    @Environment(\.weightUnit) private var weightUnit
    @State private var todayVM = TodayViewModel()
    /// Day pending the "Replace Current Workout?" confirmation.
    @State private var confirmingDay: WorkoutDay?
    @State private var editingDay: WorkoutDay?
    @State private var creatingDay = false

    @Query(sort: \WorkoutDay.sortOrder) private var days: [WorkoutDay]

    @Query(
        filter: #Predicate<WorkoutSession> { $0.isCompleted == true },
        sort: \WorkoutSession.date,
        order: .reverse
    )
    private var completedSessions: [WorkoutSession]

    private var mostRecent: WorkoutSession? { completedSessions.first }

    private var weekSessions: [WorkoutSession] {
        var cal = Calendar.current
        cal.firstWeekday = 2
        guard let week = cal.dateInterval(of: .weekOfYear, for: .now) else { return [] }
        return completedSessions.filter { week.contains($0.date) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                        .padding(.bottom, 20)
                        .reveal()
                    dayPicker
                        .reveal(delay: 0.05)
                    if !days.isEmpty {
                        startButton
                            .padding(.top, 16)
                            .reveal(delay: 0.1)
                    }
                    if workoutVM.suspendedSession != nil {
                        cancelLink
                            .reveal(delay: 0.12)
                    }
                    yesterdaySection
                        .reveal(delay: 0.14)
                    thisWeekSection
                        .reveal(delay: 0.18)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .appBackground()
            .scrollIndicators(.hidden)
            .safeAreaPadding(.top, 8)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $workoutVM.summaryDetailSession) { session in
                SessionDetailView(session: session)
            }
        }
        .onAppear {
            todayVM.syncSelection(days: days, suspended: workoutVM.suspendedSession, mostRecent: mostRecent)
        }
        .onChange(of: days.map(\.id)) {
            todayVM.keepSelection(days: days)
        }
        .sheet(item: $editingDay) { day in
            DayEditorView(day: day)
        }
        .sheet(isPresented: $creatingDay) {
            DayEditorView()
        }
        .task {
            await todayVM.fetchLastDurations(
                days: days,
                sessions: completedSessions,
                healthKitService: workoutVM.healthKitService
            )
        }
        .confirmationDialog(
            "Cancel Workout?",
            isPresented: $workoutVM.showCancelConfirmation,
            titleVisibility: .visible
        ) {
            Button("Cancel Workout", role: .destructive) {
                workoutVM.cancelSuspendedSession()
            }
            Button("Keep Training", role: .cancel) {}
        } message: {
            let dayName = workoutVM.suspendedSession?.style.name ?? "current"
            Text("Your \(dayName) workout will be discarded. This can't be undone.")
        }
        .confirmationDialog(
            "Apple Health Workout",
            isPresented: $workoutVM.showHealthKitKeepPrompt,
            titleVisibility: .visible
        ) {
            Button("Delete from Apple Health", role: .destructive) {
                workoutVM.deleteHealthKitWorkout()
            }
            Button("Keep in Apple Health") {
                workoutVM.keepHealthKitWorkout()
            }
        } message: {
            Text("This workout is saved in Apple Health. Delete it there too?")
        }
        .onChange(of: workoutVM.showHealthKitKeepPrompt) { _, newValue in
            if !newValue {
                workoutVM.handleHealthKitPromptDismissed()
            }
        }
        .confirmationDialog(
            "Replace Current Workout?",
            isPresented: Binding(
                get: { confirmingDay != nil },
                set: { if !$0 { confirmingDay = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let day = confirmingDay {
                Button("Start \(day.name)", role: .destructive) {
                    workoutVM.abandonSuspendedAndStart(day: day)
                    confirmingDay = nil
                }
            }
            Button("Cancel", role: .cancel) {
                confirmingDay = nil
            }
        } message: {
            let count = workoutVM.suspendedInProgressExerciseCount
            let dayName = workoutVM.suspendedSession?.style.name ?? "current"
            Text("Your \(dayName) workout has \(count) exercise\(count == 1 ? "" : "s") in progress. Starting a new workout will discard it.")
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .font(.uplift.text(13, weight: .medium))
                .foregroundStyle(Color.uplift.fgMuted)
            Text("Today")
                .font(.uplift.display(34, weight: .bold))
                .kerning(-0.8)
                .foregroundStyle(Color.uplift.fg)
        }
        .padding(.top, 12)
    }

    private var dayPicker: some View {
        VStack(spacing: 12) {
            ForEach(days) { day in
                DayPickerCard(
                    style: day.style,
                    detail: detail(for: day),
                    lastDuration: todayVM.lastDurations[day.id],
                    isSelected: todayVM.selectedDayID == day.id,
                    inProgressCount: suspendedBadgeCount(for: day),
                    onEdit: { editingDay = day }
                ) {
                    withMotion(Motion.snappy) { todayVM.selectedDayID = day.id }
                }
                .settleTransition()
            }
            newDayButton
        }
        .motion(Motion.smooth, value: days.map(\.id))
        .sensoryFeedback(.selection, trigger: todayVM.selectedDayID)
    }

    private func detail(for day: WorkoutDay) -> String {
        let count = day.orderedExercises.count
        let exercises = count == 0 ? "No exercises yet" : "\(count) exercise\(count == 1 ? "" : "s")"
        let muscles = day.muscleSummary.components(separatedBy: ", ").filter { !$0.isEmpty }
        let muscleText = muscles.count > 2
            ? muscles.prefix(2).joined(separator: ", ") + " +\(muscles.count - 2)"
            : muscles.joined(separator: ", ")
        return [exercises, muscleText].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private var newDayButton: some View {
        Button {
            creatingDay = true
        } label: {
            Label(days.isEmpty ? "Create your first day" : "New day", systemImage: "plus")
                .font(.uplift.text(15, weight: .semibold))
                .foregroundStyle(days.isEmpty ? Color.uplift.accent : Color.uplift.fgMuted)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.uplift.fgFaint, style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.neuPress)
    }

    private func suspendedBadgeCount(for day: WorkoutDay) -> Int? {
        guard let suspended = workoutVM.suspendedSession,
              suspended.day?.id == day.id,
              workoutVM.suspendedInProgressExerciseCount > 0
        else { return nil }
        return workoutVM.suspendedInProgressExerciseCount
    }

    private var selectedDay: WorkoutDay? {
        days.first { $0.id == todayVM.selectedDayID }
    }

    private var isResume: Bool {
        workoutVM.suspendedSession?.day?.id == todayVM.selectedDayID
    }

    private var selectedDayIsEmpty: Bool {
        selectedDay?.orderedExercises.isEmpty ?? false
    }

    private var startButton: some View {
        Button {
            if selectedDayIsEmpty, !isResume {
                editingDay = selectedDay
            } else {
                startTapped()
            }
        } label: {
            HStack(spacing: 8) {
                Text(isResume ? "Resume" : selectedDayIsEmpty
                     ? "Add exercises to \(selectedDay?.name ?? "this day")"
                     : "Start \(selectedDay?.name ?? "workout")")
                    .contentTransition(.interpolate)
                    .font(.uplift.text(16, weight: .semibold))
                    .kerning(-0.2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.uplift.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .foregroundStyle(Color.uplift.onAccent)
            .shadow(color: Color.uplift.accent.opacity(selectedDay == nil ? 0 : 0.28), radius: 14, y: 6)
        }
        .buttonStyle(.neuPress)
        .disabled(selectedDay == nil)
        .motion(Motion.snappy, value: todayVM.selectedDayID)
    }

    private func startTapped() {
        guard let target = selectedDay else { return }
        if let suspended = workoutVM.suspendedSession,
           suspended.day?.id != target.id,
           workoutVM.suspendedHasSets {
            // Discarding logged work needs explicit confirmation.
            confirmingDay = target
        } else {
            // Resumes the same day's suspended session; silently discards set-less ones.
            workoutVM.startSession(day: target)
        }
    }

    private var cancelLink: some View {
        Button {
            workoutVM.showCancelConfirmation = true
        } label: {
            Text("Cancel workout")
                .font(.uplift.text(13, weight: .medium))
                .foregroundStyle(Color.uplift.fgMuted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
        }
        .buttonStyle(.neuPress)
    }

    @ViewBuilder
    private var yesterdaySection: some View {
        if let recent = mostRecent {
            SectionHeader(TodayStats.relativeDayLabel(for: recent.date))
            NavigationLink {
                SessionDetailView(session: recent)
            } label: {
                YesterdayCard(
                    style: recent.style,
                    volumeText: TodayStats.formatVolume(SessionMath.volume(of: recent), unit: weightUnit),
                    unit: weightUnit,
                    setCount: SessionMath.setCount(of: recent),
                    prCount: SessionMath.e1RMPRCount(for: recent, allSessions: completedSessions)
                )
            }
            .buttonStyle(.neuPress)
        }
    }

    private var thisWeekSection: some View {
        Group {
            SectionHeader("This week")
            ThisWeekCard(
                sessionCount: weekSessions.count,
                volumeText: TodayStats.formatVolume(
                    weekSessions.reduce(0) { $0 + SessionMath.volume(of: $1) },
                    unit: weightUnit
                ),
                unit: weightUnit,
                setCount: weekSessions.reduce(0) { $0 + SessionMath.setCount(of: $1) },
                cells: TodayStats.weekCells(sessions: weekSessions.map { ($0.date, $0.style) })
            )
        }
    }
}

#Preview {
    TodayView(workoutVM: WorkoutViewModel(
        modelContext: previewContainer.mainContext,
        healthKitService: HealthKitWorkoutService()
    ))
    .modelContainer(previewContainer)
}
