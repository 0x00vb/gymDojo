//
//  WorkoutDayTests.swift
//  strength-training-tests
//

import XCTest
import SwiftData
@testable import strength_training

@MainActor
final class WorkoutDayTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }

    override func setUp() async throws {
        container = try ModelContainer(
            for: Exercise.self, WorkoutSession.self, ExerciseRecord.self, SetRecord.self,
            WorkoutDay.self, DayExercise.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func exercise(_ name: String, muscle: String = "Chest") -> Exercise {
        let e = Exercise(name: name, muscleGroup: muscle)
        context.insert(e)
        return e
    }

    private func day(_ name: String, _ exercises: [Exercise]) -> WorkoutDay {
        let d = WorkoutDay(name: name, palette: .rose, sortOrder: 0)
        context.insert(d)
        d.setExercises(exercises, in: context)
        return d
    }

    func test_dayKeepsTheOrderItWasGiven_andReordersInPlace() throws {
        let bench = exercise("Bench"), fly = exercise("Fly"), dip = exercise("Dip")
        let push = day("Push", [fly, bench, dip])
        try context.save()
        XCTAssertEqual(push.orderedExercises.map(\.name), ["Fly", "Bench", "Dip"])

        push.setExercises([dip, fly, bench], in: context)
        try context.save()
        XCTAssertEqual(push.orderedExercises.map(\.name), ["Dip", "Fly", "Bench"])
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<DayExercise>()), 3)
    }

    func test_setExercises_isIdempotent_andRemovesDropped() throws {
        let bench = exercise("Bench"), fly = exercise("Fly")
        let push = day("Push", [bench, fly])
        push.setExercises([bench], in: context)
        push.setExercises([bench], in: context)
        try context.save()
        XCTAssertEqual(push.orderedExercises.map(\.name), ["Bench"])
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<DayExercise>()), 1)
    }

    func test_oneExerciseInTwoDays_isOneObjectWithOneHistory() throws {
        let squat = exercise("Squat", muscle: "Quads")
        let legs = day("Legs", [squat])
        let full = day("Full Body", [squat])
        try context.save()

        XCTAssertTrue(legs.orderedExercises.first === full.orderedExercises.first)
        XCTAssertEqual(Set(squat.days.map(\.name)), ["Legs", "Full Body"])
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Exercise>()), 1)
    }

    func test_deletingADay_keepsExercisesAndSessionNames() throws {
        let bench = exercise("Bench")
        let push = day("Push", [bench])
        let session = WorkoutSession(day: push)
        context.insert(session)
        try context.save()

        push.name = "Chest"   // rename after the session was logged
        session.dayName = push.name
        context.delete(push)
        try context.save()

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Exercise>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<DayExercise>()), 0)
        XCTAssertNil(session.day)
        XCTAssertEqual(session.style, DayStyle(name: "Chest", palette: .rose))
    }

    func test_deletingAnExercise_removesItFromItsDays() throws {
        let bench = exercise("Bench"), fly = exercise("Fly")
        let push = day("Push", [bench, fly])
        try context.save()
        context.delete(bench)
        try context.save()
        XCTAssertEqual(push.orderedExercises.map(\.name), ["Fly"])
    }

    func test_monogram() {
        XCTAssertEqual(DayStyle(name: "Push", palette: .rose).monogram, "P")
        XCTAssertEqual(DayStyle(name: "upper body day", palette: .rose).monogram, "UB")
        XCTAssertEqual(DayStyle(name: "  ", palette: .rose).monogram, "·")
    }

    func test_nextPalette_prefersUnusedColors() {
        XCTAssertEqual(DayPalette.next(after: [.rose, .blue]), .violet)
        XCTAssertEqual(DayPalette.next(after: DayPalette.allCases), .rose)
    }

    func test_seed_buildsPushPullLegsFromTheLibrary() throws {
        UserDefaults.standard.removeObject(forKey: "hasSeededExercises")
        UserDefaults.standard.removeObject(forKey: "hasSeededDays")
        SeedData.seedIfNeeded(context: context)
        SeedData.seedDaysIfNeeded(context: context)

        let days = try context.fetch(FetchDescriptor<WorkoutDay>(sortBy: [SortDescriptor(\.sortOrder)]))
        XCTAssertEqual(days.map(\.name), ["Push", "Pull", "Legs"])
        XCTAssertEqual(days[0].orderedExercises.first?.name, "Chest Press")
        XCTAssertEqual(days.map { $0.orderedExercises.count }.reduce(0, +), 19)

        SeedData.seedDaysIfNeeded(context: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<WorkoutDay>()), 3)
    }

    func test_backupRoundTrip_keepsDaysOrderAndSessionLinks() throws {
        let bench = exercise("Bench"), fly = exercise("Fly")
        let push = day("Push", [fly, bench])
        let session = WorkoutSession(day: push)
        session.isCompleted = true
        context.insert(session)
        try context.save()

        let data = try BackupService.export(context: context)
        try BackupService.restore(from: data, context: context)

        let days = try context.fetch(FetchDescriptor<WorkoutDay>())
        XCTAssertEqual(days.map(\.name), ["Push"])
        XCTAssertEqual(days[0].orderedExercises.map(\.name), ["Fly", "Bench"])
        let sessions = try context.fetch(FetchDescriptor<WorkoutSession>())
        XCTAssertEqual(sessions.first?.day?.id, days[0].id)
    }

    func test_restoringAVersion1Backup_turnsDayTypesIntoDays() throws {
        let armsID = UUID(), legsID = UUID()
        let v1 = AppBackup(
            version: 1, exportedAt: .now,
            exercises: [
                ExerciseBackup(id: armsID, name: "Curl", dayType: "Arms", muscleGroup: "Biceps", sortOrder: 0, isCustom: false, notes: ""),
                ExerciseBackup(id: legsID, name: "Squat", dayType: "Legs", muscleGroup: "Quads", sortOrder: 1, isCustom: false, notes: ""),
            ],
            sessions: [
                WorkoutSessionBackup(id: UUID(), date: .now, dayType: "Legs", notes: "", isCompleted: true, exerciseRecords: []),
            ]
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try BackupService.restore(from: encoder.encode(v1), context: context)

        let days = try context.fetch(FetchDescriptor<WorkoutDay>(sortBy: [SortDescriptor(\.sortOrder)]))
        XCTAssertEqual(days.map(\.name), ["Arms", "Legs"])
        XCTAssertEqual(days[1].orderedExercises.map(\.name), ["Squat"])
        let session = try XCTUnwrap(context.fetch(FetchDescriptor<WorkoutSession>()).first)
        XCTAssertEqual(session.day?.name, "Legs")
    }

    func test_dedupingExercises_movesDayMembershipToTheKeeper() throws {
        let rowA = exercise("Row", muscle: "Back")
        let rowB = exercise("row", muscle: "Back")
        let curl = exercise("Curl", muscle: "Biceps")
        let pull = day("Pull", [rowB, curl])
        let session = WorkoutSession(day: pull)
        context.insert(session)
        let record = ExerciseRecord(trainingMode: .highWeightLowReps)
        context.insert(record)
        record.exercise = rowA
        record.session = session
        try context.save()

        SeedData.deduplicateExercises(context: context)

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Exercise>()), 2)
        XCTAssertEqual(pull.orderedExercises.map(\.name), ["Row", "Curl"])
        XCTAssertTrue(pull.orderedExercises.first === rowA)
    }

    func test_dedupingDays_mergesExercisesAndSessions() throws {
        let bench = exercise("Bench"), fly = exercise("Fly")
        let pushA = day("Push", [bench])
        let pushB = day("push", [fly, bench])
        let session = WorkoutSession(day: pushB)
        context.insert(session)
        try context.save()

        SeedData.deduplicateDays(context: context)

        let days = try context.fetch(FetchDescriptor<WorkoutDay>())
        XCTAssertEqual(days.count, 1)
        XCTAssertTrue(days[0] === pushB)
        XCTAssertEqual(Set(days[0].orderedExercises.map(\.name)), ["Bench", "Fly"])
        XCTAssertEqual(session.day?.id, pushB.id)
        _ = pushA
    }

    func test_seedDays_skipsAStoreThatAlreadyHasHistory() throws {
        UserDefaults.standard.removeObject(forKey: "hasSeededDays")
        context.insert(WorkoutSession(day: nil))
        try context.save()
        SeedData.seedDaysIfNeeded(context: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<WorkoutDay>()), 0)
    }
}
