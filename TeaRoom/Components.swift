import SwiftUI

// MARK: - 场景卡

struct SceneCard: View {
    let spec: SceneSpec
    let active: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Text(String(spec.name.prefix(1)))
                    .font(.system(size: 76, weight: .black, design: .serif))
                    .foregroundColor(active ? Color.white.opacity(0.06) : Tea.green.opacity(0.055))
                    .offset(x: 16, y: 38)

                VStack(alignment: .leading, spacing: 0) {
                    Spacer(minLength: 0)
                    Text(spec.name)
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                        .tracking(3)
                        .foregroundColor(active ? Color(red: 0.953, green: 0.933, blue: 0.878) : Tea.ink)
                    Text(spec.desc)
                        .font(.system(size: 10))
                        .foregroundColor(active ? Color.white.opacity(0.60) : Tea.muted)
                        .padding(.top, 6)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)

                ZStack {
                    Circle()
                        .fill(active ? Color.white.opacity(0.14) : Tea.card)
                        .frame(width: 17, height: 17)
                        .overlay(Circle().stroke(active ? Color.white.opacity(0.28) : Tea.line, lineWidth: 1))
                    if active {
                        Image(systemName: "checkmark")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(Color(red: 0.914, green: 0.878, blue: 0.792))
                    }
                }
            }
            .padding(15)
            .frame(height: 112)
            .background(
                Group {
                    if active {
                        LinearGradient(colors: [Color(red: 0.196, green: 0.310, blue: 0.239),
                                                Color(red: 0.110, green: 0.184, blue: 0.149)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    } else {
                        Tea.card
                    }
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(active ? Color.clear : Tea.line, lineWidth: 1)
            )
            .shadow(color: active ? Color.black.opacity(0.18) : Color.black.opacity(0.03),
                    radius: active ? 12 : 5, x: 0, y: active ? 8 : 3)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 设备行

struct DeviceRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let isOn: Binding<Bool>
    var sliderValue: Binding<Double>?
    var range: ClosedRange<Double>
    var unit: String
    var sliderLabel: String
    var onEditEnd: () -> Void

    init(icon: String,
         title: String,
         subtitle: String,
         isOn: Binding<Bool>,
         sliderValue: Binding<Double>? = nil,
         range: ClosedRange<Double> = 5...100,
         unit: String = "%",
         sliderLabel: String = "亮度",
         onEditEnd: @escaping () -> Void = {}) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.isOn = isOn
        self.sliderValue = sliderValue
        self.range = range
        self.unit = unit
        self.sliderLabel = sliderLabel
        self.onEditEnd = onEditEnd
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(Tea.green)
                    .frame(width: 34, height: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Tea.green.opacity(0.07))
                    )

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 13.5))
                        .foregroundColor(Tea.ink)
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundColor(Tea.muted)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                Toggle("", isOn: isOn)
                    .labelsHidden()
                    .tint(Tea.green2)
            }
            .padding(.vertical, 12)

            if isOn.wrappedValue, let value = sliderValue {
                HStack(spacing: 10) {
                    Text(sliderLabel)
                        .font(.system(size: 9.5))
                        .foregroundColor(Tea.muted)
                        .frame(width: 30, alignment: .leading)

                    Slider(value: value, in: range, step: 1, onEditingChanged: { editing in
                        if !editing { onEditEnd() }
                    })
                    .tint(Tea.green2)

                    Text(unit == "°" ? "\(Int(value.wrappedValue))°" : "\(Int(value.wrappedValue))%")
                        .font(.system(size: 10))
                        .foregroundColor(Tea.green)
                        .frame(width: 34, alignment: .trailing)
                }
                .padding(.bottom, 10)
                .padding(.leading, 46)
            }
        }
    }
}

// MARK: - 状态胶囊

struct StatusPill: View {
    let connected: Bool

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(connected ? Tea.green2 : Color(red: 0.77, green: 0.75, blue: 0.66))
                .frame(width: 6, height: 6)
                .overlay(
                    Circle()
                        .stroke(connected ? Tea.green2.opacity(0.18) : Color.clear, lineWidth: 3)
                )
            Text(connected ? "HA 已连接" : "演示模式")
                .font(.system(size: 10))
                .foregroundColor(connected ? Tea.green : Tea.muted)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule().fill(Tea.card)
        )
        .overlay(
            Capsule().stroke(connected ? Tea.green2.opacity(0.25) : Tea.line, lineWidth: 1)
        )
    }
}

// MARK: - 24 小时柱状图

struct HourChart: View {
    let counts: [Int]
    let topHour: Int

    private var maxValue: Int { max(counts.max() ?? 1, 1) }

    var body: some View {
        VStack(spacing: 6) {
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(0..<24, id: \.self) { h in
                    VStack(spacing: 3) {
                        Spacer(minLength: 0)
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(barColor(h))
                            .frame(height: barHeight(h))
                        Text(h % 3 == 0 ? "\(h)" : " ")
                            .font(.system(size: 7.5))
                            .foregroundColor(h == topHour ? Tea.green2 : Color(red: 0.66, green: 0.65, blue: 0.59))
                            .frame(height: 10)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 108)

            HStack {
                Text("0:00")
                Spacer()
                Text("6:00")
                Spacer()
                Text("12:00")
                Spacer()
                Text("18:00")
                Spacer()
                Text("23:00")
            }
            .font(.system(size: 9))
            .foregroundColor(Color(red: 0.69, green: 0.68, blue: 0.61))
        }
    }

    private func barHeight(_ h: Int) -> CGFloat {
        let c = counts[h]
        if c == 0 { return 2 }
        return CGFloat(c) / CGFloat(maxValue) * 84 + 5
    }

    private func barColor(_ h: Int) -> Color {
        if counts[h] == 0 { return Color(red: 0.86, green: 0.84, blue: 0.76) }
        return h == topHour ? Tea.green2 : Color(red: 0.60, green: 0.69, blue: 0.56)
    }
}
