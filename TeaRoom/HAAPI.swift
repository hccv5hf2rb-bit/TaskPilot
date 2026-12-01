import Foundation

struct HAEntity {
    let id: String
    let state: String
    let attributes: [String: Any]
}

enum HAError: LocalizedError {
    case badURL
    case http(Int)

    var errorDescription: String? {
        switch self {
        case .badURL: return "HA 地址无效，请检查设置"
        case .http(let code): return "HA 返回状态码 \(code)"
        }
    }
}

struct HAAPI {
    let base: String
    let token: String

    init?(config: HAConfig) {
        let trimmedURL = config.url.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedToken = config.token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURL.isEmpty, !trimmedToken.isEmpty, URL(string: trimmedURL) != nil else {
            return nil
        }
        var b = trimmedURL
        while b.hasSuffix("/") { b.removeLast() }
        self.base = b
        self.token = trimmedToken
    }

    private func makeRequest(_ path: String, method: String = "GET", body: [String: Any]? = nil) -> URLRequest? {
        guard let url = URL(string: base + "/" + path) else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 20
        req.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body = body {
            req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        }
        return req
    }

    func states() async throws -> [HAEntity] {
        guard let req = makeRequest("api/states") else { throw HAError.badURL }
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw HAError.http((response as? HTTPURLResponse)?.statusCode ?? -1)
        }
        guard let list = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else {
            return []
        }
        return list.compactMap { item in
            guard let id = item["entity_id"] as? String,
                  let state = item["state"] as? String else { return nil }
            let attrs = item["attributes"] as? [String: Any] ?? [:]
            return HAEntity(id: id, state: state, attributes: attrs)
        }
    }

    @discardableResult
    func call(_ domain: String, _ service: String, _ payload: [String: Any]) async throws -> Bool {
        guard let req = makeRequest("api/services/\(domain)/\(service)", method: "POST", body: payload) else {
            throw HAError.badURL
        }
        let (_, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw HAError.http((response as? HTTPURLResponse)?.statusCode ?? -1)
        }
        return true
    }
}

/// 一次服务调用，纯值类型，便于在后台任务里安全使用
struct HACall {
    let domain: String
    let service: String
    let payload: [String: Any]
}
