import Foundation
import Observation

struct WeekDay: Identifiable {
    let id: Int
    let label: String
    let isDone: Bool
    let isToday: Bool
}

struct WeeklySummary {
    let workoutCount: Int
    let totalVolume: Double
    let totalSets: Int
    let days: [WeekDay]
    /// En az bir antrenman yapılan kesintisiz hafta sayısı.
    let weekStreak: Int
}

@MainActor
@Observable
final class DashboardViewModel {
    private let calendar = Calendar.current

    /// Son bitirilen antrenmanın program içindeki sırasından bir sonraki gün.
    func nextDay(in program: WorkoutProgram, sessions: [WorkoutSession]) -> ProgramDay? {
        let days = program.sortedDays
        guard !days.isEmpty else { return nil }

        let last = sessions
            .filter { $0.isFinished && $0.programUUID == program.uuid }
            .max { $0.startedAt < $1.startedAt }

        guard let lastOrder = last?.programDayOrder,
              let lastIndex = days.firstIndex(where: { $0.order == lastOrder }) else {
            return days.first
        }
        return days[(lastIndex + 1) % days.count]
    }

    func weeklySummary(sessions: [WorkoutSession], now: Date = .now) -> WeeklySummary {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else {
            return WeeklySummary(workoutCount: 0, totalVolume: 0, totalSets: 0, days: [], weekStreak: 0)
        }
        let thisWeek = sessions.filter { $0.isFinished && week.contains($0.startedAt) }

        let days: [WeekDay] = (0..<7).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: week.start) else { return nil }
            return WeekDay(
                id: offset,
                label: date.formatted(.dateTime.weekday(.narrow).locale(L10n.locale)),
                isDone: thisWeek.contains { calendar.isDate($0.startedAt, inSameDayAs: date) },
                isToday: calendar.isDate(date, inSameDayAs: now)
            )
        }

        return WeeklySummary(
            workoutCount: thisWeek.count,
            totalVolume: thisWeek.reduce(0) { $0 + $1.totalVolume },
            totalSets: thisWeek.reduce(0) { $0 + $1.completedSetCount },
            days: days,
            weekStreak: ProgressAnalytics.weekStreak(
                dates: sessions.filter(\.isFinished).map(\.startedAt), now: now, calendar: calendar
            )
        )
    }
}
