import Foundation
import SwiftUI
import Combine

@MainActor
final class AppState: ObservableObject {
    @Published private(set) var data: TigerAppData = .empty
    @Published var selectedTab: GuardianTab = .temple
    @Published var userMessage: String?

    private let store = TigerDataStore()
    private let calendar = Calendar.current

    init() {
        load()
    }

    var activeSession: ActiveTigerSession? { data.activeSession }
    var records: [SessionRecord] { data.records.sorted { $0.date > $1.date } }
    var rewards: [BonusReward] { data.rewards.sorted { $0.claimedAt > $1.claimedAt } }

    var monthlyProfit: Int {
        data.records.filter { calendar.isDate($0.date, equalTo: Date(), toGranularity: .month) }.reduce(0) { $0 + $1.profit }
    }

    var monthlyROI: Int {
        let monthly = data.records.filter { calendar.isDate($0.date, equalTo: Date(), toGranularity: .month) }
        guard !monthly.isEmpty else { return 0 }
        let base = monthly.count * 100
        return Int((Double(monthlyProfit) / Double(base)) * 100.0)
    }

    var disciplineRate: Int {
        guard !data.records.isEmpty else { return 0 }
        let clean = data.records.filter { !$0.limitTriggered }.count
        return Int((Double(clean) / Double(data.records.count)) * 100.0)
    }

    var templeMood: TigerMood {
        guard let activeSession else { return .calm }
        if activeSession.heatPercent > 70 { return .angry }
        return activeSession.mood
    }

    var canClaimGiftToday: Bool {
        guard let lastGiftClaimDate = data.lastGiftClaimDate else { return true }
        return !calendar.isDateInToday(lastGiftClaimDate)
    }

    func startSession(limits: SessionLimits) {
        data.activeSession = ActiveTigerSession(limits: limits)
        selectedTab = .session
        persist()
    }

    func recordSymbol(_ symbol: FortuneSymbol) {
        guard var session = data.activeSession else { return }
        session.symbolCounts[symbol, default: 0] += 1
        session.recentSymbols.append(symbol)
        if session.recentSymbols.count > 10 {
            session.recentSymbols.removeFirst(session.recentSymbols.count - 10)
        }
        data.activeSession = session
        persist()
    }

    func changeSessionDuration(by minutes: Int) {
        guard minutes != 0, var session = data.activeSession else { return }
        let elapsedMinutes = Int(ceil(Double(session.elapsedSeconds) / 60.0))
        let minimumDuration = max(5, elapsedMinutes + 1)
        session.limits.durationMinutes = min(60, max(minimumDuration, session.limits.durationMinutes + minutes))
        data.activeSession = session
        persist()
        finalizeIfRequired()
    }

    func addBet(_ amount: Int) {
        guard amount > 0, var session = data.activeSession else { return }
        session.betTotal += amount
        data.activeSession = session
        persist()
        finalizeIfRequired()
    }

    func changeBet(by amount: Int) {
        guard amount != 0, var session = data.activeSession else { return }
        session.betTotal = max(0, session.betTotal + amount)
        data.activeSession = session
        persist()
        finalizeIfRequired()
    }

    func addWin(_ amount: Int) {
        guard amount > 0, var session = data.activeSession else { return }
        session.winTotal += amount
        data.activeSession = session
        persist()
    }

    func changeWin(by amount: Int) {
        guard amount != 0, var session = data.activeSession else { return }
        session.winTotal = max(0, session.winTotal + amount)
        data.activeSession = session
        persist()
    }

    func changeProfit(by amount: Int) {
        guard amount != 0, var session = data.activeSession else { return }
        session.winTotal = max(0, session.winTotal + amount)
        data.activeSession = session
        persist()
        finalizeIfRequired()
    }

    func finalizeIfRequired() {
        guard let session = data.activeSession else { return }
        if session.remainingSeconds == 0 || session.profit <= -session.limits.stopLoss {
            finishSession(reason: "The guardian stopped the session because a limit was reached.")
        }
    }

    func finishSession(reason: String? = nil) {
        guard let session = data.activeSession else { return }
        let record = SessionRecord(
            id: session.id,
            date: session.startedAt,
            durationSeconds: min(session.elapsedSeconds, session.durationSeconds),
            platform: session.limits.platform.isEmpty ? "Mobile" : session.limits.platform,
            profit: session.profit,
            limitTriggered: session.remainingSeconds == 0 || session.profit <= -session.limits.stopLoss,
            mood: session.mood,
            symbolCounts: session.symbolCounts,
            note: ""
        )
        data.activeSession = nil
        data.records.insert(record, at: 0)
        selectedTab = .journal
        userMessage = reason ?? "Session saved to the journal."
        persist()
    }

    func deleteRecord(_ record: SessionRecord) {
        data.records.removeAll { $0.id == record.id }
        persist()
    }

    func saveNote(_ note: String, for record: SessionRecord) {
        guard let index = data.records.firstIndex(where: { $0.id == record.id }) else { return }
        data.records[index].note = String(note.prefix(120))
        persist()
    }

    func claimGift() -> BonusReward? {
        guard canClaimGiftToday else {
            userMessage = "The Imperial Scroll opens once per day. Return tomorrow for the next gift."
            return nil
        }
        let reward = Self.rewardPool.randomElement() ?? Self.rewardPool[0]
        let claimed = BonusReward(code: reward.code, title: reward.title, claimedAt: Date())
        data.rewards.insert(claimed, at: 0)
        data.lastGiftClaimDate = Date()
        persist()
        return claimed
    }

    private func load() {
        do {
            data = try store.load()
        } catch {
            data = .empty
            userMessage = "Saved data could not be opened. A fresh journal is ready."
        }
    }

    private func persist() {
        do {
            try store.save(data)
        } catch {
            userMessage = "Changes are visible now, but could not be saved on this device."
        }
    }

    private static let rewardPool: [(code: String, title: String)] = [
        ("TIGER-10", "10 Free Games"),
        ("JADE-20", "20 Free Games"),
        ("TEMPLE-25", "25 Free Games"),
        ("WILD-30", "30 Free Games"),
        ("GOLD-50", "50 Free Games"),
        ("LUCK-15", "15 Free Games"),
        ("CALM-05", "5 Free Games"),
        ("ROAR-40", "40 Free Games"),
        ("LOTUS-12", "12 Free Games"),
        ("SCROLL-18", "18 Free Games")
    ]
}

struct TigerDataStore {
    private var fileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("FortuneTigerGuardian", isDirectory: true)
            .appendingPathComponent("data.json")
    }

    func load() throws -> TigerAppData {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return .empty }
        let payload = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(TigerAppData.self, from: payload)
    }

    func save(_ data: TigerAppData) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(data).write(to: fileURL, options: [.atomic])
    }
}
