import Foundation
import Combine

final class TeaStore: ObservableObject {

    @Published var state: TeaState
    @Published var config: HAConfig
    @Published var logs: [LogEntry]
    @Published var accepted: [String]
    @Published var tempText: String = "—"
    @Published var humText: String = "—"
    @Published var connected: Bool = false
    @Published var busy: Bool = false
    @Published var lastError: String?

    private let kState = "tea.state.v1"
    private let kConfig = "tea.config.v1"
    private let kLogs = "tea.logs.v1"
    private let kAccepted = "tea.accepted.v1"

    init() {
        let d = UserDefaults.standard
        state = TeaStore.decode(TeaState.self, d.data(forKey: kState)) ?? TeaState()
        config = TeaStore.decode(HAConfig.self, d.data(forKey: kConfig)) ?? HAConfig()
        logs = TeaStore.decode([LogEntry].self, d.data(forKey: kLogs)) ?? []
        accepted = TeaStore.decode([String].self, d.data(forKey: kAccepted)) ?? []
        if logs.isEmpty { logs = TeaStore.seedLogs() }
        save()
    }

    // MARK: 持久化

    func save() {
        let d = UserDefaults.standard
        d.set(try? JSONEncoder().encode(state), forKey: kState)
        d.set(try? JSONEncoder().encode(config), forKey: kConfig)
        d.set(try? JSONEncoder().encode(logs), forKey: kLogs)
        d.set(try? JSONEncoder().encode(accepted), forKey: kAccepted)
    }

    private static func decode<T: Decodable>(_ type: T.Type, _ data: Data?) -> T? {
        guard let data = data else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private static func seedLogs() -> [LogEntry] {
        let plan: [(String, Int, Int)] = [
            ("night", 21, 18), ("night", 21, 40), ("night", 20, 52),
            ("guest", 15, 10), ("guest", 15, 5), ("calm", 10, 20),
            ("calm", 9, 48), ("night", 22, 6), ("guest", 16, 2),
            ("night", 21, 25), ("calm", 14, 30), ("guest", 14, 55)
        ]
        var out: [LogEntry] = []
        let cal = Calendar.current
        for (i, p) in plan.enumerated() {
            var comps = cal.dateComponents([.year, .month, .day], from: Date())
            comps.day = (comps.day ?? 1) - (i / 2 + 1)
            comps.hour = p.1
            comps.minute = p.2
            if let date = cal.date(from: comps) {
                out.append(LogEntry(t: date, type: "scene", v: p.0, demo: true))
            }
        }
        return out.sorted { $0.t < $1.t }
    }

    // MARK: 配置

    func updateConfig(_ newConfig: HAConfig) {
        config = newConfig
        save()
    }

    func eid(_ key: String) -> String {
        config.map[key] ?? ""
    }

    // MARK: 与 HA 同步

    func refresh() async {
        guard let api = HAAPI(config: config) else {
            await MainActor.run { self.connected = false }
            return
        }
        await MainActor.run { self.busy = true; self.lastError = nil }
        do {
            let list = try await api.states()
            await MainActor.run {
                self.apply(list)
                self.connected = true
                self.busy = false
                self.save()
            }
        } catch {
            await MainActor.run {
                self.connected = false
                self.busy = false
                self.lastError = error.localizedDescription
            }
        }
    }

    func testConnection() async -> Bool {
        await refresh()
        return connected
    }

    private func apply(_ list: [HAEntity]) {
        for e in list {
            if e.id == eid("main") {
                state.main.on = (e.state == "on")
                if let b = (e.attributes["brightness"] as? NSNumber)?.doubleValue {
                    state.main.bri = (b / 2.55).rounded()
                }
            } else if e.id == eid("amb") {
                state.amb.on = (e.state == "on")
                if let b = (e.attributes["brightness"] as? NSNumber)?.doubleValue {
                    state.amb.bri = (b / 2.55).rounded()
                }
            } else if e.id == eid("ac") {
                state.ac.on = (e.state != "off" && e.state != "unavailable")
                if let t = (e.attributes["temperature"] as? NSNumber)?.doubleValue {
                    state.ac.temp = t.rounded()
                }
            } else if e.id == eid("fan") {
                state.fan.on = (e.state == "on")
            } else if e.id == eid("kettle") {
                state.kettle.on = (e.state == "on")
            } else if e.id == eid("curtain") {
                state.curtain.open = (e.state != "closed")
            } else if e.id == config.tempEntity {
                tempText = shortNumber(e.state)
            } else if e.id == config.humEntity {
                humText = shortNumber(e.state)
            }
        }
    }

    private func shortNumber(_ s: String) -> String {
        guard let d = Double(s) else { return s }
        return String(format: "%.1f", d)
    }

    // MARK: 网络下发

    private func send(_ calls: [HACall]) {
        guard !calls.isEmpty, let api = HAAPI(config: config) else { return }
        Task {
            for c in calls {
                try? await api.call(c.domain, c.service, c.payload)
            }
        }
    }

    // MARK: 设备操作

    func setPower(_ key: String, _ on: Bool) {
        var calls: [HACall] = []
        switch key {
        case "main", "amb":
            let bri = Int((key == "main" ? state.main.bri : state.amb.bri))
            if key == "main" { state.main.on = on } else { state.amb.on = on }
            calls = [HACall(domain: "light",
                            service: on ? "turn_on" : "turn_off",
                            payload: on ? ["entity_id": eid(key), "brightness_pct": bri]
                                        : ["entity_id": eid(key)])]
        case "ac":
            state.ac.on = on
            calls = [HACall(domain: "climate",
                            service: on ? "set_temperature" : "turn_off",
                            payload: on ? ["entity_id": eid(key), "temperature": Int(state.ac.temp)]
                                        : ["entity_id": eid(key)])]
        case "fan":
            state.fan.on = on
            calls = [HACall(domain: "switch", service: on ? "turn_on" : "turn_off",
                            payload: ["entity_id": eid(key)])]
        case "kettle":
            state.kettle.on = on
            calls = [HACall(domain: "switch", service: on ? "turn_on" : "turn_off",
                            payload: ["entity_id": eid(key)])]
        case "curtain":
            state.curtain.open = on
            calls = [HACall(domain: "cover", service: on ? "open_cover" : "close_cover",
                            payload: ["entity_id": eid(key)])]
        default:
            break
        }
        state.scene = "custom"
        addLog("device", key)
        send(calls)
    }

    func setBrightness(_ key: String, _ value: Double) {
        if key == "main" { state.main.bri = value } else { state.amb.bri = value }
        state.scene = "custom"
        save()
    }

    func commitBrightness(_ key: String) {
        let bri = Int(key == "main" ? state.main.bri : state.amb.bri)
        let on = key == "main" ? state.main.on : state.amb.on
        guard on else { return }
        send([HACall(domain: "light", service: "turn_on",
                     payload: ["entity_id": eid(key), "brightness_pct": bri])])
    }

    func setTemp(_ value: Double) {
        state.ac.temp = value
        state.scene = "custom"
        save()
    }

    func commitTemp() {
        guard state.ac.on else { return }
        send([HACall(domain: "climate", service: "set_temperature",
                     payload: ["entity_id": eid("ac"), "temperature": Int(state.ac.temp)])])
    }

    // MARK: 场景

    func applyScene(_ key: String) {
        guard let s = SceneCatalog.spec(key) else { return }
        state.scene = key
        state.main = s.main
        state.amb = s.amb
        state.ac = s.ac
        state.fan.on = s.fan
        state.kettle.on = s.kettle
        state.curtain.open = s.curtainOpen
        addLog("scene", key)
        save()

        let mainID = eid("main"), ambID = eid("amb"), acID = eid("ac")
        let fanID = eid("fan"), kettleID = eid("kettle"), curtainID = eid("curtain")

        var calls: [HACall] = [
            HACall(domain: "light", service: s.main.on ? "turn_on" : "turn_off",
                   payload: s.main.on
                            ? ["entity_id": mainID, "brightness_pct": Int(s.main.bri)]
                            : ["entity_id": mainID]),
            HACall(domain: "light", service: s.amb.on ? "turn_on" : "turn_off",
                   payload: s.amb.on
                            ? ["entity_id": ambID, "brightness_pct": Int(s.amb.bri)]
                            : ["entity_id": ambID]),
            HACall(domain: "climate", service: s.ac.on ? "set_temperature" : "turn_off",
                   payload: s.ac.on
                            ? ["entity_id": acID, "temperature": Int(s.ac.temp)]
                            : ["entity_id": acID]),
            HACall(domain: "switch", service: s.fan ? "turn_on" : "turn_off",
                   payload: ["entity_id": fanID]),
            HACall(domain: "switch", service: s.kettle ? "turn_on" : "turn_off",
                   payload: ["entity_id": kettleID]),
            HACall(domain: "cover", service: s.curtainOpen ? "open_cover" : "close_cover",
                   payload: ["entity_id": curtainID])
        ]
        calls.removeAll { ($0.payload["entity_id"] as? String ?? "").isEmpty }
        send(calls)
    }

    // MARK: 记录

    func addLog(_ type: String, _ value: String) {
        logs.append(LogEntry(t: Date(), type: type, v: value, demo: false))
        if logs.count > 800 { logs.removeFirst(logs.count - 800) }
        save()
    }

    func clearLogs() {
        logs = []
        save()
    }

    func accept(sceneKey: String, hour: Int) {
        let token = "\(sceneKey)-\(hour)"
        if !accepted.contains(token) {
            accepted.append(token)
            save()
        }
    }

    func isAccepted(sceneKey: String, hour: Int) -> Bool {
        accepted.contains("\(sceneKey)-\(hour)")
    }

    // MARK: 生成自动化 YAML

    func automationYAML(sceneKey: String, hour: Int) -> String {
        guard let s = SceneCatalog.spec(sceneKey) else { return "" }
        let mainID = eid("main"), ambID = eid("amb"), acID = eid("ac")
        let fanID = eid("fan"), kettleID = eid("kettle"), curtainID = eid("curtain")

        var lines: [String] = []
        lines.append("alias: 茶室 · \(s.name)自动")
        lines.append("description: 依据近 7 天 \(String(format: "%02d", hour)):00 前后的高频操作生成")
        lines.append("mode: single")
        lines.append("trigger:")
        lines.append("  - platform: time")
        lines.append("    at: \"\(String(format: "%02d", hour)):00:00\"")
        lines.append("condition:")
        lines.append("  # 可选：只在有人时执行，没有传感器就删掉这两行")
        lines.append("  - condition: state")
        lines.append("    entity_id: binary_sensor.tea_presence")
        lines.append("    state: \"on\"")
        lines.append("action:")

        if s.main.on {
            lines.append("  - service: light.turn_on")
            lines.append("    target: {entity_id: \(mainID)}")
            lines.append("    data: {brightness_pct: \(Int(s.main.bri))}")
        } else {
            lines.append("  - service: light.turn_off")
            lines.append("    target: {entity_id: \(mainID)}")
        }

        if s.amb.on {
            lines.append("  - service: light.turn_on")
            lines.append("    target: {entity_id: \(ambID)}")
            lines.append("    data: {brightness_pct: \(Int(s.amb.bri))}")
        } else {
            lines.append("  - service: light.turn_off")
            lines.append("    target: {entity_id: \(ambID)}")
        }

        if s.ac.on {
            lines.append("  - service: climate.set_temperature")
            lines.append("    target: {entity_id: \(acID)}")
            lines.append("    data: {temperature: \(Int(s.ac.temp))}")
        } else {
            lines.append("  - service: climate.turn_off")
            lines.append("    target: {entity_id: \(acID)}")
        }

        lines.append("  - service: switch.\(s.fan ? "turn_on" : "turn_off")")
        lines.append("    target: {entity_id: \(fanID)}")
        lines.append("  - service: switch.\(s.kettle ? "turn_on" : "turn_off")")
        lines.append("    target: {entity_id: \(kettleID)}")
        lines.append("  - service: cover.\(s.curtainOpen ? "open_cover" : "close_cover")")
        lines.append("    target: {entity_id: \(curtainID)}")

        return lines.joined(separator: "\n")
    }
}
