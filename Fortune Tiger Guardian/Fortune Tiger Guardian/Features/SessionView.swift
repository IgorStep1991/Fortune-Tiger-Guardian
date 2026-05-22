import SwiftUI
import Combine

struct SessionView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showingSetup = false
    @State private var showingFinishConfirmation = false
    @State private var now = Date()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    OrnamentalTitle(text: "Lines Of Fate")
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 58)

                if let session = appState.activeSession {
                    activeSessionContent(session)
                } else {
                    emptySessionContent
                }
            }
        }
        .onReceive(ticker) { date in
            now = date
            appState.finalizeIfRequired()
        }
        .sheet(isPresented: $showingSetup) {
            SessionSetupView().environmentObject(appState)
        }
        .confirmationDialog("Leave the temple and save this session?", isPresented: $showingFinishConfirmation, titleVisibility: .visible) {
            Button("Save Session") { appState.finishSession() }
            Button("Keep Tracking", role: .cancel) {}
        }
    }

    private func activeSessionContent(_ session: ActiveTigerSession) -> some View {
        let duration = session.durationSeconds
        let elapsed = min(max(0, Int(now.timeIntervalSince(session.startedAt))), duration)
        let remaining = max(0, duration - elapsed)

        return ZStack(alignment: .topTrailing) {
            AssetGraphicView(name: "temple_gate_header", mode: .contain, fallbackSymbol: "building.columns.fill")
                .frame(width: 132, height: 88)
                .padding(.trailing, 34)
                .offset(y: -58)
                .zIndex(0)

            ParchmentCard {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Session Timer")
                        .font(.headline.bold())
                    Text("\(elapsed.timerText) / \(duration.timerText)")
                        .font(.title2.monospacedDigit().bold())
                        .foregroundStyle(remaining < 300 ? .red : .primary)
                    HStack(spacing: 10) {
                        Button {
                            appState.changeSessionDuration(by: -5)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .frame(width: 26, height: 26)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Decrease session timer")

                        Text("\(session.limits.durationMinutes):00")
                            .monospacedDigit()

                        Button {
                            appState.changeSessionDuration(by: 5)
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .frame(width: 26, height: 26)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Increase session timer")
                    }
                    .font(.headline.bold())
                    .foregroundStyle(.yellow)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        Image("button_small_bg")
                            .resizable(capInsets: EdgeInsets(top: 10, leading: 18, bottom: 10, trailing: 18), resizingMode: .stretch)
                    )
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 8) {
                    Text(remaining < 300 ? "Tiger is tired..." : "Tiger is waiting...")
                        .font(.subheadline.weight(.medium))
                    AssetGraphicView(name: "guardian_tiger_session_companion", mode: .contain, fallbackSymbol: "pawprint.circle.fill")
                        .frame(width: 116, height: 96)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 12) {
                ForEach(FortuneSymbol.allCases) { symbol in
                    SymbolButton(symbol: symbol, count: session.symbolCounts[symbol, default: 0]) {
                        appState.recordSymbol(symbol)
                    }
                }
            }

            Divider().background(.brown)
            Text("Balance Dynamics")
                .font(.headline.bold())
            HStack(spacing: 8) {
                AmountPanel(title: "Bet", value: session.betTotal, tint: .guardianRed) { appState.changeBet(by: $0) }
                AmountPanel(title: "Profit", value: session.profit, tint: session.profit >= 0 ? Color.guardianGreen : Color.guardianRed) { appState.changeProfit(by: $0) }
                AmountPanel(title: "Win", value: session.winTotal, tint: .guardianRed) { appState.changeWin(by: $0) }
            }

            Divider().background(.brown)
            Text("Slot Temperature")
                .font(.headline.bold())
            HeatMeter(percent: session.heatPercent)
            Text(heatLabel(for: session.heatPercent))
                .font(.headline.bold())
                .foregroundStyle(session.heatPercent > 70 ? .red : .primary)

            TigerButton(title: "Leave The Temple", systemImage: "door.left.hand.open", role: .destructive) {
                showingFinishConfirmation = true
            }
            }
            .zIndex(1)
        }
        .padding(.top, 34)
        .padding(.horizontal, 22)
    }

    private var emptySessionContent: some View {
        ZStack(alignment: .topTrailing) {
            AssetGraphicView(name: "temple_gate_header", mode: .contain, fallbackSymbol: "building.columns.fill")
                .frame(width: 132, height: 88)
                .padding(.trailing, 34)
                .offset(y: -58)
                .zIndex(0)

            ParchmentCard {
                Image(systemName: "timer")
                    .font(.system(size: 58))
                    .foregroundStyle(.orange)
                Text("No active session")
                    .font(.title3.bold())
                Text("Set bankroll, Stop-Loss, Take-Profit and a timer before tracking symbols.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                TigerButton(title: "Set Limits", systemImage: "slider.horizontal.3") {
                    showingSetup = true
                }
            }
            .zIndex(1)
        }
        .padding(.horizontal, 22)
        .padding(.top, 60)
    }

    private func heatLabel(for percent: Int) -> String {
        switch percent {
        case 0...30: "COLD. Reduce the bet or pause."
        case 31...70: "WARM."
        default: "HOT. Consider locking in profit."
        }
    }
}

struct SymbolButton: View {
    let symbol: FortuneSymbol
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Image(symbol.imageAssetName)
                    .resizable()
                    .scaledToFit()
                    .padding(6)
                    .frame(width: 50, height: 50)
                    .background(
                        Image("panel_metric_bg")
                            .resizable(capInsets: EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8), resizingMode: .stretch)
                    )
                Text("\(count)")
                    .font(.caption.bold())
                    .frame(width: 28)
                    .background(
                        Image("session_counter_badge_bg")
                            .resizable(capInsets: EdgeInsets(top: 4, leading: 6, bottom: 4, trailing: 6), resizingMode: .stretch)
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(symbol.title), \(count)")
    }
}

struct AmountPanel: View {
    let title: String
    let value: Int
    let tint: Color
    let onChange: (Int) -> Void

    var body: some View {
        VStack(spacing: 5) {
            HStack(spacing: 4) {
                Button {
                    onChange(-1)
                } label: {
                    Image("balance_adjust_decrease")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 18, height: 18)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Decrease \(title)")

                VStack(spacing: 1) {
                    Text(title)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Color.guardianRed)
                    Text(title == "Profit" ? value.signedCurrencyText : "\(value)")
                        .font(.title2.bold())
                        .foregroundStyle(tint)
                        .minimumScaleFactor(0.55)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)

                Button {
                    onChange(1)
                } label: {
                    Image("balance_adjust_increase")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 18, height: 18)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Increase \(title)")
            }

            HStack(spacing: 4) {
                ForEach([2, 5, 10], id: \.self) { amount in
                    Button("+\(amount)") { onChange(amount) }
                        .font(.caption2.bold())
                        .foregroundStyle(.yellow)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(width: 29, height: 24)
                        .background(
                            Image("button_small_bg")
                                .resizable(capInsets: EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12), resizingMode: .stretch)
                        )
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 92)
        .padding(6)
        .background(
            Image("panel_metric_bg")
                .resizable(capInsets: EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12), resizingMode: .stretch)
        )
    }
}

struct HeatMeter: View {
    let percent: Int

    var body: some View {
        HStack {
            Image(systemName: "snowflake").foregroundStyle(.cyan)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Image("heat_meter_track_bg")
                        .resizable(capInsets: EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12), resizingMode: .stretch)
                    Image("heat_meter_thumb")
                        .resizable(capInsets: EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4), resizingMode: .stretch)
                        .frame(width: 18, height: 26)
                        .offset(x: min(proxy.size.width - 18, max(0, proxy.size.width * CGFloat(percent) / 100.0 - 9)))
                }
            }
            .frame(height: 18)
            Image(systemName: "flame.fill").foregroundStyle(.red)
        }
    }
}
