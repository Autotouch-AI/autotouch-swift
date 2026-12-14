import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import XCTest
@testable import Autotouch

final class AutotouchTests: XCTestCase {
    private final class RecordedRequestBox: @unchecked Sendable {
        private let lock = NSLock()
        private var requests: [URLRequest] = []

        func append(_ request: URLRequest) {
            lock.lock()
            defer { lock.unlock() }
            requests.append(request)
        }

        var all: [URLRequest] {
            lock.lock()
            defer { lock.unlock() }
            return requests
        }
    }

    private static func makeResponse(url: URL, statusCode: Int = 200) -> HTTPURLResponse {
        HTTPURLResponse(
            url: url,
            statusCode: statusCode,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json"]
        )!
    }

    private func decodeJSON(_ data: Data?) throws -> [String: AnyCodable] {
        let unwrapped = try XCTUnwrap(data)
        return try JSONDecoder().decode([String: AnyCodable].self, from: unwrapped)
    }

    // MARK: - Client Init

    func testMissingAPIKeyThrows() {
        XCTAssertThrowsError(try AutotouchClient(apiKey: "   ")) { error in
            guard case AutotouchError.missingAPIKey = error else {
                return XCTFail("Expected missingAPIKey, got \(error)")
            }
        }

        XCTAssertThrowsError(try AutotouchClient.fromEnvironment(environment: [:])) { error in
            guard case AutotouchError.missingAPIKey = error else {
                return XCTFail("Expected missingAPIKey, got \(error)")
            }
        }
    }

    func testFromEnvironmentReadsKey() async throws {
        let box = RecordedRequestBox()
        let client = try AutotouchClient.fromEnvironment(
            environment: ["AUTOTOUCH_API_KEY": "at_env_key"],
            baseURL: URL(string: "https://app.autotouch.ai/api/")!,
            transport: ClosureTransport { request in
                box.append(request)
                let body = Data(#"{"ok":true,"email":"rep@acme.com","granted_scopes":["leads:read"]}"#.utf8)
                return (body, Self.makeResponse(url: request.url!))
            }
        )

        let resp = try await client.auth.check()
        XCTAssertTrue(resp.ok)
        XCTAssertEqual(resp.email, "rep@acme.com")
        XCTAssertEqual(resp.grantedScopes, ["leads:read"])

        let req = try XCTUnwrap(box.all.first)
        XCTAssertEqual(req.url?.absoluteString, "https://app.autotouch.ai/api/auth/check")
        XCTAssertEqual(req.httpMethod, "GET")
        XCTAssertEqual(req.value(forHTTPHeaderField: "Authorization"), "Bearer at_env_key")
        XCTAssertEqual(req.value(forHTTPHeaderField: "Accept"), "application/json")
        XCTAssertEqual(req.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual(req.value(forHTTPHeaderField: "User-Agent"), AutotouchClient.defaultUserAgent)
    }

    // MARK: - Leads

    func testCreateAndGetLead() async throws {
        let box = RecordedRequestBox()
        let client = try AutotouchClient(apiKey: "at_test_key") { request in
            box.append(request)
            if request.httpMethod == "POST" {
                let json = #"""
                {
                  "_id": "lead_123",
                  "first_name": "Alex",
                  "last_name": "Rivera",
                  "title": "VP of Sales",
                  "company_name": "Acme Corp",
                  "company_domain": "acme.com",
                  "email_addresses": [
                    {"address": "alex@acme.com", "is_primary": true, "verified": true}
                  ],
                  "workspace_flag": "vip"
                }
                """#
                return (Data(json.utf8), Self.makeResponse(url: request.url!, statusCode: 201))
            } else {
                let json = #"""
                {
                  "id": "lead_123",
                  "first_name": "Alex",
                  "email_addresses": ["alex@acme.com"],
                  "phone_numbers": ["+14155550199"]
                }
                """#
                return (Data(json.utf8), Self.makeResponse(url: request.url!, statusCode: 200))
            }
        }

        let created = try await client.leads.create(
            CreateLeadRequest(
                email: "alex@acme.com",
                firstName: "Alex",
                lastName: "Rivera",
                title: "VP of Sales",
                companyName: "Acme Corp",
                companyDomain: "acme.com",
                customFields: ["tier": "enterprise"]
            )
        )

        XCTAssertEqual(created.id, "lead_123")
        XCTAssertEqual(created.primaryEmail, "alex@acme.com")
        XCTAssertTrue(created.matchesEmail("ALEX@ACME.COM"))
        XCTAssertEqual(created.raw["workspace_flag"], .string("vip"))

        let createReq = try XCTUnwrap(box.all.first)
        XCTAssertEqual(createReq.url?.absoluteString, "https://app.autotouch.ai/api/leads/")
        XCTAssertEqual(createReq.httpMethod, "POST")
        let createBody = try decodeJSON(createReq.httpBody)
        XCTAssertEqual(createBody["email"], .string("alex@acme.com"))
        XCTAssertEqual(createBody["company_domain"], .string("acme.com"))
        XCTAssertEqual(createBody["custom_fields"], .object(["tier": .string("enterprise")]))

        let fetched = try await client.leads.get(id: "lead_123")
        XCTAssertEqual(fetched.id, "lead_123")
        XCTAssertEqual(fetched.primaryEmail, "alex@acme.com")
        XCTAssertEqual(fetched.phoneNumbers?.first?.value, "+14155550199")
        XCTAssertEqual(box.all.last?.url?.absoluteString, "https://app.autotouch.ai/api/leads/lead_123")
        XCTAssertEqual(box.all.last?.httpMethod, "GET")
    }

    func testUpdateLeadScalarFieldsOnly() async throws {
        let box = RecordedRequestBox()
        let client = try AutotouchClient(apiKey: "at_test_key") { request in
            box.append(request)
            let json = #"{"id":"lead_123","title":"SVP of Sales","lead_status":"qualified"}"#
            return (Data(json.utf8), Self.makeResponse(url: request.url!))
        }

        let updated = try await client.leads.update(
            id: "lead_123",
            UpdateLeadRequest(title: "SVP of Sales", leadStatus: "qualified")
        )

        XCTAssertEqual(updated.title, "SVP of Sales")
        XCTAssertEqual(updated.leadStatus, "qualified")

        let req = try XCTUnwrap(box.all.first)
        XCTAssertEqual(req.httpMethod, "PUT")
        XCTAssertEqual(req.url?.absoluteString, "https://app.autotouch.ai/api/leads/lead_123")
        let body = try decodeJSON(req.httpBody)
        XCTAssertEqual(body, ["title": .string("SVP of Sales"), "lead_status": .string("qualified")])
    }

    func testAddContactChannels() async throws {
        let box = RecordedRequestBox()
        let client = try AutotouchClient(apiKey: "at_test_key") { request in
            box.append(request)
            let json = #"{"lead":{"id":"lead_123","email_addresses":["alex@acme.com","alex.rivera@acme.com"]}}"#
            return (Data(json.utf8), Self.makeResponse(url: request.url!))
        }

        let resp = try await client.leads.addContactChannels(
            id: "lead_123",
            ContactChannelsRequest(
                emails: ["alex.rivera@acme.com"],
                phones: ["+14155550199"]
            )
        )

        XCTAssertEqual(resp.lead?.id, "lead_123")
        let req = try XCTUnwrap(box.all.first)
        XCTAssertEqual(req.httpMethod, "POST")
        XCTAssertEqual(req.url?.absoluteString, "https://app.autotouch.ai/api/leads/lead_123/contact-channels")
        let body = try decodeJSON(req.httpBody)
        XCTAssertEqual(body["emails"], .array([.string("alex.rivera@acme.com")]))
        XCTAssertEqual(body["phones"], .array([.string("+14155550199")]))
    }

    func testAddContactChannelsValidation() async throws {
        let client = try AutotouchClient(apiKey: "at_test_key") { request in
            (Data("{}".utf8), Self.makeResponse(url: request.url!))
        }

        do {
            _ = try await client.leads.addContactChannels(id: "lead_123", ContactChannelsRequest())
            XCTFail("Expected invalidArgument error")
        } catch AutotouchError.invalidArgument {
            // Expected
        }
    }

    func testQueryLeadsAndUpsertByEmail() async throws {
        let box = RecordedRequestBox()
        let client = try AutotouchClient(apiKey: "at_test_key") { request in
            box.append(request)
            if request.url?.absoluteString.hasSuffix("/leads/query") == true {
                let json = #"""
                {
                  "leads": [
                    {
                      "id": "lead_99",
                      "first_name": "Alex",
                      "email_addresses": [{"address": "alex@acme.com", "is_primary": true}]
                    }
                  ],
                  "next_cursor": "cur_2",
                  "has_more": true,
                  "total_count": 42
                }
                """#
                return (Data(json.utf8), Self.makeResponse(url: request.url!))
            } else {
                let json = #"{"id":"lead_99","title":"CRO"}"#
                return (Data(json.utf8), Self.makeResponse(url: request.url!))
            }
        }

        let page = try await client.leads.query(
            QueryLeadsRequest(
                search: "acme.com",
                filter: ["lead_status": "qualified"],
                sort: [SortSpec(field: "created_at", order: "desc")],
                limit: 10,
                cursor: "cur_1",
                includeCount: true
            )
        )
        XCTAssertEqual(page.leads.count, 1)
        XCTAssertEqual(page.nextCursor, "cur_2")
        XCTAssertTrue(page.hasMore)
        XCTAssertEqual(page.totalCount, 42)

        let queryBody = try decodeJSON(box.all.first?.httpBody)
        XCTAssertEqual(queryBody["search"], .string("acme.com"))
        XCTAssertEqual(queryBody["pagination"], .object(["limit": .int(10), "cursor": .string("cur_1")]))
        XCTAssertEqual(queryBody["filter"], .object(["lead_status": .string("qualified")]))
        XCTAssertEqual(queryBody["include_count"], .bool(true))

        let upserted = try await client.leads.upsertByEmail(
            "alex@acme.com",
            CreateLeadRequest(title: "CRO")
        )
        XCTAssertEqual(upserted.id, "lead_99")
        XCTAssertEqual(upserted.title, "CRO")
        XCTAssertEqual(box.all.last?.httpMethod, "PUT")
        XCTAssertEqual(box.all.last?.url?.absoluteString, "https://app.autotouch.ai/api/leads/lead_99")
    }

    func testDeleteLeadsCanonicalPayload() async throws {
        let box = RecordedRequestBox()
        let client = try AutotouchClient(apiKey: "at_test_key") { request in
            box.append(request)
            let json = #"{"success":true,"status":"queued","matched_count":2,"deleted_count":2}"#
            return (Data(json.utf8), Self.makeResponse(url: request.url!))
        }

        let resp = try await client.leads.delete(ids: ["lead_1", "lead_2"])
        XCTAssertEqual(resp.success, true)
        XCTAssertEqual(resp.deletedCount, 2)

        let req = try XCTUnwrap(box.all.first)
        XCTAssertEqual(req.httpMethod, "POST")
        XCTAssertEqual(req.url?.absoluteString, "https://app.autotouch.ai/api/leads/delete")
        let body = try decodeJSON(req.httpBody)
        XCTAssertEqual(
            body,
            [
                "selection": .object([
                    "mode": .string("ids"),
                    "ids": .array([.string("lead_1"), .string("lead_2")]),
                ])
            ]
        )
    }

    // MARK: - Companies

    func testCreateGetUpdateQueryDeleteCompanies() async throws {
        let box = RecordedRequestBox()
        let client = try AutotouchClient(apiKey: "at_test_key") { request in
            box.append(request)
            let urlString = request.url?.absoluteString ?? ""
            switch (request.httpMethod, urlString) {
            case ("POST", "https://app.autotouch.ai/api/companies/"):
                let json = #"{"id":"comp_1","name":"Acme Corp","domain":"acme.com","employee_count":"150"}"#
                return (Data(json.utf8), Self.makeResponse(url: request.url!, statusCode: 201))
            case ("GET", "https://app.autotouch.ai/api/companies/comp_1"):
                let json = #"{"_id":"comp_1","name":"Acme Corp","domain":"acme.com","employee_count":150}"#
                return (Data(json.utf8), Self.makeResponse(url: request.url!))
            case ("PATCH", "https://app.autotouch.ai/api/companies/comp_1"):
                let json = #"{"id":"comp_1","name":"Acme Corporation","industry":"B2B SaaS","employee_count":"200"}"#
                return (Data(json.utf8), Self.makeResponse(url: request.url!))
            case ("POST", "https://app.autotouch.ai/api/companies/query"):
                let json = #"{"companies":[{"id":"comp_1","name":"Acme Corporation"}],"has_more":false,"total":1}"#
                return (Data(json.utf8), Self.makeResponse(url: request.url!))
            case ("POST", "https://app.autotouch.ai/api/companies/delete"):
                let json = #"{"success":true,"deleted_count":1}"#
                return (Data(json.utf8), Self.makeResponse(url: request.url!))
            default:
                XCTFail("Unexpected request: \(request.httpMethod ?? "") \(urlString)")
                return (Data("{}".utf8), Self.makeResponse(url: request.url!, statusCode: 500))
            }
        }

        // Create company (employee_count is serialized as a JSON string)
        let created = try await client.companies.create(
            CreateCompanyRequest(
                name: "Acme Corp",
                domain: "acme.com",
                industry: "Software",
                employeeCount: "150"
            )
        )
        XCTAssertEqual(created.id, "comp_1")
        XCTAssertEqual(created.employeeCount, "150")
        let createBody = try decodeJSON(box.all[0].httpBody)
        XCTAssertEqual(createBody["employee_count"], .string("150"))
        XCTAssertEqual(createBody["domain"], .string("acme.com"))

        // Get company (decodes integer employee_count fallback to string)
        let fetched = try await client.companies.get(id: "comp_1")
        XCTAssertEqual(fetched.id, "comp_1")
        XCTAssertEqual(fetched.employeeCount, "150")

        // Patch company (omits domain)
        let updated = try await client.companies.update(
            id: "comp_1",
            UpdateCompanyRequest(name: "Acme Corporation", industry: "B2B SaaS", employeeCount: "200")
        )
        XCTAssertEqual(updated.name, "Acme Corporation")
        let patchBody = try decodeJSON(box.all[2].httpBody)
        XCTAssertNil(patchBody["domain"])
        XCTAssertEqual(patchBody["employee_count"], .string("200"))

        // Query companies
        let page = try await client.companies.query(
            QueryCompaniesRequest(search: "acme", qualifiedOnly: true, limit: 15)
        )
        XCTAssertEqual(page.companies.count, 1)
        XCTAssertEqual(page.total, 1)
        let queryBody = try decodeJSON(box.all[3].httpBody)
        XCTAssertEqual(queryBody["qualified_only"], .bool(true))
        XCTAssertEqual(queryBody["limit"], .int(15))
        XCTAssertEqual(queryBody["search"], .string("acme"))

        // Delete company (canonical selection payload)
        let deleted = try await client.companies.delete(id: "comp_1")
        XCTAssertEqual(deleted.success, true)
        let deleteBody = try decodeJSON(box.all[4].httpBody)
        XCTAssertEqual(
            deleteBody,
            [
                "selection": .object([
                    "mode": .string("ids"),
                    "ids": .array([.string("comp_1")]),
                ])
            ]
        )
    }

    // MARK: - Errors

    func testAPIErrorHandling() async throws {
        let cases: [(Int, String, String, (AutotouchError) -> Bool)] = [
            (401, #"{"detail":"Invalid API key"}"#, "Invalid API key", { $0.isAuthError }),
            (403, #"{"message":"Missing scope leads:write"}"#, "Missing scope leads:write", { $0.isForbidden }),
            (404, #"{"error":"Lead not found"}"#, "Lead not found", { $0.isNotFound }),
            (422, #"{"detail":[{"msg":"field required"},{"msg":"invalid email"}]}"#, "field required; invalid email", { $0.isValidationError }),
            (429, #"{"detail":{"message":"Rate limit exceeded"}}"#, "Rate limit exceeded", { $0.isRateLimited }),
            (503, #"{"message":"Service unavailable"}"#, "Service unavailable", { $0.isServerError }),
        ]

        for (status, payload, expectedMessage, predicate) in cases {
            let client = try AutotouchClient(apiKey: "at_test_key") { request in
                (Data(payload.utf8), Self.makeResponse(url: request.url!, statusCode: status))
            }

            do {
                _ = try await client.auth.check()
                XCTFail("Expected HTTP \(status) error")
            } catch let error as AutotouchError {
                XCTAssertEqual(error.statusCode, status)
                XCTAssertTrue(predicate(error), "Predicate failed for status \(status)")
                if case .apiError(_, let message, _, _) = error {
                    XCTAssertEqual(message, expectedMessage)
                } else {
                    XCTFail("Expected apiError for status \(status)")
                }
            }
        }
    }

    func testEmptyIDValidation() async throws {
        let client = try AutotouchClient(apiKey: "at_test_key") { request in
            (Data("{}".utf8), Self.makeResponse(url: request.url!))
        }

        do {
            _ = try await client.leads.get(id: "   ")
            XCTFail("Expected invalidArgument")
        } catch AutotouchError.invalidArgument {
            // Expected
        }

        do {
            _ = try await client.companies.delete(ids: ["", "   "])
            XCTFail("Expected invalidArgument")
        } catch AutotouchError.invalidArgument {
            // Expected
        }
    }
}
