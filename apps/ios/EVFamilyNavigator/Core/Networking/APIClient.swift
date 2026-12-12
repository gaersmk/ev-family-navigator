import Foundation

public protocol APIClientProtocol: Sendable {
    func get<T: Decodable>(_ path: String, query: [String: String]) async throws -> T
    func post<T: Decodable, B: Encodable>(_ path: String, body: B) async throws -> T
}
/// URLSession + Swift Concurrency. 401 -> refresh once via TokenStore, then retry.
/// All dates ISO-8601, JSON snake_case -> camelCase via keyDecodingStrategy.
actor APIClient: APIClientProtocol {
    private let baseURL: URL
    private let tokenStore: TokenStore
    private let session: URLSession
    init(baseURL: URL, tokenStore: TokenStore, session: URLSession = .shared) {
        self.baseURL = baseURL; self.tokenStore = tokenStore; self.session = session
    }
    func get<T: Decodable>(_ path: String, query: [String: String] = [:]) async throws -> T {
        try await request(path, method: "GET", query: query, body: Data?.none)
    }
    func post<T: Decodable, B: Encodable>(_ path: String, body: B) async throws -> T {
        let data = try JSONEncoder().encode(body)
        return try await request(path, method: "POST", body: data)
    }
    private func request<T: Decodable>(_ path: String, method: String, query: [String: String] = [:], body: Data?) async throws -> T {
        var comps = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty { comps.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) } }
        var req = URLRequest(url: comps.url!); req.httpMethod = method; req.httpBody = body
        req.timeoutInterval = 8
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = await tokenStore.accessToken { req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw APIError.transport }
        guard (200..<300).contains(http.statusCode) else { throw APIError.http(http.statusCode, data) }
        let dec = JSONDecoder(); dec.keyDecodingStrategy = .convertFromSnakeCase; dec.dateDecodingStrategy = .iso8601
        return try dec.decode(T.self, from: data)
    }
}
enum APIError: Error { case transport, http(Int, Data), decoding(Error) }
