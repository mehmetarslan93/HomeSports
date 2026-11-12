import SwiftUI
import SwiftData
import UIKit

struct ActiveWorkoutView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: ActiveWorkoutViewModel
    @State private var showFinishDialog = false
    @State private var detailExercise: Exercise?

    init(session: WorkoutSession, context: ModelContext) {
        _viewModel = State(initialValue: ActiveWorkoutViewModel(session: session, context: context))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ProgressView(value: viewModel.progress)
                        .tint(Theme.success)
                    exerciseHeader
                    setList
                }
                .padding()
            }
            .background(Theme.background)
            .safeAreaInset(edge: .bottom) { controlPanel }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        router.activeSession = nil   // küçült: oturum açık kalır, ana sayfadan devam edilir
                    } label: {
                        Image(systemName: "chevron.down")
                    }
                    .accessibilityLabel("Küçült")
                }
                ToolbarItem(placement: .principal) {
                    Text(viewModel.session.startedAt, style: .timer)
                        .font(.headline)
                        .monospacedDigit()
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Bitir") { showFinishDialog = true }
                        .fontWeight(.bold)
                }
            }
            .confirmationDialog("Antrenmanı bitir?", isPresented: $showFinishDialog, titleVisibility: .visible) {
                Button("Kaydet ve Bitir") { finish() }
                Button("Kaydetmeden Sil", role: .destructive) { router.discard(viewModel.session) }
                Button("Devam Et", role: .cancel) {}
            } message: {
                Text("\(viewModel.session.completedSetCount)/\(viewModel.session.totalSetCount) set tamamlandı.")
            }
            .sheet(item: $detailExercise) { exercise in
                NavigationStack {
                    ExerciseDetailView(exercise: exercise)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Kapat") { detailExercise = nil }
                            }
                        }
                }
            }
        }
        .sensoryFeedback(.success, trigger: viewModel.completedTick)
        .sensoryFeedback(.warning, trigger: viewModel.restFinishedTick)
        .task(id: viewModel.restEndDate) {
            // Dinlenme bitişini bekle; süre uzatılırsa/iptal edilirse task yeniden başlar.
            guard let end = viewModel.restEndDate else { return }
            let remaining = end.timeIntervalSinceNow
            if remaining > 0 {
                try? await Task.sleep(for: .seconds(remaining))
            }
            guard !Task.isCancelled, viewModel.restEndDate == end else { return }
            viewModel.restDidFinish()
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }   // antrenmanda ekran kapanmasın
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func finish() {
        if viewModel.finish() {
            router.activeSession = nil
        } else {
            router.discard(viewModel.session)
        }
    }

    // MARK: Hareket başlığı

    @ViewBuilder
    private var exerciseHeader: some View {
        if let exercise = viewModel.currentExercise {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    navButton("chevron.left", enabled: viewModel.canGoPrevious) {
                        viewModel.goToExercise(viewModel.exerciseIndex - 1)
                    }
                    VStack(spacing: 4) {
                        Text("HAREKET \(viewModel.exerciseIndex + 1)/\(viewModel.exercises.count)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.accent)
                        Text(exercise.exerciseName)
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.7)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity)
                    navButton("chevron.right", enabled: viewModel.canGoNext) {
                        viewModel.goToExercise(viewModel.exerciseIndex + 1)
                    }
                }

                HStack {
                    Label("\(exercise.repsMin)–\(exercise.repsMax) tekrar", systemImage: "target")
                    Spacer()
                    Label("\(exercise.restSeconds) sn dinlenme", systemImage: "timer")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                if let previous = exercise.previousSummary {
                    Label("Geçen sefer: \(previous)", systemImage: "clock.arrow.circlepath")
                        .font(.subheadline)
                }
                if exercise.suggestIncrease {
                    Label("Tüm setlerde üst sınıra ulaştın: ağırlığı artır ya da hareketi zorlaştır.",
                          systemImage: "arrow.up.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.success)
                }

                if let catalogExercise = exercise.exercise {
                    Button {
                        detailExercise = catalogExercise
                    } label: {
                        Label("Nasıl yapılır?", systemImage: "info.circle")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .card()
        }
    }

    private func navButton(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title3.bold())
                .frame(width: 48, height: 48)
                .background(Color(.tertiarySystemFill), in: Circle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
    }

    // MARK: Set listesi

    private var setList: some View {
        VStack(spacing: 8) {
            ForEach(Array(viewModel.currentSets.enumerated()), id: \.element.persistentModelID) { index, set in
                Button {
                    viewModel.selectSet(index)
                } label: {
                    SetRow(index: index, set: set, isSelected: index == viewModel.selectedSetIndex)
                }
                .buttonStyle(.plain)
            }

            Button {
                viewModel.addSet()
            } label: {
                Label("Set ekle", systemImage: "plus")
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.bordered)
        }
    }

    // MARK: Alt kontrol paneli

    private var controlPanel: some View {
        VStack(spacing: 10) {
            if let start = viewModel.restStartDate, let end = viewModel.restEndDate, start <= end {
                RestTimerBar(
                    range: start...end,
                    onExtend: { viewModel.extendRest(by: 15) },
                    onSkip: { viewModel.skipRest() }
                )
            }

            if let set = viewModel.selectedSet {
                BigStepper(
                    title: "KG",
                    value: set.weight.kgText,
                    onMinus: { viewModel.adjustWeight(by: -viewModel.weightStep) },
                    onPlus: { viewModel.adjustWeight(by: viewModel.weightStep) }
                )
                BigStepper(
                    title: "TEKRAR",
                    value: "\(set.reps)",
                    onMinus: { viewModel.adjustReps(by: -1) },
                    onPlus: { viewModel.adjustReps(by: 1) }
                )

                if viewModel.isEverythingDone && set.isCompleted {
                    Button("ANTRENMANI BİTİR") { finish() }
                        .buttonStyle(PrimaryButtonStyle(color: Theme.success))
                } else {
                    Button(set.isCompleted ? "SETİ GERİ AL" : "SET \(viewModel.selectedSetIndex + 1) TAMAM") {
                        viewModel.toggleSelectedSet()
                    }
                    .buttonStyle(PrimaryButtonStyle(color: set.isCompleted ? .gray : Theme.accent))
                }
            }
        }
        .padding(.horizontal)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Bileşenler

private struct SetRow: View {
    let index: Int
    let set: LoggedSet
    let isSelected: Bool

    var body: some View {
        HStack {
            Text("Set \(index + 1)")
                .font(.headline)
            Spacer()
            Text(set.weight > 0 ? "\(set.weight.kgText) kg × \(set.reps)" : "\(set.reps) tekrar")
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(set.isCompleted ? .primary : .secondary)
            Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(set.isCompleted ? Theme.success : .secondary)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isSelected ? Theme.accent : .clear, lineWidth: 2)
        }
        .contentShape(Rectangle())
    }
}

/// Basılı tutunca tekrar eden, 64pt'lik dev +/- butonlu giriş satırı.
private struct BigStepper: View {
    let title: String
    let value: String
    let onMinus: () -> Void
    let onPlus: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            stepButton("minus", action: onMinus)
            VStack(spacing: 0) {
                Text(value)
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            stepButton("plus", action: onPlus)
        }
        .accessibilityElement(children: .contain)
    }

    private func stepButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title.bold())
                .frame(width: 84, height: 64)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(icon == "plus" ? "\(title) artır" : "\(title) azalt")
    }
}

private struct RestTimerBar: View {
    let range: ClosedRange<Date>
    let onExtend: () -> Void
    let onSkip: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Label("Dinlenme", systemImage: "timer")
                    .font(.subheadline.weight(.semibold))
                Text(timerInterval: range, countsDown: true)
                    .font(.title2.weight(.heavy))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button("+15 sn", action: onExtend)
                    .buttonStyle(.bordered)
                Button("Geç", action: onSkip)
                    .buttonStyle(.borderedProminent)
            }
            ProgressView(timerInterval: range, countsDown: true) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
