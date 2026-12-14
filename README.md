# Autotouch Swift SDK

[![CI](https://github.com/Autotouch-AI/autotouch-swift/actions/workflows/ci.yml/badge.svg)](https://github.com/Autotouch-AI/autotouch-swift/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Official Swift SDK for [Autotouch AI](https://www.autotouch.ai).

Autotouch is the AI-first sales engagement platform for growing sales teams. AI agents research accounts, find verified emails and mobiles, build sequences and queue parallel-dialer calls. Reps approve every email and message before it goes out, and have the conversations.

- **Zero external dependencies** — built directly on `Foundation` (with `FoundationNetworking` support for Linux).
- **Modern Swift concurrency** — native `async`/`await` API with `Sendable` models and client types.
- **Typed requests, responses, and errors** — inspect HTTP status codes and API error details via `AutotouchError`.
- **Cross-platform** — supports Swift 5.9+ on macOS 13+, iOS 16+, tvOS 16+, watchOS 9+, and Linux.
- **Testable by design** — pass an injectable transport closure or `AutotouchTransport` implementation for deterministic unit tests.

## Installation

### Swift Package Manager (Recommended)

Add `autotouch-swift` to your `Package.swift` dependencies:

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MyApp",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
    ],
    dependencies: [
        .package(url: "https://github.com/Autotouch-AI/autotouch-swift.git", from: "0.1.1"),
    ],
    targets: [
        .executableTarget(
            name: "MyApp",
            dependencies: [
                .product(name: "Autotouch", package: "autotouch-swift"),
            ]
        ),
    ]
)
```

### CocoaPods (Direct Git)

CocoaPods Trunk became read-only on December 2, 2026 and no longer accepts new podspecs. You can still integrate `Autotouch.podspec` directly from Git in your `Podfile`:

```ruby
pod 'Autotouch', :git => 'https://github.com/Autotouch-AI/autotouch-swift.git', :tag => '0.1.1'
```

Then run:

```bash
pod install
```

## Authentication

Generate a scoped Developer API Key in [Autotouch](https://app.autotouch.ai) (**Settings → Developer API Keys**). See the [Autotouch API Documentation](https://www.autotouch.ai/docs/api) for details on required scopes such as `leads:read`, `leads:write`, `companies:read`, and `companies:write`.

Export `AUTOTOUCH_API_KEY` in your environment and call `AutotouchClient.fromEnvironment()`, or initialize `AutotouchClient(apiKey:)` directly:

```swift
import Autotouch

let client = try AutotouchClient.fromEnvironment()
let auth = try await client.auth.check()
print("Authenticated as \(auth.email ?? "unknown") (scopes: \(auth.grantedScopes ?? []))")
```

You can also customize the base URL, timeout, `User-Agent`, or HTTP transport:

```swift
import Foundation
import Autotouch

let client = try AutotouchClient(
    apiKey: "your-api-key",
    baseURL: URL(string: "https://app.autotouch.ai/api")!,
    timeout: 30
)
```

## Quickstart

### Leads

```swift
import Autotouch

let client = try AutotouchClient.fromEnvironment()

// Create a lead (POST /leads/)
let lead = try await client.leads.create(
    CreateLeadRequest(
        email: "alex@acme.com",
        firstName: "Alex",
        lastName: "Rivera",
        title: "VP of Sales",
        companyName: "Acme Corp",
        companyDomain: "acme.com",
        leadStatus: "qualified"
    )
)

// Fetch a lead by ID (GET /leads/{id})
let fetched = try await client.leads.get(id: lead.id)

// Update scalar profile fields (PUT /leads/{id})
let updated = try await client.leads.update(
    id: lead.id,
    UpdateLeadRequest(title: "SVP of Sales")
)

// Add email or phone contact channels (POST /leads/{id}/contact-channels)
_ = try await client.leads.addContactChannels(
    id: lead.id,
    ContactChannelsRequest(
        emails: ["alex.rivera@acme.com"],
        phones: ["+14155550199"]
    )
)

// Query leads (POST /leads/query)
let page = try await client.leads.query(
    QueryLeadsRequest(search: "acme.com", limit: 25)
)
for item in page.leads {
    print(item.id, item.primaryEmail ?? "no email")
}

// Upsert a lead by email
let upserted = try await client.leads.upsertByEmail(
    "alex@acme.com",
    CreateLeadRequest(title: "CRO", companyName: "Acme Corp")
)

// Delete one or more leads (POST /leads/delete)
_ = try await client.leads.delete(ids: [lead.id])
```

### Companies

```swift
import Autotouch

let client = try AutotouchClient.fromEnvironment()

// Create a company (POST /companies/)
// Note: employeeCount is serialized as a string, as required by the API.
let company = try await client.companies.create(
    CreateCompanyRequest(
        name: "Acme Corp",
        domain: "acme.com",
        industry: "B2B Software",
        employeeCount: "150"
    )
)

// Fetch a company by ID (GET /companies/{id})
let fetched = try await client.companies.get(id: company.id)

// Update mutable company fields (PATCH /companies/{id}; domain is omitted on update)
let updated = try await client.companies.update(
    id: company.id,
    UpdateCompanyRequest(industry: "B2B SaaS", employeeCount: "200")
)

// Query companies (POST /companies/query)
let results = try await client.companies.query(
    QueryCompaniesRequest(search: "acme", qualifiedOnly: false, limit: 25)
)

// Delete one or more companies (POST /companies/delete)
_ = try await client.companies.delete(ids: [company.id])
```

### Error Handling

All API failures throw `AutotouchError`:

```swift
do {
    _ = try await client.leads.get(id: "missing-id")
} catch let error as AutotouchError {
    if error.isNotFound {
        print("Lead does not exist")
    } else if error.isAuthError {
        print("Check your AUTOTOUCH_API_KEY")
    } else if error.isRateLimited {
        print("Rate limited; retry later")
    } else {
        print("API error (\(error.statusCode ?? 0)): \(error.localizedDescription)")
    }
}
```

### Custom Transport for Testing

Inject a closure transport to test against mocked HTTP responses on macOS or Linux without network calls:

```swift
import Foundation
import Autotouch

let client = try AutotouchClient(apiKey: "test-key") { request in
    let response = HTTPURLResponse(
        url: request.url!,
        statusCode: 200,
        httpVersion: "HTTP/1.1",
        headerFields: ["Content-Type": "application/json"]
    )!
    let body = Data(#"{"ok":true,"email":"rep@acme.com"}"#.utf8)
    return (body, response)
}
```

## Links

- [Autotouch AI](https://www.autotouch.ai)
- [REST API Documentation](https://www.autotouch.ai/docs/api)
- [Developer API Quickstart](https://www.autotouch.ai/docs/api/quickstart)

## License

MIT License. See [LICENSE](LICENSE) for details.
