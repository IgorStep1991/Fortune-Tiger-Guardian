import Foundation

enum GuardianTab: String, CaseIterable, Identifiable, Codable {
    case journal
    case analytics
    case temple
    case session
    case scroll

    var id: String { rawValue }

    var title: String {
        switch self {
        case .journal: "Journal"
        case .analytics: "Analytics"
        case .temple: "Temple"
        case .session: "Lines"
        case .scroll: "Scroll"
        }
    }

    func tabAssetName(isActive: Bool) -> String {
        "tab_\(rawValue)_\(isActive ? "active" : "inactive")"
    }
}

enum TigerMood: String, Codable {
    case calm
    case excited
    case angry

    var title: String {
        switch self {
        case .calm: "CALM"
        case .excited: "EXCITED"
        case .angry: "ANGRY"
        }
    }

    var message: String {
        switch self {
        case .calm: "The tiger is relaxed. Set your limits and start a session."
        case .excited: "The slot is warm. Stay disciplined and protect the win."
        case .angry: "A limit was reached. Stop now and record the lesson."
        }
    }

    var homeAvatarAssetName: String {
        switch self {
        case .calm: "avatar_tiger_home_calm"
        case .excited: "avatar_tiger_home_excited"
        case .angry: "avatar_tiger_home_angry"
        }
    }

    var homeHeroAssetName: String {
        switch self {
        case .calm: "guardian_tiger_calm_hero"
        case .excited: "guardian_tiger_excited_hero"
        case .angry: "guardian_tiger_angry_hero"
        }
    }

    var journalAvatarAssetName: String {
        switch self {
        case .calm: "avatar_tiger_journal_calm"
        case .excited: "avatar_tiger_journal_excited"
        case .angry: "avatar_tiger_journal_angry"
        }
    }
}

enum FortuneSymbol: String, CaseIterable, Codable, Identifiable {
    case mandarin
    case firework
    case envelope
    case wallet
    case jade
    case goldBar
    case wild

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mandarin: "Mandarin"
        case .firework: "Firework"
        case .envelope: "Envelope"
        case .wallet: "Wallet"
        case .jade: "Jade"
        case .goldBar: "Gold Bar"
        case .wild: "Wild"
        }
    }

    var shortTitle: String {
        switch self {
        case .mandarin: "Mandarins"
        case .firework: "Fireworks"
        case .envelope: "Envelopes"
        case .wallet: "Wallets"
        case .jade: "Jade"
        case .goldBar: "Gold Bars"
        case .wild: "Wild"
        }
    }

    var weight: Int {
        switch self {
        case .mandarin, .firework: 1
        case .envelope, .wallet: 2
        case .jade, .goldBar: 4
        case .wild: 6
        }
    }

    var symbolName: String {
        switch self {
        case .mandarin: "leaf.fill"
        case .firework: "sparkles"
        case .envelope: "envelope.fill"
        case .wallet: "bag.fill"
        case .jade: "circle.hexagongrid.fill"
        case .goldBar: "shippingbox.fill"
        case .wild: "pawprint.fill"
        }
    }

    var imageAssetName: String {
        switch self {
        case .mandarin: "symbol_mandarin"
        case .firework: "symbol_firework"
        case .envelope: "symbol_envelope"
        case .wallet: "symbol_wallet"
        case .jade: "symbol_jade"
        case .goldBar: "symbol_gold_bar"
        case .wild: "symbol_wild"
        }
    }
}

struct SessionLimits: Codable, Equatable {
    var bankroll: Int = 100
    var stopLoss: Int = 30
    var takeProfit: Int = 50
    var durationMinutes: Int = 25
    var platform: String = "Mobile"
}

struct ActiveTigerSession: Codable, Equatable {
    var id = UUID()
    var startedAt = Date()
    var limits = SessionLimits()
    var symbolCounts: [FortuneSymbol: Int] = Dictionary(uniqueKeysWithValues: FortuneSymbol.allCases.map { ($0, 0) })
    var recentSymbols: [FortuneSymbol] = []
    var betTotal = 0
    var winTotal = 0

    var profit: Int { winTotal - betTotal }
    var elapsedSeconds: Int { max(0, Int(Date().timeIntervalSince(startedAt))) }
    var durationSeconds: Int { limits.durationMinutes * 60 }
    var remainingSeconds: Int { max(0, durationSeconds - elapsedSeconds) }

    var heatPercent: Int {
        let lastTen = recentSymbols.suffix(10)
        guard !lastTen.isEmpty else { return 0 }
        let score = lastTen.reduce(0) { $0 + $1.weight }
        let maxScore = 10 * (FortuneSymbol.wild.weight)
        return min(100, Int((Double(score) / Double(maxScore)) * 100.0))
    }

    var mood: TigerMood {
        if remainingSeconds == 0 || profit <= -limits.stopLoss { return .angry }
        if profit > 0 || heatPercent >= 71 { return .excited }
        return .calm
    }

    var dominantSymbol: FortuneSymbol? {
        symbolCounts.max { $0.value < $1.value }?.value == 0 ? nil : symbolCounts.max { $0.value < $1.value }?.key
    }
}

struct SessionRecord: Identifiable, Codable, Equatable {
    var id: UUID
    var date: Date
    var durationSeconds: Int
    var platform: String
    var profit: Int
    var limitTriggered: Bool
    var mood: TigerMood
    var symbolCounts: [FortuneSymbol: Int]
    var note: String

    var dominantSymbol: FortuneSymbol? {
        symbolCounts.max { $0.value < $1.value }?.value == 0 ? nil : symbolCounts.max { $0.value < $1.value }?.key
    }
}

struct BonusReward: Identifiable, Codable, Equatable {
    var id = UUID()
    var code: String
    var title: String
    var claimedAt: Date
}

struct TigerAppData: Codable, Equatable {
    var activeSession: ActiveTigerSession?
    var records: [SessionRecord] = []
    var rewards: [BonusReward] = []
    var lastGiftClaimDate: Date?

    static let empty = TigerAppData()
}
