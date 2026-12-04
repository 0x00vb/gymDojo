//
//  BackupService.swift
//  strength-training
//
//  Created by Daniel Kuhlwein on 2026-02-21.
//

import SwiftData
import Foundation

enum BackupError: LocalizedError {
    case unsupportedVersion(Int)

    var errorDescription: String? {
        switch self {
        case .unsupportedVersion(let v):
            return "Backup version \(v) is not supported by this version of the app."
        }
    }
}

struct BackupService {
    static let currentVersion = 2

    // MARK: - Export

    static func export(context: ModelContext) throws -> Data {
        let exercises = (try? context.fetch(FetchDescriptor<Exercise>(sortBy: [SortDescriptor(\Exercise.sortOrder)]))) ?? []
        let sessions = (try? context.fetch(FetchDescriptor<WorkoutSession>(sortBy: [SortDescriptor(\WorkoutSession.date)]))) ?? []
        let days = (try? context.fetch(FetchDescriptor<WorkoutDay>(sortBy: [SortDescriptor(\WorkoutDay.sortOrder)]))) ?? []

        let exerciseBackups = exercises.map { e in
            ExerciseBackup(
                id: e.id,
                name: e.name,
                dayType: e.days.first?.name ?? "",
                muscleGroup: e.muscleGroup,
                sortOrder: e.sortOrder,
                isCustom: e.isCustom,
                notes: e.notes
            )
        }

        let sessionBackups = sessions.map { s in
            WorkoutSessionBackup(
                id: s.id,
                date: s.date,
                dayType: s.style.name,
                notes: s.notes,
                isCompleted: s.isCompleted,
                exerciseRecords: s.exerciseRecordsArray
                    .sorted { $0.sortOrder < $1.sortOrder }
                    .map { r in
                        ExerciseRecordBackup(
                            id: r.id,
                            exerciseID: r.exercise?.id,
                            trainingMode: r.trainingMode.rawValue,
                            sortOrder: r.sortOrder,
                            isCompleted: r.isCompleted,
                            notes: r.notes,
                            sets: r.setsArray
                                .sorted { $0.setNumber < $1.setNumber }
                                .map { s in
                                    SetRecordBackup(
                                        id: s.id,
                                        setNumber: s.setNumber,
                                        weightLbs: s.weightLbs,
                                        reps: s.reps,
                                        isWarmup: s.isWarmup,
                                        completedAt: s.completedAt
                                    )
                                }
                        )
                    },
                dayID: s.day?.id,
                dayPalette: s.style.palette.rawValue
            )
        }

        let backup = AppBackup(
            version: currentVersion,
            exportedAt: .now,
            exercises: exerciseBackups,
            sessions: sessionBackups,
            workoutDays: days.map { d in
                WorkoutDayBackup(
                    id: d.id,
                    name: d.name,
                    palette: d.paletteRaw,
                    sortOrder: d.sortOrder,
                    exerciseIDs: d.orderedExercises.map(\.id)
                )
            }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(backup)
    }

    // MARK: - Restore

    static func restore(from data: Data, context: ModelContext) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backup = try decoder.decode(AppBackup.self, from: data)

        guard backup.version <= currentVersion else {
            throw BackupError.unsupportedVersion(backup.version)
        }

        // context.delete(model:) is a SQL-level batch delete that bypasses the
        // object graph — cascade rules and inverse nullification never fire.
        // Fetching and deleting each instance individually lets SwiftData
        // process relationships correctly before saving.
        let sets = (try? context.fetch(FetchDescriptor<SetRecord>())) ?? []
        sets.forEach { context.delete($0) }
        let records = (try? context.fetch(FetchDescriptor<ExerciseRecord>())) ?? []
        records.forEach { context.delete($0) }
        let sessions = (try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []
        sessions.forEach { context.delete($0) }
        let exercises = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        exercises.forEach { context.delete($0) }
        let entries = (try? context.fetch(FetchDescriptor<DayExercise>())) ?? []
        entries.forEach { context.delete($0) }
        let oldDays = (try? context.fetch(FetchDescriptor<WorkoutDay>())) ?? []
        oldDays.forEach { context.delete($0) }

        // Re-insert exercises, building an ID → Exercise map for linking records
        var exerciseMap: [UUID: Exercise] = [:]
        for eb in backup.exercises {
            let exercise = Exercise(
                name: eb.name,
                muscleGroup: eb.muscleGroup,
                sortOrder: eb.sortOrder,
                isCustom: eb.isCustom
            )
            exercise.id = eb.id
            exercise.notes = eb.notes
            context.insert(exercise)
            exerciseMap[eb.id] = exercise
        }

        let dayPlans = backup.workoutDays ?? legacyDays(from: backup)
        var dayByID: [UUID: WorkoutDay] = [:]
        var dayByName: [String: WorkoutDay] = [:]
        for plan in dayPlans {
            let day = WorkoutDay(name: plan.name, palette: DayPalette(rawValue: plan.palette) ?? .blue, sortOrder: plan.sortOrder)
            day.id = plan.id
            context.insert(day)
            day.setExercises(plan.exerciseIDs.compactMap { exerciseMap[$0] }, in: context)
            dayByID[plan.id] = day
            dayByName[plan.name] = day
        }

        // Re-insert sessions → exercise records → sets
        for sb in backup.sessions {
            // v1 rows only know a name; v2 rows without an ID belonged to a since-deleted day.
            let day = backup.workoutDays == nil ? dayByName[sb.dayType] : sb.dayID.flatMap { dayByID[$0] }
            let session = WorkoutSession(day: day, date: sb.date)
            session.dayName = sb.dayType
            if let palette = sb.dayPalette { session.dayPaletteRaw = palette }
            session.id = sb.id
            session.notes = sb.notes
            session.isCompleted = sb.isCompleted
            context.insert(session)

            for rb in sb.exerciseRecords {
                guard let trainingMode = TrainingMode(rawValue: rb.trainingMode) else { continue }
                let record = ExerciseRecord(trainingMode: trainingMode, sortOrder: rb.sortOrder)
                record.id = rb.id
                record.isCompleted = rb.isCompleted
                record.notes = rb.notes
                record.session = session
                if let exerciseID = rb.exerciseID {
                    record.exercise = exerciseMap[exerciseID]
                }
                if session.exerciseRecords == nil { session.exerciseRecords = [] }
                session.exerciseRecords?.append(record)
                context.insert(record)

                for setb in rb.sets {
                    let set = SetRecord(
                        setNumber: setb.setNumber,
                        weightLbs: setb.weightLbs,
                        reps: setb.reps,
                        isWarmup: setb.isWarmup
                    )
                    set.id = setb.id
                    set.completedAt = setb.completedAt
                    set.exerciseRecord = record
                    if record.sets == nil { record.sets = [] }
                    record.sets?.append(set)
                    context.insert(set)
                }
            }
        }

        try context.save()

        // Old backups may still contain pre-rename exercise names —
        // re-apply the idempotent migration so restored data is corrected immediately.
        SeedData.migrateExerciseNames(context: context)
    }

    /// v1 backups tagged rows Arms / Legs / Full Body. Rebuild those as days:
    /// Arms and Legs hold their tagged exercises, Full Body holds all of them.
    static func legacyDays(from backup: AppBackup) -> [WorkoutDayBackup] {
        // v1 numbered Arms and Legs separately, so order by day first, then position.
        let rank = ["Arms": 0, "Legs": 1]
        let ordered = backup.exercises.sorted {
            (rank[$0.dayType] ?? 2, $0.sortOrder) < (rank[$1.dayType] ?? 2, $1.sortOrder)
        }
        let legacy: [(name: String, palette: DayPalette)] = [("Arms", .rose), ("Legs", .blue), ("Full Body", .violet)]
        let used = Set(backup.exercises.map(\.dayType) + backup.sessions.map(\.dayType))
        return legacy.enumerated().compactMap { index, entry in
            guard used.contains(entry.name) else { return nil }
            let members = entry.name == "Full Body" ? ordered : ordered.filter { $0.dayType == entry.name }
            return WorkoutDayBackup(
                id: UUID(), name: entry.name, palette: entry.palette.rawValue,
                sortOrder: index, exerciseIDs: members.map(\.id)
            )
        }
    }
}
