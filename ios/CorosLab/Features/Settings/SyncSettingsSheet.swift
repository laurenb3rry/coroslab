import CorosLabCore
import SwiftUI

/// Monochrome OLED hairline-divided Sync & Data Sources sheet.
public struct SyncSettingsSheet: View {
    @Bindable var store: AppStore
    @Environment(\.dismiss) private var dismiss

    public init(store: AppStore) {
        self.store = store
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack {
                Text("SYNC & SOURCES")
                    .font(CorosFonts.headerTitle)
                    .tracking(1.4)
                    .foregroundStyle(CorosColors.primaryText)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Text("DONE")
                        .font(CorosFonts.subTab)
                        .tracking(1.2)
                        .foregroundStyle(CorosColors.primaryText)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("button_dismiss_sync_settings")
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 12)

            HairlineDivider().padding(.horizontal, 20)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    // 1. COROS Cloud (MCP) OAuth 2.1
                    corosOAuthSection

                    HairlineDivider()

                    // 2. Apple Health (com.coros.coros)
                    healthKitSection

                    HairlineDivider()

                    // 3. Synchronization & Daily .FIT Quota
                    syncControlsSection

                    HairlineDivider()

                    // 4. Local Archive Summary
                    archiveSummarySection
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
            }
        }
        .background(CorosColors.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    // MARK: - COROS Cloud (MCP) OAuth Section

    private var corosOAuthSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("COROS CLOUD · MCP OAUTH 2.1")
                    .font(CorosFonts.microLabel)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.mutedLabel)
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(oauthStatusColor)
                        .frame(width: 6, height: 6)
                    Text(oauthStatusLabel)
                        .font(CorosFonts.microAxis)
                        .tracking(1.0)
                        .foregroundStyle(oauthStatusColor)
                }
            }

            // Redirect Mode Selector (HTTPS Redirect Shim vs Universal Link)
            HStack(spacing: 8) {
                redirectModeButton(
                    title: "HTTPS REDIRECT",
                    selected: store.redirectPreference == .cloudflareShim
                ) {
                    store.redirectPreference = .cloudflareShim
                }
                redirectModeButton(
                    title: "UNIVERSAL LINK",
                    selected: store.redirectPreference == .universalLink
                ) {
                    store.redirectPreference = .universalLink
                }
            }

            // Editable Endpoint / Host Field (Hairline bottom border only)
            VStack(alignment: .leading, spacing: 4) {
                Text(store.redirectPreference == .cloudflareShim ? "REDIRECT CALLBACK URL (GITHUB PAGES / HTTPS)" : "UNIVERSAL LINK HOST")
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(CorosColors.mutedLabel)

                if store.redirectPreference == .cloudflareShim {
                    TextField(
                        "https://<username>.github.io/coroslab-oauth/callback.html",
                        text: $store.cloudflareShimURLString
                    )
                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                    .foregroundStyle(CorosColors.primaryText)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .padding(.vertical, 6)
                } else {
                    TextField(
                        "coroslab.app",
                        text: $store.universalLinkHost
                    )
                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                    .foregroundStyle(CorosColors.primaryText)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .padding(.vertical, 6)
                }
                HairlineDivider(color: CorosColors.dormant)
            }

            // Connect / Disconnect Action
            HStack(spacing: 12) {
                if case .authenticated = store.oauthAuthState {
                    actionButton(title: "DISCONNECT COROS", accent: CorosColors.coral) {
                        Task { await store.signOutCoros() }
                    }
                } else {
                    actionButton(title: "CONNECT COROS", accent: CorosColors.mint) {
                        Task { await store.startCorosOAuthSignIn() }
                    }
                }
            }
        }
    }

    // MARK: - Apple Health Section

    private var healthKitSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("APPLE HEALTH · COM.COROS.COROS")
                    .font(CorosFonts.microLabel)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.mutedLabel)
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(store.healthKitAuthorized ? CorosColors.mint : CorosColors.dormant)
                        .frame(width: 6, height: 6)
                    Text(store.healthKitAuthorized ? "AUTHORIZED" : "NOT AUTHORIZED")
                        .font(CorosFonts.microAxis)
                        .tracking(1.0)
                        .foregroundStyle(store.healthKitAuthorized ? CorosColors.mint : CorosColors.mutedLabel)
                }
            }

            Text("Reads COROS sleep stages, overnight heart rate, and workouts. Background observers stay registered automatically across launches and wake sync on new sleep or workouts.")
                .font(CorosFonts.bodySecondary)
                .foregroundStyle(CorosColors.secondaryText)

            actionButton(
                title: store.healthKitAuthorized ? "RE-REGISTER OBSERVERS" : "AUTHORIZE HEALTHKIT",
                accent: CorosColors.primaryText
            ) {
                Task { await store.requestHealthKitAuthorization() }
            }
        }
    }

    // MARK: - Sync Controls & Daily .FIT Quota

    private var syncControlsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("SYNCHRONIZATION")
                .font(CorosFonts.microLabel)
                .tracking(1.2)
                .foregroundStyle(CorosColors.mutedLabel)

            HStack {
                Text("LAST SYNC")
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(CorosColors.mutedLabel)
                Spacer()
                Text(store.lastSyncDateText)
                    .font(CorosFonts.microLabel)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.primaryText)
            }

            HStack {
                Text("AUTO SYNC")
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(CorosColors.mutedLabel)
                Spacer()
                Text(store.healthKitAuthorized ? "ON WAKE & WORKOUT" : "ENABLE APPLE HEALTH")
                    .font(CorosFonts.microLabel)
                    .foregroundStyle(store.healthKitAuthorized ? CorosColors.mint : CorosColors.mutedLabel)
            }

            HStack {
                Text("DAILY .FIT QUOTA")
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(CorosColors.mutedLabel)
                Spacer()
                Text("\(store.remainingFitQuota) / \(CorosRepository.fitQuotaDailyLimit) REMAINING")
                    .font(CorosFonts.microLabel)
                    .monospacedDigit()
                    .foregroundStyle(store.remainingFitQuota > 5 ? CorosColors.primaryText : CorosColors.amber)
            }

            if let summary = store.syncStatusSummary, !summary.isEmpty {
                Text(summary)
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(CorosColors.mint)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let err = store.syncBannerError, !err.isEmpty {
                Text(err)
                    .font(CorosFonts.microAxis)
                    .foregroundStyle(CorosColors.amber)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                Task { await store.triggerManualSync() }
            } label: {
                HStack(spacing: 8) {
                    if store.isSyncing {
                        ProgressView()
                            .controlSize(.small)
                            .tint(CorosColors.primaryText)
                    }
                    Text(store.isSyncing ? "SYNCING..." : "SYNC NOW")
                        .font(CorosFonts.subTab)
                        .tracking(1.2)
                        .foregroundStyle(CorosColors.primaryText)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .overlay(
                    RoundedRectangle(cornerRadius: 2)
                        .stroke(CorosColors.primaryText.opacity(0.65), lineWidth: 0.75)
                )
            }
            .buttonStyle(.plain)
            .disabled(store.isSyncing)
            .accessibilityIdentifier("button_sync_now")
        }
    }

    // MARK: - Local Archive Seed Status

    private var archiveSummarySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("LOCAL ARCHIVE")
                .font(CorosFonts.microLabel)
                .tracking(1.2)
                .foregroundStyle(CorosColors.mutedLabel)

            HStack {
                Text("RECORDS LOADED")
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(CorosColors.mutedLabel)
                Spacer()
                Text("\(store.allNightRows.count) DAYS · \(store.workouts.count) WORKOUTS")
                    .font(CorosFonts.microLabel)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.primaryText)
            }

            HStack {
                Text("SELECTED DATE")
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(CorosColors.mutedLabel)
                Spacer()
                Text(store.selectedBioDate.isEmpty ? "--" : store.selectedBioDate)
                    .font(CorosFonts.microLabel)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.secondaryText)
            }
        }
    }

    // MARK: - Helpers

    private var oauthStatusColor: Color {
        switch store.oauthAuthState {
        case .authenticated: return CorosColors.mint
        case .reauthRequired: return CorosColors.coral
        case .signedOut: return CorosColors.mutedLabel
        }
    }

    private var oauthStatusLabel: String {
        switch store.oauthAuthState {
        case .authenticated: return "CONNECTED"
        case .reauthRequired: return "REAUTH REQUIRED"
        case .signedOut: return "SIGNED OUT"
        }
    }

    private func redirectModeButton(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(selected ? CorosColors.primaryText : CorosColors.mutedLabel)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .overlay(
                    RoundedRectangle(cornerRadius: 2)
                        .stroke(selected ? CorosColors.primaryText.opacity(0.8) : CorosColors.hairline, lineWidth: 0.75)
                )
        }
        .buttonStyle(.plain)
    }

    private func actionButton(title: String, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(CorosFonts.microLabel)
                .tracking(1.2)
                .foregroundStyle(accent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .overlay(
                    RoundedRectangle(cornerRadius: 2)
                        .stroke(accent.opacity(0.55), lineWidth: 0.75)
                )
        }
        .buttonStyle(.plain)
    }
}
