import SwiftUI

struct AnalyticsView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(alignment: .bottom) {
                    OrnamentalTitle(text: "Analytics")
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 56)

                ZStack(alignment: .topTrailing) {
                    AssetGraphicView(name: "guardian_tiger_analytics_header", mode: .contain, fallbackSymbol: "pawprint.circle.fill")
                        .frame(width: 124, height: 100)
                        .padding(.trailing, 34)
                        .offset(y: -92)
                        .zIndex(0)

                    ParchmentCard {
                        Text("FENG SHUI STATISTICS")
                            .font(.headline.weight(.heavy))
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                            MetricTile(title: "AVG Session Time", value: "\(averageMinutes) MIN", assetName: "metric_avg_session_time", tint: .guardianGreen)
                            MetricTile(title: "Discipline Metric", value: "+\(appState.disciplineRate)%", assetName: "metric_discipline_shield", tint: .guardianGreen)
                            MetricTile(title: "Monthly ROI", value: "\(appState.monthlyROI.signedCurrencyText)%", assetName: "metric_roi_trend", tint: appState.monthlyROI >= 0 ? Color.guardianGreen : Color.guardianRed)
                            MetricTile(title: "Luckiest Symbol", value: nil, assetName: luckiestSymbol?.imageAssetName ?? "metric_luckiest_symbol", tint: .guardianGreen)
                        }
                        .frame(height: 124)

                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                SymbolPieChart(values: symbolValues)
                                    .frame(width: 140, height: 140)
                                    .accessibilityLabel("Symbol frequency chart")
                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(FortuneSymbol.allCases) { symbol in
                                        HStack(spacing: 6) {
                                            Circle()
                                                .fill(color(for: symbol))
                                                .frame(width: 8, height: 8)
                                            Text(symbol.shortTitle)
                                                .font(.caption.weight(.semibold))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.75)
                                        }
                                    }
                                }
                                Spacer()
                            }
                        }
                        .padding(10)
                        .background(
                            Image("panel_chart_bg")
                                .resizable(capInsets: EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12), resizingMode: .stretch)
                        )

                        VStack(spacing: 8) {
                            Text("BANKROLL TREND")
                                .font(.headline.weight(.heavy))
                            BankrollLineChart(records: appState.records)
                                .frame(height: 154)
                                .accessibilityLabel("Bankroll trend chart")
                        }
                        .padding(10)
                        .background(
                            Image("panel_chart_bg")
                                .resizable(capInsets: EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12), resizingMode: .stretch)
                        )
                    }
                    .zIndex(1)
                }
                .padding(.horizontal, 22)
                .padding(.top, 34)
            }
        }
    }

    private var averageMinutes: Int {
        guard !appState.records.isEmpty else { return 0 }
        let average = appState.records.reduce(0) { $0 + $1.durationSeconds } / appState.records.count
        return max(0, average / 60)
    }

    private var symbolValues: [(FortuneSymbol, Int)] {
        FortuneSymbol.allCases.map { symbol in
            (symbol, appState.records.reduce(0) { $0 + ($1.symbolCounts[symbol] ?? 0) })
        }
    }

    private var luckiestSymbol: FortuneSymbol? {
        symbolValues.max { $0.1 < $1.1 }?.1 == 0 ? nil : symbolValues.max { $0.1 < $1.1 }?.0
    }

    private func color(for symbol: FortuneSymbol) -> Color {
        switch symbol {
        case .mandarin: .cyan
        case .firework: .purple
        case .envelope: .red
        case .wallet: .guardianGreen
        case .jade: .orange
        case .goldBar: .indigo
        case .wild: .pink
        }
    }
}

struct SymbolPieChart: View {
    let values: [(FortuneSymbol, Int)]

    var body: some View {
        ZStack {
            ForEach(slices, id: \.symbol.id) { slice in
                PieSlice(startAngle: slice.start, endAngle: slice.end)
                    .fill(color(for: slice.symbol))
            }
            Circle()
                .fill(Color(red: 1.0, green: 0.82, blue: 0.50))
                .frame(width: 58, height: 58)
            Text("30\nDays")
                .font(.caption2.bold())
                .multilineTextAlignment(.center)
                .foregroundStyle(.red)
        }
    }

    private var slices: [(symbol: FortuneSymbol, start: Angle, end: Angle)] {
        let total = max(1, values.reduce(0) { $0 + $1.1 })
        var current = -90.0
        return values.map { item in
            let size = Double(max(item.1, total == 1 ? 1 : 0)) / Double(total) * 360.0
            let result = (item.0, Angle(degrees: current), Angle(degrees: current + size))
            current += size
            return result
        }
    }

    private func color(for symbol: FortuneSymbol) -> Color {
        switch symbol {
        case .mandarin: .cyan
        case .firework: .purple
        case .envelope: .red
        case .wallet: .guardianGreen
        case .jade: .orange
        case .goldBar: .indigo
        case .wild: .pink
        }
    }
}

struct PieSlice: Shape {
    let startAngle: Angle
    let endAngle: Angle

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        path.move(to: center)
        path.addArc(center: center, radius: min(rect.width, rect.height) / 2, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        path.closeSubpath()
        return path
    }
}

struct BankrollLineChart: View {
    let records: [SessionRecord]

    var body: some View {
        let buckets = weeklyBuckets
        HStack(alignment: .center, spacing: 6) {
            Text("Profit / loss by date")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .rotationEffect(.degrees(-90))
                .fixedSize()
                .frame(width: 18)

            VStack(spacing: 6) {
                GeometryReader { proxy in
                    let chartSize = CGSize(width: proxy.size.width, height: max(1, proxy.size.height - 20))
                    let points = chartPoints(for: buckets.map(\.value), in: chartSize)
                    ZStack(alignment: .topLeading) {
                        grid
                            .frame(width: chartSize.width, height: chartSize.height)
                        if buckets.allSatisfy({ $0.value == 0 }) {
                            Text("No completed sessions yet")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: chartSize.width, height: chartSize.height)
                        } else {
                            Path { path in
                                path.move(to: points[0])
                                for point in points.dropFirst() {
                                    path.addLine(to: point)
                                }
                            }
                            .stroke(Color.guardianGreen, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                            ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                                Circle()
                                    .fill(.white)
                                    .stroke(Color.guardianGreen, lineWidth: 2)
                                    .frame(width: 9, height: 9)
                                    .position(point)
                            }
                        }
                    }
                }
                .frame(height: 124)

                HStack(spacing: 0) {
                    ForEach(buckets) { bucket in
                        Text(bucket.label)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private var grid: some View {
        VStack {
            ForEach(0..<4, id: \.self) { _ in
                Divider().background(.brown.opacity(0.35))
                Spacer()
            }
            Divider().background(.brown.opacity(0.35))
        }
        .overlay {
            HStack {
                ForEach(0..<4, id: \.self) { _ in
                    Divider().background(.brown.opacity(0.22))
                    Spacer()
                }
            }
        }
    }

    private var weeklyBuckets: [WeekBucket] {
        let calendar = Calendar.current
        let today = Date()
        let currentWeekStart = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        return (0..<4).reversed().map { offset in
            let start = calendar.date(byAdding: .weekOfYear, value: -offset, to: currentWeekStart) ?? currentWeekStart
            let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
            let value = records
                .filter { record in
                    record.date >= start && record.date < (calendar.date(byAdding: .day, value: 7, to: start) ?? end)
                }
                .reduce(0) { $0 + $1.profit }
            return WeekBucket(label: weekLabel(start: start, end: end), value: value)
        }
    }

    private func weekLabel(start: Date, end: Date) -> String {
        let calendar = Calendar.current
        let startDay = calendar.component(.day, from: start)
        let endDay = calendar.component(.day, from: end)
        let month = end.formatted(.dateTime.month(.abbreviated))
        return "\(startDay)-\(endDay) \(month)"
    }

    private func chartPoints(for values: [Int], in size: CGSize) -> [CGPoint] {
        let minValue = min(values.min() ?? 0, 0)
        let maxValue = max(values.max() ?? 0, 1)
        let span = max(1, maxValue - minValue)
        return values.enumerated().map { index, value in
            let x = CGFloat(index) / CGFloat(max(1, values.count - 1)) * size.width
            let normalized = CGFloat(value - minValue) / CGFloat(span)
            let y = size.height - normalized * size.height
            return CGPoint(x: x, y: y)
        }
    }
}

private struct WeekBucket: Identifiable {
    let id = UUID()
    let label: String
    let value: Int
}
