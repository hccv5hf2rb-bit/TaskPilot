import Foundation

// MARK: - 配置

struct HAConfig: Codable {
    var url: String = ""
    var token: String = ""
    var tempEntity: String = "sensor.tea_temperature"
    var humEntity: String = "sensor.tea_humidity"
    var map: [String: String] = [
        "main": "light.tea_main",
        "amb": "light.tea_ambient",
        "ac": "climate.tea_ac",
        "fan": "switch.tea_fresh_air",
        "kettle": "switch.tea_kettle",
        "curtain": "cover.tea_blind"
    ]

    static func `default`() -> HAConfig { HAConfig() }
}

// MARK: - 设备状态

struct LightState: Codable {
    var on: Bool = false
    var bri: Double = 80
}

struct ACState: Codable {
    var on: Bool = false
    var temp: Double = 24
}

struct SwitchState: Codable {
    var on: Bool = false
}

struct CoverState: Codable {
    var open: Bool = false
}

struct TeaState: Codable {
    var scene: String = "guest"
    var main: LightState = LightState()
    var amb: LightState = LightState()
    var ac: ACState = ACState()
    var fan: SwitchState = SwitchState()
    var kettle: SwitchState = SwitchState()
    var curtain: CoverState = CoverState()
}

// MARK: - 记录

struct LogEntry: Codable, Identifiable {
    var id: UUID = UUID()
    var t: Date = Date()
    var type: String = "scene"     // scene / device
    var v: String = ""
    var demo: Bool = false

    var timeText: String { Fmt.short.string(from: t) }
}

enum Fmt {
    static let short: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M/d HH:mm"
        return f
    }()
    static let hour: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "HH:mm"
        return f
    }()
}

// MARK: - 设备清单

struct DeviceSpec: Identifiable {
    let id: String
    let name: String
    let icon: String
    let domain: String
    let sub: String
}

enum DeviceCatalog {
    static let all: [DeviceSpec] = [
        DeviceSpec(id: "main", name: "主灯", icon: "lightbulb", domain: "light", sub: "茶台上方 · 可调亮度"),
        DeviceSpec(id: "amb", name: "氛围灯", icon: "lamp", domain: "light", sub: "发光踢脚线 / 背景灯带"),
        DeviceSpec(id: "ac", name: "空调", icon: "wind", domain: "climate", sub: "制冷 · 静音风"),
        DeviceSpec(id: "fan", name: "新风", icon: "fanblades", domain: "switch", sub: "24 小时低速运行"),
        DeviceSpec(id: "kettle", name: "煮茶器", icon: "cup.and.saucer", domain: "switch", sub: "恒温 95°C"),
        DeviceSpec(id: "curtain", name: "蜂巢帘", icon: "blinds.horizontal.closed", domain: "cover", sub: "日 / 夜帘")
    ]

    static func name(for key: String) -> String {
        all.first(where: { $0.id == key })?.name ?? key
    }
}

// MARK: - 场景

struct SceneSpec: Identifiable {
    var id: String { key }
    let key: String
    let name: String
    let desc: String
    let main: LightState
    let amb: LightState
    let ac: ACState
    let fan: Bool
    let kettle: Bool
    let curtainOpen: Bool
}

enum SceneCatalog {
    static let all: [SceneSpec] = [
        SceneSpec(key: "guest", name: "待客", desc: "全亮 · 24°C · 煮水",
                  main: LightState(on: true, bri: 85),
                  amb: LightState(on: true, bri: 45),
                  ac: ACState(on: true, temp: 24),
                  fan: true, kettle: true, curtainOpen: true),

        SceneSpec(key: "calm", name: "静心", desc: "暖光 · 26°C · 只留水声",
                  main: LightState(on: true, bri: 55),
                  amb: LightState(on: true, bri: 25),
                  ac: ACState(on: true, temp: 26),
                  fan: true, kettle: false, curtainOpen: true),

        SceneSpec(key: "night", name: "夜茶", desc: "微光 · 27°C · 煮水 90°C",
                  main: LightState(on: true, bri: 30),
                  amb: LightState(on: true, bri: 18),
                  ac: ACState(on: true, temp: 27),
                  fan: false, kettle: true, curtainOpen: false),

        SceneSpec(key: "leave", name: "离场", desc: "全关 · 关帘 · 断加热",
                  main: LightState(on: false, bri: 30),
                  amb: LightState(on: false, bri: 18),
                  ac: ACState(on: false, temp: 26),
                  fan: false, kettle: false, curtainOpen: false)
    ]

    static func spec(_ key: String) -> SceneSpec? { all.first(where: { $0.key == key }) }
    static func name(_ key: String) -> String { spec(key)?.name ?? key }
}
