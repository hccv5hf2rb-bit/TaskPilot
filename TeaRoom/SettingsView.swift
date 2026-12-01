import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject var store: TeaStore

    @State private var url = ""
    @State private var token = ""
    @State private var tempEntity = ""
    @State private var humEntity = ""
    @State private var map: [String: String] = [:]
    @State private var message = ""
    @State private var testing = false
    @State private var loaded = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("设 置")
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundColor(Tea.ink)
                    .padding(.top, 8)

                SectionTitle(title: "连接 Home Assistant", trailing: store.connected ? "已配置" : "未配置")

                VStack(alignment: .leading, spacing: 12) {
                    fieldBox(label: "HA 访问地址",
                             placeholder: "http://192.168.1.20:8123",
                             text: $url,
                             keyboard: .URL)
                    fieldBox(label: "长期访问令牌",
                             placeholder: "eyJ0eXAiOiJKV1Qi...",
                             text: $token,
                             keyboard: .default)
                    Text("令牌在 HA「用户资料 → 安全 → 长期访问令牌」创建。建议单独建一个只给茶室用的用户。")
                        .font(.system(size: 10))
                        .foregroundColor(Tea.muted)
                        .lineSpacing(3)

                    fieldBox(label: "温度实体（可选）",
                             placeholder: "sensor.tea_temperature",
                             text: $tempEntity,
                             keyboard: .default)
                    fieldBox(label: "湿度实体（可选）",
                             placeholder: "sensor.tea_humidity",
                             text: $humEntity,
                             keyboard: .default)
                }
                .padding(14)
                .teaCard()

                SectionTitle(title: "实体对应", trailing: "改成你的设备 ID")
                VStack(spacing: 0) {
                    ForEach(DeviceCatalog.all.indices, id: \.self) { index in
                        let dev = DeviceCatalog.all[index]
                        HStack(spacing: 10) {
                            Text(dev.name)
                                .font(.system(size: 12))
                                .foregroundColor(Color(red: 0.365, green: 0.388, blue: 0.341))
                                .frame(width: 64, alignment: .leading)
                            TextField(defaultEntity(dev), text: bindingFor(dev))
                                .font(.system(size: 11))
                                .foregroundColor(Tea.ink)
                                .textInputAutocapitalization(.never)
                                .disableAutocorrection(true)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(Color(red: 0.984, green: 0.973, blue: 0.937))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .stroke(Tea.line, lineWidth: 1)
                                )
                        }
                        .padding(.vertical, 10)
                        if index < DeviceCatalog.all.count - 1 {
                            Rectangle().fill(Tea.line.opacity(0.8)).frame(height: 1)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .teaCard()

                HStack(spacing: 10) {
                    Button {
                        saveAndTest()
                    } label: {
                        HStack(spacing: 6) {
                            if testing {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(Color(red: 0.973, green: 0.957, blue: 0.914))
                                    .scaleEffect(0.7)
                            }
                            Text(testing ? "测试中…" : "保存并测试")
                                .font(.system(size: 13.5))
                                .foregroundColor(Color(red: 0.973, green: 0.957, blue: 0.914))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Capsule().fill(Tea.green))
                    }
                    .buttonStyle(.plain)
                    .disabled(testing)

                    Button {
                        Task { await store.refresh() }
                    } label: {
                        Text("同步状态")
                            .font(.system(size: 13.5))
                            .foregroundColor(Tea.green)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(Capsule().stroke(Tea.green.opacity(0.3), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 14)

                if !message.isEmpty {
                    Text(message)
                        .font(.system(size: 11))
                        .foregroundColor(message.contains("成功") ? Tea.green2 : Color(red: 0.65, green: 0.32, blue: 0.24))
                        .padding(.top, 10)
                }

                SectionTitle(title: "数据与隐私", trailing: "只存本机")
                VStack(spacing: 0) {
                    HStack {
                        Text("操作记录")
                            .font(.system(size: 12))
                        Spacer()
                        Text("\(store.logs.count) 条")
                            .font(.system(size: 10))
                            .foregroundColor(Tea.muted)
                    }
                    .padding(.vertical, 12)

                    Rectangle().fill(Tea.line.opacity(0.8)).frame(height: 1)

                    HStack {
                        Text("清空习惯记录")
                            .font(.system(size: 12))
                        Spacer()
                        Button {
                            store.clearLogs()
                        } label: {
                            Text("清空")
                                .font(.system(size: 11))
                                .foregroundColor(Tea.green)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Capsule().stroke(Tea.green.opacity(0.25), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 12)
                }
                .padding(.horizontal, 14)
                .teaCard()

                SectionTitle(title: "关于", trailing: "v1.0")
                VStack(alignment: .leading, spacing: 8) {
                    Text("茶室控制台 · SwiftUI 单页 App")
                        .font(.system(size: 12))
                        .foregroundColor(Tea.ink)
                    Text("通过 Home Assistant 的 REST API 控制米家设备，习惯记录保存在设备本地。需与 HA 在同一网络，或通过 Tailscale 等内网穿透访问。")
                        .font(.system(size: 10.5))
                        .foregroundColor(Tea.muted)
                        .lineSpacing(4)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .teaCard()

                Color.clear.frame(height: 96)
            }
            .padding(.horizontal, 16)
        }
        .onAppear(perform: loadIfNeeded)
    }

    // MARK: 表单

    private func fieldBox(label: String, placeholder: String, text: Binding<String>, keyboard: UIKeyboardType) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 10.5))
                .foregroundColor(Tea.muted)
            TextField(placeholder, text: text)
                .font(.system(size: 12))
                .foregroundColor(Tea.ink)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .padding(.horizontal, 11)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(red: 0.984, green: 0.973, blue: 0.937))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Tea.line, lineWidth: 1)
                )
        }
    }

    private func bindingFor(_ dev: DeviceSpec) -> Binding<String> {
        Binding(get: { map[dev.id] ?? "" },
                set: { map[dev.id] = $0 })
    }

    private func defaultEntity(_ dev: DeviceSpec) -> String {
        store.config.map[dev.id] ?? ""
    }

    private func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true
        url = store.config.url
        token = store.config.token
        tempEntity = store.config.tempEntity
        humEntity = store.config.humEntity
        map = store.config.map
    }

    private func saveAndTest() {
        let cfg = HAConfig(url: url, token: token, tempEntity: tempEntity, humEntity: humEntity, map: map)
        store.updateConfig(cfg)
        testing = true
        message = "正在测试连接…"
        Task {
            let ok = await store.testConnection()
            await MainActor.run {
                testing = false
                message = ok ? "连接成功" : (store.lastError ?? "连接失败，请检查地址与令牌")
            }
        }
    }
}
