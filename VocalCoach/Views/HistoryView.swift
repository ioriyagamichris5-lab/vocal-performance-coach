import SwiftUI

@MainActor
struct HistoryView: View {
    @Environment(LocalizationManager.self) private var localization
    @Environment(CoachController.self) private var controller
    @State private var renameTarget: VocalSession?
    @State private var renameText = ""
    @State private var deleteTarget: VocalSession?
    @State private var selectedSession: VocalSession?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                if controller.sessionStore.sessions.isEmpty {
                    emptyState
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(controller.sessionStore.sessions) { session in
                            sessionCard(session)
                        }
                    }
                }
            }
            .padding(.horizontal, 4)
            .padding(.top, 4)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
        .alert(
            localization.text(.renameTake),
            isPresented: renameBinding,
            presenting: renameTarget
        ) { _ in
            TextField(localization.text(.takeName), text: $renameText)
            Button(localization.text(.save)) {
                guard let target = renameTarget else { return }
                do {
                    try controller.sessionStore.rename(sessionID: target.id, to: renameText)
                } catch {
                    controller.errorMessageKey = .renameError
                }
                renameTarget = nil
            }
            Button(localization.text(.cancel), role: .cancel) {
                renameTarget = nil
            }
        }
        .confirmationDialog(
            localization.text(.deleteTake),
            isPresented: deleteBinding,
            titleVisibility: .visible
        ) {
            Button(localization.text(.delete), role: .destructive) {
                guard let target = deleteTarget else { return }
                do {
                    try controller.sessionStore.delete(sessionID: target.id)
                } catch {
                    controller.errorMessageKey = .deleteError
                }
                deleteTarget = nil
            }
            Button(localization.text(.cancel), role: .cancel) {
                deleteTarget = nil
            }
        } message: {
            Text(localization.text(.deleteConfirmation))
        }
        .sheet(item: $selectedSession) { session in
            SessionReviewView(session: session)
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
                .presentationBackground(.ultraThinMaterial)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(localization.text(.historyTitle))
                .font(.system(size: 25, weight: .semibold, design: .rounded))
                .foregroundStyle(LiquidGlassTheme.textPrimary)

            Text(localization.text(.historySubtitle))
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(LiquidGlassTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }

    private var emptyState: some View {
        GlassCard {
            VStack(spacing: 12) {
                Image(systemName: "waveform.badge.magnifyingglass")
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(LiquidGlassTheme.cyan.opacity(0.82))

                Text(localization.text(.emptyHistoryTitle))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(LiquidGlassTheme.textPrimary)

                Text(localization.text(.emptyHistoryMessage))
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(LiquidGlassTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
        }
    }

    private func sessionCard(_ session: VocalSession) -> some View {
        GlassCard(padding: 17) {
            VStack(alignment: .leading, spacing: 13) {
                Button {
                    selectedSession = session
                } label: {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(session.name)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(LiquidGlassTheme.textPrimary)
                                .lineLimit(1)

                            Spacer(minLength: 10)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(LiquidGlassTheme.textTertiary)
                        }

                        Text(
                            localization.format(
                                .recordedAt,
                                AppFormatting.date(session.createdAt, locale: localization.language.locale)
                            )
                        )
                        .font(.system(size: 10, weight: .regular))
                        .foregroundStyle(LiquidGlassTheme.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                HStack(spacing: 14) {
                    metadataItem(
                        icon: "timer",
                        text: AppFormatting.duration(session.duration, locale: localization.language.locale)
                    )

                    metadataItem(
                        icon: "exclamationmark.triangle",
                        text: "\(session.events.count) \(localization.text(.issues))"
                    )

                    Spacer()

                    if let url = try? controller.sessionStore.audioURL(for: session) {
                        ShareLink(item: url) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(LiquidGlassTheme.textSecondary)
                                .frame(width: 34, height: 34)
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(localization.text(.exportAudio))
                    }

                    Menu {
                        Button {
                            renameText = session.name
                            renameTarget = session
                        } label: {
                            Label(localization.text(.rename), systemImage: "pencil")
                        }

                        Button(role: .destructive) {
                            deleteTarget = session
                        } label: {
                            Label(localization.text(.delete), systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(LiquidGlassTheme.textSecondary)
                            .frame(width: 34, height: 34)
                            .contentShape(Circle())
                    }
                    .accessibilityLabel(localization.text(.openTake))
                }
            }
        }
    }

    private func metadataItem(icon: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(LiquidGlassTheme.textTertiary)

            Text(text)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(LiquidGlassTheme.textSecondary)
                .environment(\.layoutDirection, .leftToRight)
        }
    }

    private var renameBinding: Binding<Bool> {
        Binding(
            get: { renameTarget != nil },
            set: { isPresented in
                if !isPresented {
                    renameTarget = nil
                }
            }
        )
    }

    private var deleteBinding: Binding<Bool> {
        Binding(
            get: { deleteTarget != nil },
            set: { isPresented in
                if !isPresented {
                    deleteTarget = nil
                }
            }
        )
    }
}
