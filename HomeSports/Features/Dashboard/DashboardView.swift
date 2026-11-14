import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Query(sort: \WorkoutProgram.createdAt, order: .reverse) private var allPrograms: [WorkoutProgram]
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var allSessions: [WorkoutSession]
    @Query private var profiles: [UserProfile]
    @State private var viewModel = DashboardViewModel()
    @State private var showSettings = false
    @State private var showSafety = false
    @State private var builder: BuilderSheet?

    private var person: UserProfile? { profiles.active }
    private var program: WorkoutProgram? { allPrograms.owned(by: person).first }
    private var sessions: [WorkoutSession] { allSessions.owned(by: person) }
    private var unfinished: WorkoutSession? { sessions.first { !$0.isFinished } }
    private var finished: [WorkoutSession] { sessions.filter(\.isFinished) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    PeopleBar(
                        profiles: profiles.byCreation,
                        activeID: person?.uuid,
                        onAdd: { builder = BuilderSheet(purpose: .newPerson) },
                        onEdit: { builder = BuilderSheet(purpose: .edit($0)) }
                    )

                    if let program, program.mode == .prenatal {
                        pregnancyCard(program)
                    }

                    if let unfinished {
                        resumeCard(unfinished)
                    } else if let program, let day = viewModel.nextDay(in: program, sessions: sessions) {
                        nextWorkoutCard(day)
                    }

                    weekCard(viewModel.weeklySummary(sessions: sessions))
                    if !finished.isEmpty { recentCard }

                    if let person {
                        Button {
                            builder = BuilderSheet(purpose: .edit(person))
                        } label: {
                            Label(L("Programı değiştir", "Change program"), systemImage: "slider.horizontal.3")
                        }
                        .buttonStyle(SecondaryButtonStyle(minHeight: 50))
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle(person.map { L("Merhaba \($0.displayName)", "Hi \($0.displayName)") } ?? L("Bugün", "Today"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                    }
                    .accessibilityLabel(L("Ayarlar", "Settings"))
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environment(\.locale, L10n.locale)
            }
            .sheet(isPresented: $showSafety) {
                NavigationStack {
                    PrenatalSafetyView()
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button(L("Kapat", "Close")) { showSafety = false }
                            }
                        }
                }
                .environment(\.locale, L10n.locale)
            }
            .sheet(item: $builder) { sheet in
                NavigationStack {
                    ProgramBuilderView(purpose: sheet.purpose, existingCount: profiles.count)
                }
                .environment(\.locale, L10n.locale)
            }
        }
    }

    // MARK: Kartlar

    /// Halka şeklinde gebelik haftası. Trimester değiştiyse programı güncellemeyi önerir.
    private func pregnancyCard(_ program: WorkoutProgram) -> some View {
        let days = person?.dueDate.map { PregnancyCalendar.gestationalDays(dueDate: $0) }
        let currentTrimester = days.map { Trimester(week: $0 / 7) }

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 18) {
                if let days {
                    ZStack {
                        Circle().stroke(Theme.inset, lineWidth: 10)
                        Circle()
                            .trim(from: 0, to: min(Double(days) / Double(PregnancyCalendar.totalDays), 1))
                            .stroke(Theme.accentGradient, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 0) {
                            Text("\(days / 7)")
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            Text(L("hafta", "weeks")).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: 92, height: 92)
                }

                VStack(alignment: .leading, spacing: 6) {
                    if let days, let currentTrimester {
                        Text(currentTrimester.title).font(.title3.bold())
                        if days % 7 > 0 {
                            Text(L("+\(days % 7) gün", "+\(days % 7) days"))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Button {
                        showSafety = true
                    } label: {
                        Label(L("Güvenlik rehberi", "Safety guide"), systemImage: "heart.text.square.fill")
                            .font(.subheadline.weight(.semibold))
                    }
                    .tint(Theme.accentSecondary)
                }
                Spacer(minLength: 0)
            }

            if let currentTrimester, let programTrimester = program.trimester, programTrimester != currentTrimester,
               let person {
                Button {
                    builder = BuilderSheet(purpose: .edit(person))
                } label: {
                    Label(L("\(currentTrimester.title) için programı güncelle", "Update program for \(currentTrimester.title)"),
                          systemImage: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(SecondaryButtonStyle(tint: Theme.accentSecondary, minHeight: 46))
            }
        }
        .card()
    }

    private func nextWorkoutCard(_ day: ProgramDay) -> some View {
        let exercises = day.sortedExercises

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(day.displayTitle).font(.title.bold())
                Spacer()
                Label("\(exercises.count)", systemImage: "list.bullet")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(L("\(exercises.count) hareket", "\(exercises.count) exercises"))
            }

            VStack(spacing: 10) {
                ForEach(exercises) { planned in
                    if let exercise = planned.exercise {
                        HStack(spacing: 12) {
                            ExerciseThumbnail(exercise: exercise, width: 64)
                            Text(exercise.name)
                                .font(.subheadline.weight(.medium))
                                .lineLimit(2)
                            Spacer(minLength: 8)
                            Text("\(planned.targetSets)×\(planned.repsMin)–\(planned.repsMax)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                }
            }

            Button {
                router.start(day: day, in: context)
            } label: {
                Label(L("ANTRENMANI BAŞLAT", "START WORKOUT"), systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .heroCard()
    }

    private func resumeCard(_ session: WorkoutSession) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(session.displayTitle).font(.title.bold())

            ProgressView(value: Double(session.completedSetCount), total: Double(max(session.totalSetCount, 1)))
                .tint(Theme.accent)
            Text("\(session.completedSetCount)/\(session.totalSetCount) set")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()

            Button {
                router.resume(session)
            } label: {
                Label(L("DEVAM ET", "RESUME"), systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())

            Button(L("Bu antrenmanı sil", "Delete this workout"), role: .destructive) {
                context.delete(session)
                try? context.save()
            }
            .font(.subheadline)
            .frame(maxWidth: .infinity)
        }
        .heroCard()
    }

    private func weekCard(_ summary: WeeklySummary) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(L("Bu Hafta", "This Week")).font(.headline)
                Spacer()
                if summary.weekStreak > 1 {
                    Label("\(summary.weekStreak)", systemImage: "flame.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Theme.accentGradient, in: Capsule())
                        .accessibilityLabel(L("\(summary.weekStreak) hafta seri", "\(summary.weekStreak)-week streak"))
                }
            }

            HStack {
                ForEach(summary.days) { day in
                    VStack(spacing: 6) {
                        Text(day.label)
                            .font(.caption)
                            .foregroundStyle(day.isToday ? Theme.accent : Color.secondary)
                        Circle()
                            .fill(day.isDone ? AnyShapeStyle(Theme.successGradient) : AnyShapeStyle(Theme.inset))
                            .frame(width: 32, height: 32)
                            .overlay {
                                if day.isDone {
                                    Image(systemName: "checkmark")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                }
                            }
                            .overlay {
                                if day.isToday {
                                    Circle().stroke(Theme.accent, lineWidth: 2).padding(-3)
                                }
                            }
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            HStack {
                StatView(value: "\(summary.workoutCount)", label: L("Antrenman", "Workouts"))
                StatView(value: "\(summary.totalSets)", label: L("Set", "Sets"))
                StatView(value: summary.totalVolume.kgText, label: "kg")
            }
        }
        .card()
    }

    private var recentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("Son Antrenmanlar", "Recent Workouts")).font(.headline)
            ForEach(finished.prefix(3)) { session in
                NavigationLink {
                    SessionDetailView(session: session)
                } label: {
                    SessionRow(session: session)
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }
}

/// Program oluşturucu sayfasını `.sheet(item:)` ile açmak için.
struct BuilderSheet: Identifiable {
    let id = UUID()
    let purpose: BuilderPurpose
}

/// Ana sayfanın üstündeki kişi seçici. Uzun basınca programı değiştir / kişiyi sil.
struct PeopleBar: View {
    @Environment(\.modelContext) private var context
    let profiles: [UserProfile]
    let activeID: UUID?
    let onAdd: () -> Void
    let onEdit: (UserProfile) -> Void
    @State private var personToDelete: UserProfile?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 16) {
                ForEach(profiles) { profile in
                    let isActive = profile.uuid == activeID
                    Button {
                        withAnimation(.snappy) { PeopleStore.shared.select(profile.uuid) }
                    } label: {
                        VStack(spacing: 6) {
                            PersonAvatar(initial: profile.initial, colorIndex: profile.colorIndex, size: 52, isSelected: isActive)
                            Text(profile.displayName)
                                .font(.caption.weight(isActive ? .bold : .regular))
                                .foregroundStyle(isActive ? Color.primary : Color.secondary)
                                .lineLimit(1)
                        }
                        .frame(width: 70)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel(profile.displayName)
                    .accessibilityAddTraits(isActive ? .isSelected : [])
                    .contextMenu {
                        Button {
                            onEdit(profile)
                        } label: {
                            Label(L("Programı değiştir", "Change program"), systemImage: "slider.horizontal.3")
                        }
                        if profiles.count > 1 {
                            Button(role: .destructive) {
                                personToDelete = profile
                            } label: {
                                Label(L("Kişiyi sil", "Delete person"), systemImage: "trash")
                            }
                        }
                    }
                }

                Button(action: onAdd) {
                    VStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.title3.bold())
                            .foregroundStyle(Theme.accent)
                            .frame(width: 52, height: 52)
                            .background(Theme.accent.opacity(0.14), in: Circle())
                            .padding(5)
                        Text(L("Ekle", "Add"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(width: 70)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(L("Kişi ekle", "Add person"))
            }
            .padding(.vertical, 4)
        }
        .confirmationDialog(
            L("\(personToDelete?.displayName ?? "") silinsin mi?", "Delete \(personToDelete?.displayName ?? "")?"),
            isPresented: Binding(get: { personToDelete != nil }, set: { if !$0 { personToDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button(L("Programı ve geçmişiyle sil", "Delete with program and history"), role: .destructive) {
                if let person = personToDelete { try? ProgramRepository.delete(person, in: context) }
                personToDelete = nil
            }
        }
    }
}

/// Diğer sekmelerin araç çubuğunda seçili kişi; dokununca kişi değiştirilir.
struct PersonMenuButton: View {
    @Query private var profiles: [UserProfile]

    var body: some View {
        if let active = profiles.active, profiles.count > 1 {
            Menu {
                ForEach(profiles.byCreation) { profile in
                    Button {
                        PeopleStore.shared.select(profile.uuid)
                    } label: {
                        if profile.uuid == active.uuid {
                            Label(profile.displayName, systemImage: "checkmark")
                        } else {
                            Text(profile.displayName)
                        }
                    }
                }
            } label: {
                PersonAvatar(initial: active.initial, colorIndex: active.colorIndex, size: 30)
            }
            .accessibilityLabel(L("Kişi: \(active.displayName)", "Person: \(active.displayName)"))
        }
    }
}

struct StatView: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
