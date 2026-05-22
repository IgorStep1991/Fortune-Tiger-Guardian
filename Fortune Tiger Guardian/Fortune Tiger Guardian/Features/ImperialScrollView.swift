import SwiftUI

struct ImperialScrollView: View {
    @EnvironmentObject private var appState: AppState
    @State private var revealProgress: CGFloat = 0
    @State private var claimedReward: BonusReward?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    OrnamentalTitle(text: "Imperial Scroll")
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 58)

                ZStack(alignment: .topTrailing) {
                    AssetGraphicView(name: "temple_gate_header", mode: .contain, fallbackSymbol: "building.columns.fill")
                        .frame(width: 132, height: 88)
                        .padding(.trailing, 34)
                        .offset(y: -58)
                        .zIndex(0)

                    ParchmentCard {
                        Text(appState.canClaimGiftToday ? "Scratch and reveal your daily gift!" : "Return tomorrow for a new scroll.")
                            .font(.headline.bold())
                            .multilineTextAlignment(.center)

                        if appState.canClaimGiftToday {
                            ScratchRewardReveal(
                                reward: revealedReward,
                                revealProgress: $revealProgress
                            )
                            .frame(maxWidth: 252)
                            .frame(height: 366)
                            .padding(.vertical, 14)

                            TigerButton(title: revealProgress < 0.95 ? "Erase Layer" : "Claim Gift", systemImage: "gift.fill") {
                                if revealProgress < 0.95 {
                                    withAnimation(.easeOut(duration: 0.35)) {
                                        revealProgress = min(1, revealProgress + 0.18)
                                    }
                                } else {
                                    claimedReward = appState.claimGift()
                                    revealProgress = 1
                                }
                            }
                            .disabled(!appState.canClaimGiftToday)
                        }
                    }
                    .zIndex(1)
                }
                .padding(.horizontal, 22)
                .padding(.top, 34)

                if !appState.rewards.isEmpty {
                    ParchmentCard {
                        Text("Accepted Gifts")
                            .font(.headline.bold())
                        ForEach(appState.rewards.prefix(3)) { reward in
                            HStack {
                                AssetGraphicView(name: "imperial_scroll_cover", mode: .contain, fallbackSymbol: "scroll.fill")
                                    .frame(width: 42, height: 42)
                                VStack(alignment: .leading) {
                                    Text(reward.code).font(.subheadline.bold())
                                    Text(reward.title).font(.caption)
                                }
                                Spacer()
                                Text(reward.claimedAt.formatted(.dateTime.month(.abbreviated).day()))
                                    .font(.caption)
                            }
                        }
                    }
                    .padding(.horizontal, 22)
                }
            }
        }
        .onAppear {
            revealProgress = appState.canClaimGiftToday ? 0 : 1
            claimedReward = nil
        }
    }

    private var revealedReward: BonusReward {
        claimedReward ?? BonusReward(code: "GOLD-50", title: "50 Free Games", claimedAt: Date())
    }
}

struct ScratchRewardReveal: View {
    let reward: BonusReward
    @Binding var revealProgress: CGFloat
    @State private var particles: [ScratchParticle] = []

    var body: some View {
        ZStack {
            RevealedRewardCard(reward: reward)
                .opacity(revealProgress >= 0.95 ? 1 : 0)

            ScratchCover(progress: revealProgress)
                .opacity(max(0, 1 - revealProgress))
                .accessibilityLabel("Scratch card")

            ForEach(particles) { particle in
                ScratchParticleView(particle: particle)
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 3, coordinateSpace: .local)
                .onChanged { value in
                    guard revealProgress < 1 else { return }
                    revealProgress = min(1, revealProgress + 0.025)
                    emitParticles(near: value.location)
                }
        )
    }

    private func emitParticles(near point: CGPoint) {
        let newParticles = (0..<5).map { _ in
            ScratchParticle(origin: point)
        }
        particles.append(contentsOf: newParticles)
        let particleIDs = newParticles.map(\.id)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            particles.removeAll { particleIDs.contains($0.id) }
        }
    }
}

struct ScratchParticle: Identifiable {
    let id = UUID()
    let origin: CGPoint
    let xDrift: CGFloat
    let fallDistance: CGFloat
    let size: CGFloat
    let rotation: Double

    init(origin: CGPoint) {
        self.origin = origin
        self.xDrift = CGFloat.random(in: -18...18)
        self.fallDistance = CGFloat.random(in: 28...76)
        self.size = CGFloat.random(in: 4...8)
        self.rotation = Double.random(in: -90...90)
    }
}

struct ScratchParticleView: View {
    let particle: ScratchParticle
    @State private var isFalling = false

    var body: some View {
        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 1.0, green: 0.86, blue: 0.24),
                        Color(red: 0.82, green: 0.44, blue: 0.03)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: particle.size, height: particle.size * 0.72)
            .rotationEffect(.degrees(isFalling ? particle.rotation + 180 : particle.rotation))
            .position(
                x: particle.origin.x + (isFalling ? particle.xDrift : 0),
                y: particle.origin.y + (isFalling ? particle.fallDistance : 0)
            )
            .opacity(isFalling ? 0 : 0.95)
            .animation(.easeOut(duration: 0.85), value: isFalling)
            .allowsHitTesting(false)
            .onAppear {
                isFalling = true
            }
    }
}

struct ScratchCover: View {
    let progress: CGFloat

    var body: some View {
        Image("scratch_card_cover_bg")
            .resizable(capInsets: EdgeInsets(top: 18, leading: 18, bottom: 18, trailing: 18), resizingMode: .stretch)
            .overlay {
                VStack(spacing: 20) {
                    Text(progress < 0.75 ? "Swipe to uncover" : "Almost revealed")
                        .font(.headline.bold())
                }
                .foregroundStyle(.brown.opacity(0.65))
            }
    }
}

struct RevealedRewardCard: View {
    let reward: BonusReward?

    var body: some View {
        Image("panel_reward_card_bg")
            .resizable(capInsets: EdgeInsets(top: 18, leading: 18, bottom: 18, trailing: 18), resizingMode: .stretch)
            .overlay {
                VStack(spacing: 18) {
                    Text("BONUS CODE")
                        .font(.title2.weight(.heavy))
                        .foregroundStyle(.red)
                    Image("bonus_qr_code")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 116, height: 116)
                    Text(reward?.title.uppercased() ?? "50 FREE GAMES")
                        .font(.headline.weight(.heavy))
                    Text(reward?.code ?? "GOLD-50")
                        .font(.caption.monospaced().weight(.bold))
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
    }
}
