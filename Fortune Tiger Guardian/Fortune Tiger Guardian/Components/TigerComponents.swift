import SwiftUI

enum GraphicMode {
    case cover
    case contain
    case fill
}

struct TigerBackground: View {
    var body: some View {
        Image("background_red_silk_pattern")
            .resizable(resizingMode: .tile)
            .ignoresSafeArea()
    }
}

struct TemplePattern: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let step: CGFloat = 28
        var y = rect.minY
        while y < rect.maxY {
            var x = rect.minX
            while x < rect.maxX {
                path.addEllipse(in: CGRect(x: x, y: y, width: step * 0.55, height: step * 0.35))
                x += step
            }
            y += step
        }
        return path
    }
}

struct AssetGraphicView: View {
    let name: String
    let mode: GraphicMode
    let fallbackSymbol: String

    var body: some View {
        GeometryReader { proxy in
            graphic
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var graphic: some View {
        switch mode {
        case .cover:
            Image(name).resizable().scaledToFill()
        case .contain:
            Image(name).resizable().scaledToFit()
        case .fill:
            Image(name).resizable()
        }
    }
}

struct OrnamentalTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(.title3, design: .rounded, weight: .heavy))
            .foregroundStyle(.yellow)
            .minimumScaleFactor(0.7)
            .lineLimit(1)
            .padding(.horizontal, 28)
            .padding(.vertical, 9)
            .background(
                Image("title_plaque_bg")
                    .resizable(capInsets: EdgeInsets(top: 14, leading: 28, bottom: 14, trailing: 28), resizingMode: .stretch)
            )
            .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
    }
}

struct ParchmentCard<Content: View>: View {
    var backgroundAssetName = "panel_parchment_bg"
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 12) {
            content
        }
        .padding(14)
        .background(
            Image(backgroundAssetName)
                .resizable(capInsets: EdgeInsets(top: 18, leading: 18, bottom: 18, trailing: 18), resizingMode: .stretch)
        )
        .foregroundStyle(Color(red: 0.20, green: 0.10, blue: 0.02))
    }
}

struct TigerButton: View {
    let title: String
    let systemImage: String
    var role: ButtonRole?
    var action: () -> Void

    var body: some View {
        Button(role: role, action: action) {
            Label(title, systemImage: systemImage)
                .font(.system(.headline, design: .rounded, weight: .heavy))
                .foregroundStyle(.yellow)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    Image("button_primary_bg")
                        .resizable(capInsets: EdgeInsets(top: 18, leading: 28, bottom: 18, trailing: 28), resizingMode: .stretch)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct GuardianTabBar: View {
    @Binding var selection: GuardianTab

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                ForEach(GuardianTab.allCases) { tab in
                    Button {
                        selection = tab
                    } label: {
                        Image(tab.tabAssetName(isActive: selection == tab))
                            .resizable()
                            .scaledToFit()
                            .frame(width: 34, height: 34)
                            .frame(width: 68, height: 58)
                            .background(selection == tab ? Color.yellow.opacity(0.12) : Color.clear)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tab.title)
                    .accessibilityAddTraits(selection == tab ? .isSelected : [])
                    if tab != GuardianTab.allCases.last {
                        Divider().background(.yellow.opacity(0.6))
                    }
                }
            }
            .frame(width: min(proxy.size.width, 340), height: 58)
            .background(
                Image("tabbar_panel_bg")
                    .resizable(capInsets: EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8), resizingMode: .stretch)
            )
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .frame(height: 58)
    }
}

struct MetricTile: View {
    let title: String
    let value: String?
    let assetName: String
    let tint: Color

    var body: some View {
        VStack(spacing: 6) {
            if value != nil {
                Image(assetName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 34, height: 34)
            }
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.72)
            if let value {
                Text(value)
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(tint)
                    .minimumScaleFactor(0.65)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            } else {
                Image(assetName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 52, height: 52)
                    .accessibilityLabel(title)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 124)
        .padding(8)
        .background(
            Image("panel_metric_bg")
                .resizable(capInsets: EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12), resizingMode: .stretch)
        )
    }
}

extension Color {
    static let guardianGreen = Color(red: 0.08, green: 0.46, blue: 0.08)
    static let guardianRed = Color(red: 0.62, green: 0.02, blue: 0.02)
}

extension Int {
    var signedCurrencyText: String {
        self > 0 ? "+\(self)" : "\(self)"
    }
}

extension TimeInterval {
    var timerText: String {
        let seconds = max(0, Int(self))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}

extension Int {
    var timerText: String { TimeInterval(self).timerText }
}
