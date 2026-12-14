import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Protocol abstracting HTTP request execution so callers and tests can inject
/// custom transports cleanly on both macOS and Linux.
public protocol AutotouchTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

/// A transport backed by an injectable async closure.
public struct ClosureTransport: AutotouchTransport {
    private let handler: @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)

    public init(_ handler: @escaping @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)) {
        self.handler = handler
    }

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        try await handler(request)
    }
}

#if canImport(FoundationNetworking)
private final class DataTaskBox: @unchecked Sendable {
    private let lock = NSLock()
    private var task: URLSessionDataTask?
    private var cancelled = false

    func set(_ task: URLSessionDataTask) {
        lock.lock()
        defer { lock.unlock() }
        self.task = task
        if cancelled {
            task.cancel()
        }
    }

    func cancel() {
        lock.lock()
        defer { lock.unlock() }
        cancelled = true
        task?.cancel()
    }
}
#endif

/// Default `URLSession`-backed HTTP transport supporting both Apple platforms and Linux.
public final class URLSessionTransport: AutotouchTransport, @unchecked Sendable {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        #if canImport(FoundationNetworking)
        let box = DataTaskBox()
        let (data, response): (Data, URLResponse) = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let task = session.dataTask(with: request) { data, response, error in
                    if let error {
                        continuation.resume(throwing: error)
                        return
                    }
                    guard let response else {
                        continuation.resume(throwing: AutotouchError.invalidResponse)
                        return
                    }
                    continuation.resume(returning: (data ?? Data(), response))
                }
                box.set(task)
                task.resume()
            }
        } onCancel: {
            box.cancel()
        }
        #else
        let (data, response) = try await session.data(for: request)
        #endif

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AutotouchError.invalidResponse
        }
        return (data, httpResponse)
    }
}

/// Official async/await Swift client for the Autotouch AI REST API.
public struct AutotouchClient: Sendable {
    /// Default base URL for the Autotouch REST API.
    public static let defaultBaseURL = URL(string: "https://app.autotouch.ai/api")!
    /// Default `User-Agent` header sent with SDK requests.
    public static let defaultUserAgent = "autotouch-swift/0.1.1"

    /// Configured API base URL.
    public let baseURL: URL
    /// Request timeout in seconds.
    public let timeout: TimeInterval
    /// User-Agent header value.
    public let userAgent: String

    private let apiKey: String
    private let transport: any AutotouchTransport

    /// Service for checking API credentials and granted scopes.
    public var auth: AuthService { AuthService(client: self) }
    /// Service for managing leads and contact channels.
    public var leads: LeadsService { LeadsService(client: self) }
    /// Service for managing companies.
    public var companies: CompaniesService { CompaniesService(client: self) }

    /// Creates a new ``AutotouchClient`` using a Developer API Key.
    ///
    /// - Parameters:
    ///   - apiKey: Scoped Developer API Key from Autotouch Settings.
    ///   - baseURL: Optional override for the API base URL. Defaults to `https://app.autotouch.ai/api`.
    ///   - timeout: Request timeout in seconds. Defaults to `30`.
    ///   - userAgent: Custom `User-Agent` header value.
    ///   - transport: Custom ``AutotouchTransport``. Defaults to ``URLSessionTransport``.
    public init(
        apiKey: String,
        baseURL: URL = AutotouchClient.defaultBaseURL,
        timeout: TimeInterval = 30,
        userAgent: String = AutotouchClient.defaultUserAgent,
        transport: any AutotouchTransport = URLSessionTransport()
    ) throws {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw AutotouchError.missingAPIKey
        }
        self.apiKey = trimmedKey
        self.baseURL = baseURL
        self.timeout = timeout
        self.userAgent = userAgent
        self.transport = transport
    }

    /// Creates a new ``AutotouchClient`` with an injectable transport closure.
    public init(
        apiKey: String,
        baseURL: URL = AutotouchClient.defaultBaseURL,
        timeout: TimeInterval = 30,
        userAgent: String = AutotouchClient.defaultUserAgent,
        transport: @escaping @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)
    ) throws {
        try self.init(
            apiKey: apiKey,
            baseURL: baseURL,
            timeout: timeout,
            userAgent: userAgent,
            transport: ClosureTransport(transport)
        )
    }

    /// Creates a new ``AutotouchClient`` by reading `AUTOTOUCH_API_KEY` from the process environment.
    public static func fromEnvironment(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        baseURL: URL = AutotouchClient.defaultBaseURL,
        timeout: TimeInterval = 30,
        userAgent: String = AutotouchClient.defaultUserAgent,
        transport: any AutotouchTransport = URLSessionTransport()
    ) throws -> AutotouchClient {
        guard let key = environment["AUTOTOUCH_API_KEY"], !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AutotouchError.missingAPIKey
        }
        return try AutotouchClient(
            apiKey: key,
            baseURL: baseURL,
            timeout: timeout,
            userAgent: userAgent,
            transport: transport
        )
    }

    // MARK: - Request Execution

    internal func send<Response: Decodable>(
        method: String,
        path: String
    ) async throws -> Response {
        let request = try buildRequest(method: method, path: path, bodyData: nil)
        return try await execute(request)
    }

    internal func send<Body: Encodable, Response: Decodable>(
        method: String,
        path: String,
        body: Body
    ) async throws -> Response {
        let bodyData: Data
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            bodyData = try encoder.encode(body)
        } catch {
            throw AutotouchError.encodingError(error.localizedDescription)
        }
        let request = try buildRequest(method: method, path: path, bodyData: bodyData)
        return try await execute(request)
    }

    private func buildRequest(method: String, path: String, bodyData: Data?) throws -> URLRequest {
        let trimmedBase = baseURL.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let normalizedPath = path.hasPrefix("/") ? path : "/\(path)"
        let urlString = trimmedBase + normalizedPath

        guard let url = URL(string: urlString) else {
            throw AutotouchError.invalidURL(urlString)
        }

        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = method
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.httpBody = bodyData
        return request
    }

    private func execute<Response: Decodable>(_ request: URLRequest) async throws -> Response {
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch let error as AutotouchError {
            throw error
        } catch {
            throw AutotouchError.transportError(error.localizedDescription)
        }

        guard (200..<300).contains(response.statusCode) else {
            let decodedBody = try? JSONDecoder().decode(AnyCodable.self, from: data)
            let message = AutotouchError.extractMessage(
                statusCode: response.statusCode,
                body: decodedBody,
                rawBody: data
            )
            throw AutotouchError.apiError(
                statusCode: response.statusCode,
                message: message,
                body: decodedBody,
                rawBody: data
            )
        }

        do {
            let payloadData = data.isEmpty ? Data("{}".utf8) : data
            return try JSONDecoder().decode(Response.self, from: payloadData)
        } catch {
            throw AutotouchError.decodingError(error.localizedDescription)
        }
    }
}

// MARK: - AuthService

/// Endpoints for verifying API key authentication and granted scopes.
public struct AuthService: Sendable {
    private let client: AutotouchClient

    internal init(client: AutotouchClient) {
        self.client = client
    }

    /// Verifies the configured Developer API Key via `GET /auth/check`.
    public func check() async throws -> AuthCheckResponse {
        try await client.send(method: "GET", path: "/auth/check")
    }
}

// MARK: - LeadsService

/// Endpoints for creating, retrieving, updating, querying, upserting, managing
/// contact channels for, and deleting leads.
public struct LeadsService: Sendable {
    private let client: AutotouchClient

    internal init(client: AutotouchClient) {
        self.client = client
    }

    /// Creates a new lead via `POST /leads/`.
    public func create(_ request: CreateLeadRequest) async throws -> Lead {
        let payload = try request.toPayload()
        return try await client.send(method: "POST", path: "/leads/", body: payload)
    }

    /// Fetches a lead by ID via `GET /leads/{id}`.
    public func get(id: String) async throws -> Lead {
        let normalizedID = try requireNonEmpty(id, name: "lead id")
        return try await client.send(method: "GET", path: "/leads/\(escapePathSegment(normalizedID))")
    }

    /// Updates scalar profile fields on an existing lead via `PUT /leads/{id}`.
    public func update(id: String, _ request: UpdateLeadRequest) async throws -> Lead {
        let normalizedID = try requireNonEmpty(id, name: "lead id")
        return try await client.send(
            method: "PUT",
            path: "/leads/\(escapePathSegment(normalizedID))",
            body: request.toPayload()
        )
    }

    /// Merges one or more email addresses or phone numbers onto an existing lead via
    /// `POST /leads/{id}/contact-channels`.
    public func addContactChannels(
        id: String,
        _ request: ContactChannelsRequest
    ) async throws -> ContactChannelsResponse {
        let normalizedID = try requireNonEmpty(id, name: "lead id")
        let payload = try request.toPayload()
        return try await client.send(
            method: "POST",
            path: "/leads/\(escapePathSegment(normalizedID))/contact-channels",
            body: payload
        )
    }

    /// Searches, filters, and paginates leads via `POST /leads/query`.
    public func query(_ request: QueryLeadsRequest = QueryLeadsRequest()) async throws -> QueryLeadsResponse {
        let payload = try request.toPayload()
        return try await client.send(method: "POST", path: "/leads/query", body: payload)
    }

    /// Finds a lead by exact, case-insensitive email match and updates its scalar profile fields
    /// via `PUT /leads/{id}`, or creates a new lead via `POST /leads/` if none matches.
    public func upsertByEmail(
        _ email: String,
        _ request: CreateLeadRequest = CreateLeadRequest()
    ) async throws -> Lead {
        let normalizedEmail = try requireNonEmpty(email, name: "email")
        let page = try await query(QueryLeadsRequest(search: normalizedEmail, limit: 25))

        if let existing = page.leads.first(where: { $0.matchesEmail(normalizedEmail) && !$0.id.isEmpty }) {
            let updateRequest = UpdateLeadRequest(
                firstName: request.firstName,
                lastName: request.lastName,
                title: request.title,
                companyName: request.companyName,
                companyDomain: request.companyDomain,
                linkedInURL: request.linkedInURL,
                city: request.city,
                state: request.state,
                country: request.country,
                location: request.location,
                leadStatus: request.leadStatus,
                notes: request.notes,
                extra: request.extra
            )
            if updateRequest.toPayload().isEmpty {
                return existing
            }
            return try await update(id: existing.id, updateRequest)
        }

        var createRequest = request
        createRequest.email = normalizedEmail
        return try await create(createRequest)
    }

    /// Deletes one or more leads by ID via `POST /leads/delete`.
    public func delete(ids: [String]) async throws -> DeleteResponse {
        let normalized = try normalizeIDs(ids, name: "lead ids")
        let body = DeleteRequest(ids: normalized)
        return try await client.send(method: "POST", path: "/leads/delete", body: body)
    }

    /// Deletes a single lead by ID via `POST /leads/delete`.
    public func delete(id: String) async throws -> DeleteResponse {
        try await delete(ids: [id])
    }
}

// MARK: - CompaniesService

/// Endpoints for creating, retrieving, updating, querying, and deleting companies.
public struct CompaniesService: Sendable {
    private let client: AutotouchClient

    internal init(client: AutotouchClient) {
        self.client = client
    }

    /// Creates a new company via `POST /companies/`.
    public func create(_ request: CreateCompanyRequest) async throws -> Company {
        try await client.send(method: "POST", path: "/companies/", body: request.toPayload())
    }

    /// Fetches a company by ID via `GET /companies/{id}`.
    public func get(id: String) async throws -> Company {
        let normalizedID = try requireNonEmpty(id, name: "company id")
        return try await client.send(method: "GET", path: "/companies/\(escapePathSegment(normalizedID))")
    }

    /// Updates mutable fields on an existing company via `PATCH /companies/{id}`.
    public func update(id: String, _ request: UpdateCompanyRequest) async throws -> Company {
        let normalizedID = try requireNonEmpty(id, name: "company id")
        return try await client.send(
            method: "PATCH",
            path: "/companies/\(escapePathSegment(normalizedID))",
            body: request.toPayload()
        )
    }

    /// Searches, filters, and paginates companies via `POST /companies/query`.
    public func query(_ request: QueryCompaniesRequest = QueryCompaniesRequest()) async throws -> QueryCompaniesResponse {
        let payload = try request.toPayload()
        return try await client.send(method: "POST", path: "/companies/query", body: payload)
    }

    /// Deletes one or more companies by ID via `POST /companies/delete`.
    public func delete(ids: [String]) async throws -> DeleteResponse {
        let normalized = try normalizeIDs(ids, name: "company ids")
        let body = DeleteRequest(ids: normalized)
        return try await client.send(method: "POST", path: "/companies/delete", body: body)
    }

    /// Deletes a single company by ID via `POST /companies/delete`.
    public func delete(id: String) async throws -> DeleteResponse {
        try await delete(ids: [id])
    }
}

// MARK: - Path & Validation Helpers

private func requireNonEmpty(_ value: String, name: String) throws -> String {
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else {
        throw AutotouchError.invalidArgument("\(name) must not be empty")
    }
    return trimmed
}

private func normalizeIDs(_ ids: [String], name: String) throws -> [String] {
    let cleaned = ids.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    guard !cleaned.isEmpty else {
        throw AutotouchError.invalidArgument("\(name) must contain at least one non-empty ID")
    }
    return cleaned
}

private func escapePathSegment(_ segment: String) -> String {
    var allowed = CharacterSet.urlPathAllowed
    allowed.remove(charactersIn: "/?#&")
    return segment.addingPercentEncoding(withAllowedCharacters: allowed) ?? segment
}
