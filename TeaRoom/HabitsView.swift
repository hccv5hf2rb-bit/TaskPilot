import SwiftUI
import UIKit

struct HabitsView: View {
    @EnvironmentObject var store: TeaStore

    @State private var showSheet = false
    @State private var yaml = ""
    @State private var ignoredKey = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("习 惯")
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundColor(Tea.ink)
                    .padding(.top, 8)
                Text("记录 → 建议 → 你确认，才变成自动化")
                    .font(.system(size: 11))
                    .foregroundColor(Tea.muted)
                    .padding(.top, 4)

                kpiCard.padding(.top, 16)

                SectionTitle(title: "使用时段", trailing: "近 7 天")
                chartCard

                SectionTitle(title: "给你的建议", trailing: "你确认后才执行")
                adviceArea

                SectionTitle(title: "最近的操作", trailing: "\(store.logs.count) 条")
                logsCard

                Text("学习方式：记录操作时段 → 找出高频规律 → 推送建议 → 你确认后才写入自动化，不猜、不擅自执行。所有记录只存在这台设备里。")
                    .font(.system(size: 10.5))
                    .foregroundColor(Color(red: 0.655, green: 0.643, blue: 0.573))
                    .lineSpacing(4)
                    .padding(.top, 14)

                Color.clear.frame(height: 96)
            }
            .padding(.horizontal, 16)
        }
        .sheet(isPresented: $showSheet) {
            YamlSheet(text: yaml)
        }
    }

    // MARK: 统计

    private var weekLogs: [LogEntry] {
        store.logs.filter { $0.t > Date().addingTimeInterval(-7 * 86400) }
    }

    private var counts: [Int] {
        var c = [Int](repeating: 0, count: 24)
        for l in weekLogs {
            let h = Calendar.current.component(.hour, from: l.t)
            if h >= 0 && h < 24 { c[h] += 1 }
        }
        return c
    }

    private var topHour: Int {
        var best = 0
        var bestCount = -1
        for (h, c) in counts.enumerated() where c > bestCount {
            best = h
            bestCount = c
        }
        return best
    }

    private var topScene: (key: String, count: Int) {
        var m: [String: Int] = [:]
        for l in weekLogs where l.type == "scene" {
            m[l.v, default: 0] += 1
        }
        guard let best = m.max(by: { $0.value < $1.value }) else { return ("guest", 0) }
        return (best.key, best.value)
    }

    private var adviceText: String {
        "近 7 天你在 \(String(format: "%02d", topHour)):00 前后操作最多，「\(SceneCatalog.name(topScene.key))」用得最勤（\(topScene.count) 次）。建议这个时间自动进入该场景，若 20 分钟内无人动作就保持原状。"
    }

    private var adviceToken: String { "\(topScene.key)-\(topHour)" }

    // MARK: 卡片

    private var kpiCard: some View {
        HStack(spacing: 0) {
            kpi(value: "\(weekLogs.count)", unit: " 次", label: "本周操作")
            Rectangle().fill(Tea.line).frame(width: 1, height: 32)
            kpi(value: "\(topScene.count)", unit: " 次", label: "最常用「\(SceneCatalog.name(topScene.key))」")
            Rectangle().fill(Tea.line).frame(width: 1, height: 32)
            kpi(value: String(format: "%02d:00", topHour), unit: "", label: "高频时段")
        }
        .padding(.vertical, 16)
        .teaCard()
    }

    private func kpi(value: String, unit: String, label: String) -> some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(value)
                    .font(.system(size: 22, weight: .semibold, design: .serif))
                    .foregroundColor(Tea.ink)
                Text(unit)
                    .font(.system(size: 10))
                    .foregroundColor(Tea.muted)
            }
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(Tea.muted)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private var chartCard: some View {
        HourChart(counts: counts, topHour: topHour)
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 10)
            .teaCard()
    }

    @ViewBuilder
    private var adviceArea: some View {
        if weekLogs.count >= 4 && ignoredKey != adviceToken {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "leaf")
                        .font(.system(size: 12))
                        .foregroundColor(Color(red: 0.914, green: 0.878, blue: 0.792).opacity(0.8))
                    Text("习惯观察")
                        .font(.system(size: 11))
                        .tracking(1.5)
                        .foregroundColor(Color.white.opacity(0.6))
                }

                Text(adviceText)
                    .font(.system(size: 14))
                    .foregroundColor(Color(red: 0.949, green: 0.925, blue: 0.863))
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 9)

                HStack(spacing: 9) {
                    Button {
                        store.accept(sceneKey: topScene.key, hour: topHour)
                        yaml = store.automationYAML(sceneKey: topScene.key, hour: topHour)
                        showSheet = true
                    } label: {
                        Text(store.isAccepted(sceneKey: topScene.key, hour: topHour) ? "再次查看 YAML" : "采纳为自动化")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Color(red: 0.133, green: 0.208, blue: 0.169))
                            .padding(.horizontal, 16)
                            .frame(height: 36)
                            .background(Capsule().fill(Color(red: 0.937, green: 0.898, blue: 0.808)))
                    }
                    .buttonStyle(.plain)

                    Button {
                        ignoredKey = adviceToken
                    } label: {
                        Text("先不用")
                            .font(.system(size: 12))
                            .foregroundColor(Color(red: 0.863, green: 0.827, blue: 0.733))
                            .padding(.horizontal, 16)
                            .frame(height: 36)
                            .background(Capsule().stroke(Color.white.opacity(0.3), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 13)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(colors: [Color(red: 0.200, green: 0.314, blue: 0.247),
                                        Color(red: 0.129, green: 0.216, blue: 0.173)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: Color.black.opacity(0.16), radius: 12, x: 0, y: 8)
        } else if weekLogs.count >= 4 {
            Text("这条建议先放一边。用几天再来看。")
                .font(.system(size: 12))
                .foregroundColor(Tea.muted)
                .padding(.vertical, 16)
        } else {
            Text("用几天之后，这里会给出你的规律")
                .font(.system(size: 12))
                .foregroundColor(Tea.muted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 26)
                .teaCard()
        }
    }

    private var logsCard: some View {
        VStack(spacing: 0) {
            let items = Array(store.logs.suffix(8).reversed())
            ForEach(items) { log in
                LogRowView(log: log)
                if log.id != items.last?.id {
                    Rectangle().fill(Tea.line.opacity(0.7)).frame(height: 1)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 2)
        .teaCard()
    }
}

// MARK: - YAML 面板

struct YamlSheet: View {
    let text: String
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("把下面这段贴进 HA 的 automations.yaml（或 设置 → 自动化 → 新建 → 编辑 YAML），重载后生效。")
                        .font(.system(size: 11))
                        .foregroundColor(Tea.muted)
                        .lineSpacing(3)

                    Text(text)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(Color(red: 0.914, green: 0.878, blue: 0.776))
                        .textSelection(.enabled)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(red: 0.129, green: 0.208, blue: 0.169))
                        )

                    Text("YAML 里的实体 ID 来自你的设置，可直接改。")
                        .font(.system(size: 10))
                        .foregroundColor(Tea.muted)
                }
                .padding(16)
            }
            .background(Tea.bg)
            .navigationTitle("生成的自动化")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismiss() }
                        .foregroundColor(Tea.green)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        UIPasteboard.general.string = text
                        copied = true
                    } label: {
                        Text(copied ? "已复制" : "复制")
                            .foregroundColor(Tea.green)
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
