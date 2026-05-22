import SwiftUI

struct TempleView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showingSetup = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("FORTUNE TIGER")
                            .font(.system(.title2, design: .rounded, weight: .heavy))
                            .foregroundStyle(.yellow)
                        Text("GUARDIAN")
                            .font(.system(.title, design: .serif, weight: .bold))
                            .foregroundStyle(.yellow)
                    }
                    Spacer()
                    VStack {
                        Image(systemName: "flame.fill")
                            .font(.title)
                        Text(appState.templeMood == .angry ? "!" : "1")
                            .font(.title2.bold())
                    }
                    .foregroundStyle(.yellow)
                    .frame(width: 58, height: 58)
                    .background(Circle().fill(.red).stroke(.yellow, lineWidth: 3))
                }
                .padding(.horizontal, 26)

                ZStack(alignment: .top) {
                    AssetGraphicView(
                        name: appState.templeMood.homeHeroAssetName,
                        mode: .contain,
                        fallbackSymbol: "pawprint.circle.fill"
                    )
                    .frame(height: 252)
                    .padding(.horizontal, 22)
                    .zIndex(0)

                    ParchmentCard {
                        OrnamentalTitle(text: "Wallet Overview")
                            .offset(y: -30)
                            .padding(.bottom, -26)
                        HStack {
                            walletMetric("Balance:", "\(max(0, 1200 + appState.monthlyProfit))", "metric_balance_gold", .orange)
                            Divider()
                            walletMetric("Monthly ROI", "\(appState.monthlyROI.signedCurrencyText)%", "metric_roi_trend", appState.monthlyROI >= 0 ? Color.guardianGreen : Color.red)
                            Divider()
                            walletMetric("Discipline Rate", "\(appState.disciplineRate)%", "metric_discipline_shield", .orange)
                        }
                        TigerButton(title: appState.activeSession == nil ? "Take on the challenge" : "Return to the session", systemImage: "lantern.fill") {
                            if appState.activeSession == nil {
                                showingSetup = true
                            } else {
                                appState.selectedTab = .session
                            }
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 190)
                    .zIndex(1)
                }
                .padding(.top, -8)

                ParchmentCard {
                    OrnamentalTitle(text: "Tiger Status")
                        .offset(y: -30)
                        .padding(.bottom, -28)
                    HStack(spacing: 12) {
                        AssetGraphicView(name: appState.templeMood.homeAvatarAssetName, mode: .cover, fallbackSymbol: "pawprint.circle.fill")
                            .frame(width: 64, height: 64)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(.orange, lineWidth: 2))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(appState.templeMood.title)
                                .font(.headline.weight(.heavy))
                                .foregroundStyle(appState.templeMood == .angry ? Color.red : Color.guardianGreen)
                            Text(appState.templeMood.message)
                                .font(.subheadline.weight(.semibold))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        Image(systemName: "pawprint.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.orange.opacity(0.35))
                    }
                }
                .padding(.horizontal, 22)
            }
            .padding(.top, 56)
        }
        .sheet(isPresented: $showingSetup) {
            SessionSetupView()
                .environmentObject(appState)
        }
    }

    private func walletMetric(_ title: String, _ value: String, _ assetName: String, _ tint: Color) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.caption.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(value)
                .font(.title3.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            Image(assetName)
                .resizable()
                .scaledToFit()
                .frame(width: 30, height: 30)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct SessionSetupView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var limits = SessionLimits()
    @State private var validationMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Limits") {
                    Stepper("Bankroll: \(limits.bankroll)", value: $limits.bankroll, in: 20...10_000, step: 10)
                    Stepper("Stop-Loss: \(limits.stopLoss)", value: $limits.stopLoss, in: 5...limits.bankroll, step: 5)
                    Stepper("Take-Profit: \(limits.takeProfit)", value: $limits.takeProfit, in: 5...10_000, step: 5)
                    Stepper("Timer: \(limits.durationMinutes) min", value: $limits.durationMinutes, in: 5...30, step: 5)
                }
                .listRowBackground(setupPanelBackground)

                Section("Platform") {
                    TextField("Platform", text: $limits.platform)
                        .textInputAutocapitalization(.words)
                }
                .listRowBackground(setupPanelBackground)

                if let validationMessage {
                    Section {
                        Label(validationMessage, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                    .listRowBackground(setupPanelBackground)
                }

                Section {
                    Button {
                        guard limits.stopLoss <= limits.bankroll else {
                            validationMessage = "Stop-Loss cannot be greater than the starting bankroll."
                            return
                        }
                        appState.startSession(limits: limits)
                        dismiss()
                    } label: {
                        Label("Start Session", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .foregroundStyle(.yellow)
                    .listRowBackground(
                        Image("button_primary_bg")
                            .resizable(capInsets: EdgeInsets(top: 18, leading: 28, bottom: 18, trailing: 28), resizingMode: .stretch)
                    )
                }
            }
            .foregroundStyle(Color.guardianRed)
            .scrollContentBackground(.hidden)
            .background(Color.guardianRed.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("New Challenge")
            .toolbarBackground(Color.guardianRed, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(.yellow)
                }
            }
        }
    }

    private var setupPanelBackground: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(Color(red: 0.94, green: 0.78, blue: 0.50))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color(red: 0.72, green: 0.38, blue: 0.04), lineWidth: 1)
            )
            .padding(.vertical, 2)
    }
}
