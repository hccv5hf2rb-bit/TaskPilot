import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: TeaStore

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.top, 8)

                environmentCard
                    .padding(.top, 12)

                if !store.connected {
                    demoBanner
                        .padding(.top, 12)
                }

                SectionTitle(title: "一键场景", trailing: "你确认才执行")
                scenes

                SectionTitle(title: "房间设备", trailing: store.connected ? "真实控制" : "模拟控制")
                devices

                SectionTitle(title: "最近", trailing: "本周 \(weekCount) 次操作")
                recentLogs

                Color.clear.frame(height: 96)
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: 头部

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("TEA ROOM · 一盏")
                    .font(.system(size: 10))
                    .tracking(2)
                    .foregroundColor(Tea.muted)
                Text("茶 室")
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundColor(Tea.ink)
            }

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                StatusPill(connected: store.connected)

                Button {
                    Task { await store.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Tea.green)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Tea.card))
                        .overlay(Circle().stroke(Tea.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: 温湿度

    private var environmentCard: some View {
        HStack(spacing: 0) {
            envColumn(value: store.tempText, unit: "°C", label: "室温")
            divider
            envColumn(value: store.humText, unit: "%", label: "湿度")
            divider
            envColumn(value: "优", unit: "", label: "空气")
        }
        .padding(.vertical, 14)
        .teaCard()
    }

    private var divider: some View {
        Rectangle()
            .fill(Tea.line)
            .frame(width: 1, height: 36)
    }

    private func envColumn(value: String, unit: String, label: String) -> some View {
        VStack(spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(value)
                    .font(.system(size: 23, weight: .semibold, design: .serif))
                    .foregroundColor(Tea.ink)
                Text(unit)
                    .font(.system(size: 11))
                    .foregroundColor(Tea.muted)
            }
            Text(label)
                .font(.system(size: 10))
                .tracking(1)
                .foregroundColor(Tea.muted)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: 演示提示

    private var demoBanner: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "leaf")
                .font(.system(size: 12))
                .foregroundColor(Tea.green2)
            Text("现在是演示模式。去「设置」填入 HA 地址与长期令牌后，这里的开关会真实控制米家设备。")
                .font(.system(size: 11))
                .foregroundColor(Color(red: 0.55, green: 0.46, blue: 0.25))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(red: 0.985, green: 0.957, blue: 0.886))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color(red: 0.890, green: 0.824, blue: 0.675), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        )
    }

    // MARK: 场景

    private var scenes: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                  spacing: 10) {
            ForEach(SceneCatalog.all) { spec in
                SceneCard(spec: spec, active: store.state.scene == spec.key) {
                    store.applyScene(spec.key)
                }
            }
        }
    }

    // MARK: 设备

    private var devices: some View {
        VStack(spacing: 0) {
            DeviceRow(icon: "lightbulb", title: "主灯", subtitle: subMain,
                      isOn: Binding(get: { store.state.main.on },
                                    set: { store.setPower("main", $0) }),
                      sliderValue: Binding(get: { store.state.main.bri },
                                           set: { store.setBrightness("main", $0) }),
                      onEditEnd: { store.commitBrightness("main") })

            rowDivider

            DeviceRow(icon: "lamp", title: "氛围灯", subtitle: subAmb,
                      isOn: Binding(get: { store.state.amb.on },
                                    set: { store.setPower("amb", $0) }),
                      sliderValue: Binding(get: { store.state.amb.bri },
                                           set: { store.setBrightness("amb", $0) }),
                      onEditEnd: { store.commitBrightness("amb") })

            rowDivider

            DeviceRow(icon: "wind", title: "空调", subtitle: subAC,
                      isOn: Binding(get: { store.state.ac.on },
                                    set: { store.setPower("ac", $0) }),
                      sliderValue: Binding(get: { store.state.ac.temp },
                                           set: { store.setTemp($0) }),
                      range: 18...30, unit: "°", sliderLabel: "温度",
                      onEditEnd: { store.commitTemp() })

            rowDivider

            DeviceRow(icon: "fanblades", title: "新风", subtitle: subFan,
                      isOn: Binding(get: { store.state.fan.on },
                                    set: { store.setPower("fan", $0) }))

            rowDivider

            DeviceRow(icon: "cup.and.saucer", title: "煮茶器", subtitle: subKettle,
                      isOn: Binding(get: { store.state.kettle.on },
                                    set: { store.setPower("kettle", $0) }))

            rowDivider

            DeviceRow(icon: "blinds.horizontal.closed", title: "蜂巢帘", subtitle: subCurtain,
                      isOn: Binding(get: { store.state.curtain.open },
                                    set: { store.setPower("curtain", $0) }))
        }
        .padding(.horizontal, 14)
        .teaCard()
    }

    private var rowDivider: some View {
        Rectangle().fill(Tea.line.opacity(0.8)).frame(height: 1)
    }

    private var subMain: String {
        store.state.main.on ? "已开 · 亮度 \(Int(store.state.main.bri))%"
                            : "已关 · 上次 \(Int(store.state.main.bri))%"
    }
    private var subAmb: String {
        store.state.amb.on ? "已开 · 亮度 \(Int(store.state.amb.bri))%"
                           : "已关 · 上次 \(Int(store.state.amb.bri))%"
    }
    private var subAC: String {
        store.state.ac.on ? "运行中 · \(Int(store.state.ac.temp))°C"
                          : "已关 · \(Int(store.state.ac.temp))°C"
    }
    private var subFan: String { store.state.fan.on ? "低速运行中" : "已关闭" }
    private var subKettle: String { store.state.kettle.on ? "煮水中 · 恒温 95°C" : "待机" }
    private var subCurtain: String { store.state.curtain.open ? "已拉开" : "已闭合" }

    // MARK: 最近记录

    private var weekCount: Int {
        store.logs.filter { $0.t > Date().addingTimeInterval(-7 * 86400) }.count
    }

    private var recentLogs: some View {
        VStack(spacing: 0) {
            if store.logs.isEmpty {
                Text("还没有操作记录")
                    .font(.system(size: 12))
                    .foregroundColor(Tea.muted)
                    .padding(.vertical, 20)
            } else {
                let items = Array(store.logs.suffix(4).reversed())
                ForEach(items) { log in
                    LogRowView(log: log)
                    if log.id != items.last?.id {
                        Rectangle().fill(Tea.line.opacity(0.7)).frame(height: 1)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 2)
        .teaCard()
    }
}

// MARK: - 记录行

struct LogRowView: View {
    let log: LogEntry

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(log.type == "scene" ? Tea.green2 : Color(red: 0.79, green: 0.76, blue: 0.67))
                .frame(width: 6, height: 6)

            Text(text)
                .font(.system(size: 12))
                .foregroundColor(Color(red: 0.365, green: 0.388, blue: 0.341))
                .lineLimit(1)

            Spacer(minLength: 6)

            Text(log.timeText)
                .font(.system(size: 10))
                .foregroundColor(Tea.muted)
        }
        .padding(.vertical, 11)
    }

    private var text: String {
        let prefix = log.type == "scene" ? "切换场景 · " : "设备 · "
        let name = log.type == "scene" ? SceneCatalog.name(log.v) : DeviceCatalog.name(for: log.v)
        return prefix + name + (log.demo ? "（示例）" : "")
    }
}
