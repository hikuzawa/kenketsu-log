import WidgetKit
import SwiftUI

private let kAppGroupId = "group.com.hikuzawa.kenketsulog"

struct KenketsuEntry: TimelineEntry {
    let date: Date
    let totalCount: Int
    let totalLiters: String
    let estimatedPeople: Int
    let peopleGoalTarget: Int
    let count400: Int
    let count200: Int
    let countPlasma: Int
    let countPlatelet: Int
    let next400Days: Int
    let next400DateLabel: String
    let next400Progress: Double
    let componentReady: Bool
    let nextComponentDays: Int
    let badgeCount: Int
}

struct KenketsuProvider: TimelineProvider {
    func placeholder(in context: Context) -> KenketsuEntry {
        KenketsuEntry(
            date: Date(),
            totalCount: 12,
            totalLiters: "4.8",
            estimatedPeople: 36,
            peopleGoalTarget: 50,
            count400: 8,
            count200: 0,
            countPlasma: 2,
            countPlatelet: 2,
            next400Days: 18,
            next400DateLabel: "1/15",
            next400Progress: 0.76,
            componentReady: true,
            nextComponentDays: 0,
            badgeCount: 8
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (KenketsuEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<KenketsuEntry>) -> Void) {
        let entry = loadEntry()
        let nextRefresh = Calendar.current.date(byAdding: .hour, value: 6, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadEntry() -> KenketsuEntry {
        let defaults = UserDefaults(suiteName: kAppGroupId)
        return KenketsuEntry(
            date: Date(),
            totalCount: defaults?.integer(forKey: "totalCount") ?? 0,
            totalLiters: defaults?.string(forKey: "totalLiters") ?? "0.0",
            estimatedPeople: defaults?.integer(forKey: "estimatedPeople") ?? 0,
            peopleGoalTarget: max(15, defaults?.integer(forKey: "peopleGoalTarget") ?? 15),
            count400: defaults?.integer(forKey: "count400") ?? 0,
            count200: defaults?.integer(forKey: "count200") ?? 0,
            countPlasma: defaults?.integer(forKey: "countPlasma") ?? 0,
            countPlatelet: defaults?.integer(forKey: "countPlatelet") ?? 0,
            next400Days: defaults?.integer(forKey: "next400Days") ?? 0,
            next400DateLabel: defaults?.string(forKey: "next400DateLabel") ?? "今日",
            next400Progress: defaults?.double(forKey: "next400Progress") ?? 1.0,
            componentReady: defaults?.object(forKey: "componentReady") as? Bool ?? true,
            nextComponentDays: defaults?.integer(forKey: "nextComponentDays") ?? 0,
            badgeCount: defaults?.integer(forKey: "badgeCount") ?? 0
        )
    }
}

private extension Color {
    static let kenketsuRose = Color(red: 0.882, green: 0.114, blue: 0.282)
    static let kenketsuRoseSoft = Color(red: 1.0, green: 0.945, blue: 0.949)
    static let kenketsuRoseTint = Color(red: 1.0, green: 0.894, blue: 0.902)
    static let kenketsuPlasma = Color(red: 0.220, green: 0.741, blue: 0.973)
    static let kenketsuPlasmaDark = Color(red: 0.008, green: 0.518, blue: 0.780)
    static let kenketsuPlasmaSoft = Color(red: 0.941, green: 0.976, blue: 1.0)
    static let kenketsuPlatelet = Color(red: 0.984, green: 0.749, blue: 0.141)
    static let kenketsuSlate = Color(red: 0.059, green: 0.090, blue: 0.165)
    static let kenketsuMuted = Color(red: 0.392, green: 0.455, blue: 0.545)
    static let kenketsuDotGray = Color(red: 0.886, green: 0.910, blue: 0.941)
}

struct SmallWidgetView: View {
    let entry: KenketsuEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "drop.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.kenketsuRose)
                Text("献血ログ")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.kenketsuSlate)
            }
            Spacer(minLength: 2)
            Text("400mLまで")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.kenketsuMuted)
            Text(entry.next400Days <= 0 ? "今日からOK!" : "あと\(entry.next400Days)日")
                .font(.system(size: 22, weight: .heavy))
                .foregroundColor(.kenketsuRose)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.kenketsuRoseTint)
                    Capsule()
                        .fill(Color.kenketsuRose)
                        .frame(width: geo.size.width * CGFloat(max(0.05, min(1.0, entry.next400Progress))))
                }
            }
            .frame(height: 6)
            Spacer(minLength: 2)
            Text("累計 \(entry.totalLiters)L · \(entry.estimatedPeople)人分")
                .font(.system(size: 10.5, weight: .bold))
                .foregroundColor(.kenketsuMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color.white)
        .overlay(
            Rectangle()
                .fill(Color.kenketsuRose)
                .frame(height: 4),
            alignment: .top
        )
    }
}

struct MediumWidgetView: View {
    let entry: KenketsuEntry

    private func dotColors() -> [Color] {
        let slots = 20
        let scale = Double(slots) / Double(max(1, entry.peopleGoalTarget))
        let nRose = Int(round(Double((entry.count400 + entry.count200) * 3) * scale))
        let nBlue = Int(round(Double(entry.countPlasma * 3) * scale))
        let nGold = Int(round(Double(entry.countPlatelet * 3) * scale))
        var result: [Color] = []
        result.append(contentsOf: Array(repeating: .kenketsuRose, count: max(0, nRose)))
        result.append(contentsOf: Array(repeating: .kenketsuPlasma, count: max(0, nBlue)))
        result.append(contentsOf: Array(repeating: .kenketsuPlatelet, count: max(0, nGold)))
        if result.count > slots {
            result = Array(result.prefix(slots))
        }
        while result.count < slots {
            result.append(.kenketsuDotGray)
        }
        return result
    }

    var body: some View {
        let colors = dotColors()
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 4) {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.kenketsuRose)
                    Text("いのちをつなぐ献血ログ")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.kenketsuSlate)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Text("累計 \(entry.totalLiters) L")
                    .font(.system(size: 21, weight: .heavy))
                    .foregroundColor(.kenketsuSlate)
                Text("最大 \(entry.estimatedPeople)人分")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundColor(.kenketsuRose)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.kenketsuRoseTint)
                    .clipShape(Capsule())
                Spacer(minLength: 2)
                VStack(spacing: 3) {
                    ForEach(0..<2, id: \.self) { row in
                        HStack(spacing: 3) {
                            ForEach(0..<10, id: \.self) { col in
                                Image(systemName: "person.fill")
                                    .font(.system(size: 9))
                                    .foregroundColor(colors[row * 10 + col])
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(Color.kenketsuDotGray.opacity(0.7))
                .frame(width: 1)
                .padding(.vertical, 4)

            VStack(alignment: .leading, spacing: 6) {
                Text(entry.next400Days <= 0 ? "400mL 今日からOK!" : "400mL あと\(entry.next400Days)日\n(\(entry.next400DateLabel)〜)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.kenketsuRose)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.kenketsuRoseSoft)
                    .cornerRadius(10)

                Text(entry.componentReady ? "成分献血 今日からOK!" : "成分献血 あと\(entry.nextComponentDays)日")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.kenketsuPlasmaDark)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.kenketsuPlasmaSoft)
                    .cornerRadius(10)

                Spacer(minLength: 2)
                Text("通算 \(entry.totalCount)回 · バッジ \(entry.badgeCount)個")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.kenketsuMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
    }
}

struct KenketsuWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    var entry: KenketsuEntry

    var body: some View {
        switch family {
        case .systemMedium:
            MediumWidgetView(entry: entry)
        default:
            SmallWidgetView(entry: entry)
        }
    }
}

@main
struct KenketsuWidget: Widget {
    let kind: String = "KenketsuWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: KenketsuProvider()) { entry in
            if #available(iOS 17.0, *) {
                KenketsuWidgetEntryView(entry: entry)
                    .containerBackground(Color.white, for: .widget)
            } else {
                KenketsuWidgetEntryView(entry: entry)
            }
        }
        .configurationDisplayName("いのちをつなぐ献血ログ")
        .description("次回献血カウントダウンと累計献血量・推定サポート人数をホーム画面に表示します。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
