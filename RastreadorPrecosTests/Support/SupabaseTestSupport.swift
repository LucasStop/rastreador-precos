import Foundation
@testable import RastreadorPrecos
import Supabase
import Testing

private final class ContractBundleToken {}

final class InMemoryAuthStorage: AuthLocalStorage, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String: Data] = [:]

    func store(key: String, value: Data) throws {
        lock.withLock { storage[key] = value }
    }

    func retrieve(key: String) throws -> Data? {
        lock.withLock { storage[key] }
    }

    func remove(key: String) throws {
        lock.withLock { _ = storage.removeValue(forKey: key) }
    }
}

struct StubAuthService: AuthServicing {
    let userID: Result<UUID, RepositoryError>

    func currentUserID() async throws -> UUID {
        try userID.get()
    }

    func signIn(email: String, password: String) async throws -> UUID {
        try userID.get()
    }

    func signOut() async throws {}
}

struct CapturedRequest: Sendable {
    let method: String
    let path: String
    let queryItems: [URLQueryItem]
    let headers: [String: String]
    let body: Data?

    func headerValue(for name: String) -> String? {
        headers.first { $0.key.caseInsensitiveCompare(name) == .orderedSame }?.value
    }
}

final class RequestRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var requests: [CapturedRequest] = []

    func record(_ request: CapturedRequest) {
        lock.withLock { requests.append(request) }
    }

    var all: [CapturedRequest] {
        lock.withLock { requests }
    }
}

final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    typealias Handler = @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)

    private static let lock = NSLock()
    nonisolated(unsafe) private static var handlers: [String: Handler] = [:]

    static func register(host: String, handler: @escaping Handler) {
        lock.withLock { handlers[host] = handler }
    }

    static func unregister(host: String) {
        lock.withLock { _ = handlers.removeValue(forKey: host) }
    }

    override static func canInit(with request: URLRequest) -> Bool {
        true
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let host = request.url?.host,
              let handler = Self.lock.withLock({ Self.handlers[host] }) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

struct StubEnvironment {
    let host: String
    let repository: SupabaseProductRepository
    let authService: SupabaseAuthService
    let recorder: RequestRecorder

    func tearDown() {
        StubURLProtocol.unregister(host: host)
    }

    static func make(
        statusCode: Int = 200,
        responseData: Data,
        userID: UUID? = UUID(uuidString: "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa")
    ) throws -> StubEnvironment {
        let host = "stub-\(UUID().uuidString.lowercased()).supabase.co"
        let baseURL = try #require(URL(string: "https://\(host)"))
        let recorder = RequestRecorder()

        StubURLProtocol.register(host: host) { request in
            let components = request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }
            recorder.record(
                CapturedRequest(
                    method: request.httpMethod ?? "GET",
                    path: components?.path ?? "",
                    queryItems: components?.queryItems ?? [],
                    headers: request.allHTTPHeaderFields ?? [:],
                    body: readRequestBody(request)
                )
            )
            let responseURL = request.url ?? baseURL
            guard let response = HTTPURLResponse(
                url: responseURL,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            ) else {
                throw URLError(.badServerResponse)
            }
            return (response, responseData)
        }

        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: sessionConfig)

        let appConfig = AppConfiguration(supabaseURL: baseURL, supabaseAnonKey: "stub-anon-key")
        let client = SupabaseClientFactory.makeClient(
            configuration: appConfig,
            session: session,
            authStorage: InMemoryAuthStorage(),
            autoRefreshToken: false
        )

        let stubAuth: StubAuthService
        if let userID {
            stubAuth = StubAuthService(userID: .success(userID))
        } else {
            stubAuth = StubAuthService(userID: .failure(.unauthenticated))
        }

        return StubEnvironment(
            host: host,
            repository: SupabaseProductRepository(client: client, auth: stubAuth),
            authService: SupabaseAuthService(client: client),
            recorder: recorder
        )
    }
}

func loadFixture(_ name: String) throws -> Data {
    let bundle = Bundle(for: ContractBundleToken.self)
    let url = bundle.url(forResource: name, withExtension: "json", subdirectory: "Fixtures")
        ?? bundle.url(forResource: name, withExtension: "json")
    let fixtureURL = try #require(url, "Missing fixture \(name).json")
    return try Data(contentsOf: fixtureURL)
}

private func readRequestBody(_ request: URLRequest) -> Data? {
    if let body = request.httpBody {
        return body
    }
    guard let stream = request.httpBodyStream else {
        return nil
    }
    stream.open()
    defer { stream.close() }

    var data = Data()
    var buffer = [UInt8](repeating: 0, count: 4096)
    while stream.hasBytesAvailable {
        let count = stream.read(&buffer, maxLength: buffer.count)
        if count > 0 {
            data.append(buffer, count: count)
        } else {
            break
        }
    }
    return data.isEmpty ? nil : data
}
