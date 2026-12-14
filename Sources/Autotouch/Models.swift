import Foundation

// MARK: - Auth

/// Response returned by `GET /auth/check`.
public struct AuthCheckResponse: Sendable, Equatable, Codable {
    public let ok: Bool
    public let authType: String?
    public let userID: String?
    public let email: String?
    public let organizationID: String?
    public let apiKeyID: String?
    public let apiKeyName: String?
    public let grantedScopes: [String]?
    public let missingSalesScopes: [String]?

    enum CodingKeys: String, CodingKey {
        case ok
        case authType = "auth_type"
        case userID = "user_id"
        case email
        case organizationID = "organization_id"
        case apiKeyID = "api_key_id"
        case apiKeyName = "api_key_name"
        case grantedScopes = "granted_scopes"
        case missingSalesScopes = "missing_sales_scopes"
    }

    public init(
        ok: Bool,
        authType: String? = nil,
        userID: String? = nil,
        email: String? = nil,
        organizationID: String? = nil,
        apiKeyID: String? = nil,
        apiKeyName: String? = nil,
        grantedScopes: [String]? = nil,
        missingSalesScopes: [String]? = nil
    ) {
        self.ok = ok
        self.authType = authType
        self.userID = userID
        self.email = email
        self.organizationID = organizationID
        self.apiKeyID = apiKeyID
        self.apiKeyName = apiKeyName
        self.grantedScopes = grantedScopes
        self.missingSalesScopes = missingSalesScopes
    }
}

// MARK: - Contact Channels

/// An email entry attached to a ``Lead``.
///
/// Decodes both plain JSON strings (`"alex@acme.com"`) and structured email objects.
public struct EmailAddress: Sendable, Equatable, Codable {
    public var address: String?
    public var email: String?
    public var type: String?
    public var status: String?
    public var isPrimary: Bool?
    public var primary: Bool?
    public var verified: Bool?

    enum CodingKeys: String, CodingKey {
        case address
        case email
        case type
        case status
        case isPrimary = "is_primary"
        case primary
        case verified
    }

    public init(
        address: String? = nil,
        email: String? = nil,
        type: String? = nil,
        status: String? = nil,
        isPrimary: Bool? = nil,
        primary: Bool? = nil,
        verified: Bool? = nil
    ) {
        self.address = address
        self.email = email
        self.type = type
        self.status = status
        self.isPrimary = isPrimary
        self.primary = primary
        self.verified = verified
    }

    /// Returns the trimmed email address from ``address`` or ``email``.
    public var value: String {
        if let address = address?.trimmingCharacters(in: .whitespacesAndNewlines), !address.isEmpty {
            return address
        }
        return email?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    public init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(), let raw = try? single.decode(String.self) {
            self.address = raw
            self.email = nil
            self.type = nil
            self.status = nil
            self.isPrimary = nil
            self.primary = nil
            self.verified = nil
            return
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.address = try container.decodeIfPresent(String.self, forKey: .address)
        self.email = try container.decodeIfPresent(String.self, forKey: .email)
        self.type = try container.decodeIfPresent(String.self, forKey: .type)
        self.status = try container.decodeIfPresent(String.self, forKey: .status)
        self.isPrimary = try container.decodeIfPresent(Bool.self, forKey: .isPrimary)
        self.primary = try container.decodeIfPresent(Bool.self, forKey: .primary)
        self.verified = try container.decodeIfPresent(Bool.self, forKey: .verified)
    }
}

/// A phone number entry attached to a ``Lead``.
///
/// Decodes both plain JSON strings (`"+14155550199"`) and structured phone objects.
public struct PhoneNumber: Sendable, Equatable, Codable {
    public var number: String?
    public var phone: String?
    public var type: String?
    public var status: String?
    public var isPrimary: Bool?
    public var primary: Bool?

    enum CodingKeys: String, CodingKey {
        case number
        case phone
        case type
        case status
        case isPrimary = "is_primary"
        case primary
    }

    public init(
        number: String? = nil,
        phone: String? = nil,
        type: String? = nil,
        status: String? = nil,
        isPrimary: Bool? = nil,
        primary: Bool? = nil
    ) {
        self.number = number
        self.phone = phone
        self.type = type
        self.status = status
        self.isPrimary = isPrimary
        self.primary = primary
    }

    /// Returns the trimmed phone number from ``number`` or ``phone``.
    public var value: String {
        if let number = number?.trimmingCharacters(in: .whitespacesAndNewlines), !number.isEmpty {
            return number
        }
        return phone?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    public init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(), let raw = try? single.decode(String.self) {
            self.number = raw
            self.phone = nil
            self.type = nil
            self.status = nil
            self.isPrimary = nil
            self.primary = nil
            return
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.number = try container.decodeIfPresent(String.self, forKey: .number)
        self.phone = try container.decodeIfPresent(String.self, forKey: .phone)
        self.type = try container.decodeIfPresent(String.self, forKey: .type)
        self.status = try container.decodeIfPresent(String.self, forKey: .status)
        self.isPrimary = try container.decodeIfPresent(Bool.self, forKey: .isPrimary)
        self.primary = try container.decodeIfPresent(Bool.self, forKey: .primary)
    }
}

// MARK: - Leads

/// A lead record returned by the Autotouch REST API.
public struct Lead: Sendable, Equatable, Codable {
    public let id: String
    public let email: String?
    public let firstName: String?
    public let lastName: String?
    public let fullName: String?
    public let title: String?
    public let companyName: String?
    public let companyDomain: String?
    public let companyID: String?
    public let linkedInURL: String?
    public let phoneNumber: String?
    public let primaryPhone: String?
    public let emailAddresses: [EmailAddress]?
    public let phoneNumbers: [PhoneNumber]?
    public let city: String?
    public let state: String?
    public let country: String?
    public let location: String?
    public let leadStatus: String?
    public let notes: String?
    public let customFields: [String: AnyCodable]?
    public let createdAt: String?
    public let updatedAt: String?
    /// Full decoded JSON object for accessing workspace-specific or additional fields.
    public let raw: [String: AnyCodable]

    enum CodingKeys: String, CodingKey {
        case id
        case legacyID = "_id"
        case email
        case firstName = "first_name"
        case lastName = "last_name"
        case fullName = "full_name"
        case title
        case companyName = "company_name"
        case companyDomain = "company_domain"
        case companyID = "company_id"
        case linkedInURL = "linkedin_url"
        case phoneNumber = "phone_number"
        case primaryPhone = "primary_phone"
        case emailAddresses = "email_addresses"
        case phoneNumbers = "phone_numbers"
        case city
        case state
        case country
        case location
        case leadStatus = "lead_status"
        case notes
        case customFields = "custom_fields"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let idValue = try container.decodeIfPresent(String.self, forKey: .id)
        let legacyIDValue = try container.decodeIfPresent(String.self, forKey: .legacyID)
        self.id = (idValue?.isEmpty == false ? idValue : legacyIDValue) ?? ""
        self.email = try container.decodeIfPresent(String.self, forKey: .email)
        self.firstName = try container.decodeIfPresent(String.self, forKey: .firstName)
        self.lastName = try container.decodeIfPresent(String.self, forKey: .lastName)
        self.fullName = try container.decodeIfPresent(String.self, forKey: .fullName)
        self.title = try container.decodeIfPresent(String.self, forKey: .title)
        self.companyName = try container.decodeIfPresent(String.self, forKey: .companyName)
        self.companyDomain = try container.decodeIfPresent(String.self, forKey: .companyDomain)
        self.companyID = try container.decodeIfPresent(String.self, forKey: .companyID)
        self.linkedInURL = try container.decodeIfPresent(String.self, forKey: .linkedInURL)
        self.phoneNumber = try container.decodeIfPresent(String.self, forKey: .phoneNumber)
        self.primaryPhone = try container.decodeIfPresent(String.self, forKey: .primaryPhone)
        self.emailAddresses = try container.decodeIfPresent([EmailAddress].self, forKey: .emailAddresses)
        self.phoneNumbers = try container.decodeIfPresent([PhoneNumber].self, forKey: .phoneNumbers)
        self.city = try container.decodeIfPresent(String.self, forKey: .city)
        self.state = try container.decodeIfPresent(String.self, forKey: .state)
        self.country = try container.decodeIfPresent(String.self, forKey: .country)
        self.location = try container.decodeIfPresent(String.self, forKey: .location)
        self.leadStatus = try container.decodeIfPresent(String.self, forKey: .leadStatus)
        self.notes = try container.decodeIfPresent(String.self, forKey: .notes)
        self.customFields = try container.decodeIfPresent([String: AnyCodable].self, forKey: .customFields)
        self.createdAt = try container.decodeIfPresent(String.self, forKey: .createdAt)
        self.updatedAt = try container.decodeIfPresent(String.self, forKey: .updatedAt)
        self.raw = (try? decoder.singleValueContainer().decode([String: AnyCodable].self)) ?? [:]
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encodeIfPresent(email, forKey: .email)
        try container.encodeIfPresent(firstName, forKey: .firstName)
        try container.encodeIfPresent(lastName, forKey: .lastName)
        try container.encodeIfPresent(fullName, forKey: .fullName)
        try container.encodeIfPresent(title, forKey: .title)
        try container.encodeIfPresent(companyName, forKey: .companyName)
        try container.encodeIfPresent(companyDomain, forKey: .companyDomain)
        try container.encodeIfPresent(companyID, forKey: .companyID)
        try container.encodeIfPresent(linkedInURL, forKey: .linkedInURL)
        try container.encodeIfPresent(phoneNumber, forKey: .phoneNumber)
        try container.encodeIfPresent(primaryPhone, forKey: .primaryPhone)
        try container.encodeIfPresent(emailAddresses, forKey: .emailAddresses)
        try container.encodeIfPresent(phoneNumbers, forKey: .phoneNumbers)
        try container.encodeIfPresent(city, forKey: .city)
        try container.encodeIfPresent(state, forKey: .state)
        try container.encodeIfPresent(country, forKey: .country)
        try container.encodeIfPresent(location, forKey: .location)
        try container.encodeIfPresent(leadStatus, forKey: .leadStatus)
        try container.encodeIfPresent(notes, forKey: .notes)
        try container.encodeIfPresent(customFields, forKey: .customFields)
        try container.encodeIfPresent(createdAt, forKey: .createdAt)
        try container.encodeIfPresent(updatedAt, forKey: .updatedAt)
    }

    /// Returns the lead's primary email address, checking ``email`` first and then ``emailAddresses``.
    public var primaryEmail: String? {
        if let email = email?.trimmingCharacters(in: .whitespacesAndNewlines), !email.isEmpty {
            return email
        }
        var firstFound: String?
        for entry in emailAddresses ?? [] {
            let value = entry.value
            guard !value.isEmpty else { continue }
            if entry.isPrimary == true || entry.primary == true {
                return value
            }
            if firstFound == nil {
                firstFound = value
            }
        }
        return firstFound
    }

    /// Returns `true` if ``email`` or any entry in ``emailAddresses`` matches `target` case-insensitively.
    public func matchesEmail(_ target: String) -> Bool {
        let needle = target.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return false }

        if let email = email?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), email == needle {
            return true
        }
        for entry in emailAddresses ?? [] {
            if entry.value.lowercased() == needle {
                return true
            }
        }
        return false
    }
}

/// Request payload for creating a lead via `POST /leads/`.
public struct CreateLeadRequest: Sendable, Equatable {
    public var email: String?
    public var firstName: String?
    public var lastName: String?
    public var title: String?
    public var companyName: String?
    public var companyDomain: String?
    public var linkedInURL: String?
    public var phoneNumber: String?
    public var primaryPhone: String?
    public var emailAddresses: [EmailAddress]?
    public var phoneNumbers: [PhoneNumber]?
    public var city: String?
    public var state: String?
    public var country: String?
    public var location: String?
    public var leadStatus: String?
    public var notes: String?
    public var customFields: [String: AnyCodable]?
    public var extra: [String: AnyCodable]?

    public init(
        email: String? = nil,
        firstName: String? = nil,
        lastName: String? = nil,
        title: String? = nil,
        companyName: String? = nil,
        companyDomain: String? = nil,
        linkedInURL: String? = nil,
        phoneNumber: String? = nil,
        primaryPhone: String? = nil,
        emailAddresses: [EmailAddress]? = nil,
        phoneNumbers: [PhoneNumber]? = nil,
        city: String? = nil,
        state: String? = nil,
        country: String? = nil,
        location: String? = nil,
        leadStatus: String? = nil,
        notes: String? = nil,
        customFields: [String: AnyCodable]? = nil,
        extra: [String: AnyCodable]? = nil
    ) {
        self.email = email
        self.firstName = firstName
        self.lastName = lastName
        self.title = title
        self.companyName = companyName
        self.companyDomain = companyDomain
        self.linkedInURL = linkedInURL
        self.phoneNumber = phoneNumber
        self.primaryPhone = primaryPhone
        self.emailAddresses = emailAddresses
        self.phoneNumbers = phoneNumbers
        self.city = city
        self.state = state
        self.country = country
        self.location = location
        self.leadStatus = leadStatus
        self.notes = notes
        self.customFields = customFields
        self.extra = extra
    }

    internal func toPayload() throws -> [String: AnyCodable] {
        var payload: [String: AnyCodable] = [:]
        setIfNonEmpty(&payload, "email", email)
        setIfNonEmpty(&payload, "first_name", firstName)
        setIfNonEmpty(&payload, "last_name", lastName)
        setIfNonEmpty(&payload, "title", title)
        setIfNonEmpty(&payload, "company_name", companyName)
        setIfNonEmpty(&payload, "company_domain", companyDomain)
        setIfNonEmpty(&payload, "linkedin_url", linkedInURL)
        setIfNonEmpty(&payload, "phone_number", phoneNumber)
        setIfNonEmpty(&payload, "primary_phone", primaryPhone)
        if let emailAddresses, !emailAddresses.isEmpty {
            payload["email_addresses"] = try encodeToAnyCodable(emailAddresses)
        }
        if let phoneNumbers, !phoneNumbers.isEmpty {
            payload["phone_numbers"] = try encodeToAnyCodable(phoneNumbers)
        }
        setIfNonEmpty(&payload, "city", city)
        setIfNonEmpty(&payload, "state", state)
        setIfNonEmpty(&payload, "country", country)
        setIfNonEmpty(&payload, "location", location)
        setIfNonEmpty(&payload, "lead_status", leadStatus)
        setIfNonEmpty(&payload, "notes", notes)
        if let customFields {
            payload["custom_fields"] = .object(customFields)
        }
        mergeExtra(&payload, extra)
        return payload
    }
}

/// Request payload for updating scalar profile fields on an existing lead via `PUT /leads/{id}`.
///
/// Only scalar profile fields are accepted by `PUT /leads/{id}`. To add emails or phone numbers
/// to an existing lead, call ``LeadsService/addContactChannels(id:_:)``.
public struct UpdateLeadRequest: Sendable, Equatable {
    public var firstName: String?
    public var lastName: String?
    public var title: String?
    public var companyName: String?
    public var companyDomain: String?
    public var linkedInURL: String?
    public var city: String?
    public var state: String?
    public var country: String?
    public var location: String?
    public var leadStatus: String?
    public var notes: String?
    public var extra: [String: AnyCodable]?

    public init(
        firstName: String? = nil,
        lastName: String? = nil,
        title: String? = nil,
        companyName: String? = nil,
        companyDomain: String? = nil,
        linkedInURL: String? = nil,
        city: String? = nil,
        state: String? = nil,
        country: String? = nil,
        location: String? = nil,
        leadStatus: String? = nil,
        notes: String? = nil,
        extra: [String: AnyCodable]? = nil
    ) {
        self.firstName = firstName
        self.lastName = lastName
        self.title = title
        self.companyName = companyName
        self.companyDomain = companyDomain
        self.linkedInURL = linkedInURL
        self.city = city
        self.state = state
        self.country = country
        self.location = location
        self.leadStatus = leadStatus
        self.notes = notes
        self.extra = extra
    }

    internal func toPayload() -> [String: AnyCodable] {
        var payload: [String: AnyCodable] = [:]
        setIfNonEmpty(&payload, "first_name", firstName)
        setIfNonEmpty(&payload, "last_name", lastName)
        setIfNonEmpty(&payload, "title", title)
        setIfNonEmpty(&payload, "company_name", companyName)
        setIfNonEmpty(&payload, "company_domain", companyDomain)
        setIfNonEmpty(&payload, "linkedin_url", linkedInURL)
        setIfNonEmpty(&payload, "city", city)
        setIfNonEmpty(&payload, "state", state)
        setIfNonEmpty(&payload, "country", country)
        setIfNonEmpty(&payload, "location", location)
        setIfNonEmpty(&payload, "lead_status", leadStatus)
        setIfNonEmpty(&payload, "notes", notes)
        mergeExtra(&payload, extra)
        return payload
    }
}

/// Request payload for merging contact channels onto an existing lead via
/// `POST /leads/{id}/contact-channels`.
public struct ContactChannelsRequest: Sendable, Equatable {
    public var emails: [String]?
    public var phones: [String]?
    public var emailEntries: [EmailAddress]?
    public var phoneEntries: [PhoneNumber]?

    public init(
        emails: [String]? = nil,
        phones: [String]? = nil,
        emailEntries: [EmailAddress]? = nil,
        phoneEntries: [PhoneNumber]? = nil
    ) {
        self.emails = emails
        self.phones = phones
        self.emailEntries = emailEntries
        self.phoneEntries = phoneEntries
    }

    internal func toPayload() throws -> [String: AnyCodable] {
        if let emails, !emails.isEmpty, let emailEntries, !emailEntries.isEmpty {
            throw AutotouchError.invalidArgument("specify emails or emailEntries, not both")
        }
        if let phones, !phones.isEmpty, let phoneEntries, !phoneEntries.isEmpty {
            throw AutotouchError.invalidArgument("specify phones or phoneEntries, not both")
        }

        var payload: [String: AnyCodable] = [:]
        if let emails, !emails.isEmpty {
            payload["emails"] = .array(emails.map { .string($0) })
        } else if let emailEntries, !emailEntries.isEmpty {
            payload["emails"] = try encodeToAnyCodable(emailEntries)
        }

        if let phones, !phones.isEmpty {
            payload["phones"] = .array(phones.map { .string($0) })
        } else if let phoneEntries, !phoneEntries.isEmpty {
            payload["phones"] = try encodeToAnyCodable(phoneEntries)
        }

        if payload.isEmpty {
            throw AutotouchError.invalidArgument("provide at least one email or phone contact channel")
        }
        return payload
    }
}

/// Response returned by `POST /leads/{id}/contact-channels`.
public struct ContactChannelsResponse: Sendable, Equatable, Codable {
    public let lead: Lead?
    public let raw: [String: AnyCodable]

    enum CodingKeys: String, CodingKey {
        case lead
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.lead = try container.decodeIfPresent(Lead.self, forKey: .lead)
        self.raw = (try? decoder.singleValueContainer().decode([String: AnyCodable].self)) ?? [:]
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(lead, forKey: .lead)
    }
}

/// Sort specification used by ``QueryLeadsRequest``.
public struct SortSpec: Sendable, Equatable, Codable {
    public var field: String
    public var order: String?

    public init(field: String, order: String? = nil) {
        self.field = field
        self.order = order
    }
}

/// Request payload for querying leads via `POST /leads/query`.
public struct QueryLeadsRequest: Sendable, Equatable {
    public var search: String?
    public var filter: [String: AnyCodable]?
    public var sort: [SortSpec]?
    public var limit: Int
    public var cursor: String?
    public var includeCount: Bool?
    public var includeResearchData: Bool?
    public var visibleColumns: [String]?
    public var extra: [String: AnyCodable]?

    public init(
        search: String? = nil,
        filter: [String: AnyCodable]? = nil,
        sort: [SortSpec]? = nil,
        limit: Int = 25,
        cursor: String? = nil,
        includeCount: Bool? = nil,
        includeResearchData: Bool? = nil,
        visibleColumns: [String]? = nil,
        extra: [String: AnyCodable]? = nil
    ) {
        self.search = search
        self.filter = filter
        self.sort = sort
        self.limit = limit
        self.cursor = cursor
        self.includeCount = includeCount
        self.includeResearchData = includeResearchData
        self.visibleColumns = visibleColumns
        self.extra = extra
    }

    internal func toPayload() throws -> [String: AnyCodable] {
        guard limit >= 1 else {
            throw AutotouchError.invalidArgument("limit must be at least 1")
        }

        var pagination: [String: AnyCodable] = ["limit": .int(limit)]
        if let cursor = cursor?.trimmingCharacters(in: .whitespacesAndNewlines), !cursor.isEmpty {
            pagination["cursor"] = .string(cursor)
        }

        var payload: [String: AnyCodable] = ["pagination": .object(pagination)]
        setIfNonEmpty(&payload, "search", search)
        if let filter {
            payload["filter"] = .object(filter)
        }
        if let sort, !sort.isEmpty {
            payload["sort"] = try encodeToAnyCodable(sort)
        }
        if let includeCount {
            payload["include_count"] = .bool(includeCount)
        }
        if let includeResearchData {
            payload["include_research_data"] = .bool(includeResearchData)
        }
        if let visibleColumns, !visibleColumns.isEmpty {
            payload["visible_columns"] = .array(visibleColumns.map { .string($0) })
        }
        mergeExtra(&payload, extra)
        return payload
    }
}

/// Response returned by `POST /leads/query`.
public struct QueryLeadsResponse: Sendable, Equatable, Codable {
    public let leads: [Lead]
    public let nextCursor: String?
    public let hasMore: Bool
    public let totalCount: Int?

    enum CodingKeys: String, CodingKey {
        case leads
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
        case totalCount = "total_count"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.leads = try container.decodeIfPresent([Lead].self, forKey: .leads) ?? []
        self.nextCursor = try container.decodeIfPresent(String.self, forKey: .nextCursor)
        self.hasMore = try container.decodeIfPresent(Bool.self, forKey: .hasMore) ?? false
        self.totalCount = try container.decodeIfPresent(Int.self, forKey: .totalCount)
    }
}

// MARK: - Companies

/// A company record returned by the Autotouch REST API.
public struct Company: Sendable, Equatable, Codable {
    public let id: String
    public let name: String?
    public let domain: String?
    public let industry: String?
    public let employeeCount: String?
    public let phone: String?
    public let linkedInURL: String?
    public let location: String?
    public let city: String?
    public let state: String?
    public let country: String?
    public let zipCode: String?
    public let timezone: String?
    public let customFields: [String: AnyCodable]?
    public let createdAt: String?
    public let updatedAt: String?
    /// Full decoded JSON object for accessing workspace-specific or additional fields.
    public let raw: [String: AnyCodable]

    enum CodingKeys: String, CodingKey {
        case id
        case legacyID = "_id"
        case name
        case domain
        case industry
        case employeeCount = "employee_count"
        case phone
        case linkedInURL = "linkedin_url"
        case location
        case city
        case state
        case country
        case zipCode = "zip_code"
        case timezone
        case customFields = "custom_fields"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let idValue = try container.decodeIfPresent(String.self, forKey: .id)
        let legacyIDValue = try container.decodeIfPresent(String.self, forKey: .legacyID)
        self.id = (idValue?.isEmpty == false ? idValue : legacyIDValue) ?? ""
        self.name = try container.decodeIfPresent(String.self, forKey: .name)
        self.domain = try container.decodeIfPresent(String.self, forKey: .domain)
        self.industry = try container.decodeIfPresent(String.self, forKey: .industry)
        if let strCount = try? container.decodeIfPresent(String.self, forKey: .employeeCount) {
            self.employeeCount = strCount
        } else if let intCount = try? container.decodeIfPresent(Int.self, forKey: .employeeCount) {
            self.employeeCount = String(intCount)
        } else {
            self.employeeCount = nil
        }
        self.phone = try container.decodeIfPresent(String.self, forKey: .phone)
        self.linkedInURL = try container.decodeIfPresent(String.self, forKey: .linkedInURL)
        self.location = try container.decodeIfPresent(String.self, forKey: .location)
        self.city = try container.decodeIfPresent(String.self, forKey: .city)
        self.state = try container.decodeIfPresent(String.self, forKey: .state)
        self.country = try container.decodeIfPresent(String.self, forKey: .country)
        self.zipCode = try container.decodeIfPresent(String.self, forKey: .zipCode)
        self.timezone = try container.decodeIfPresent(String.self, forKey: .timezone)
        self.customFields = try container.decodeIfPresent([String: AnyCodable].self, forKey: .customFields)
        self.createdAt = try container.decodeIfPresent(String.self, forKey: .createdAt)
        self.updatedAt = try container.decodeIfPresent(String.self, forKey: .updatedAt)
        self.raw = (try? decoder.singleValueContainer().decode([String: AnyCodable].self)) ?? [:]
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encodeIfPresent(name, forKey: .name)
        try container.encodeIfPresent(domain, forKey: .domain)
        try container.encodeIfPresent(industry, forKey: .industry)
        try container.encodeIfPresent(employeeCount, forKey: .employeeCount)
        try container.encodeIfPresent(phone, forKey: .phone)
        try container.encodeIfPresent(linkedInURL, forKey: .linkedInURL)
        try container.encodeIfPresent(location, forKey: .location)
        try container.encodeIfPresent(city, forKey: .city)
        try container.encodeIfPresent(state, forKey: .state)
        try container.encodeIfPresent(country, forKey: .country)
        try container.encodeIfPresent(zipCode, forKey: .zipCode)
        try container.encodeIfPresent(timezone, forKey: .timezone)
        try container.encodeIfPresent(customFields, forKey: .customFields)
        try container.encodeIfPresent(createdAt, forKey: .createdAt)
        try container.encodeIfPresent(updatedAt, forKey: .updatedAt)
    }
}

/// Request payload for creating a company via `POST /companies/`.
///
/// Note that ``employeeCount`` is serialized as a JSON string (`employee_count`), as required
/// by the Autotouch REST API.
public struct CreateCompanyRequest: Sendable, Equatable {
    public var name: String?
    public var domain: String?
    public var industry: String?
    public var employeeCount: String?
    public var phone: String?
    public var linkedInURL: String?
    public var location: String?
    public var city: String?
    public var state: String?
    public var country: String?
    public var zipCode: String?
    public var timezone: String?
    public var customFields: [String: AnyCodable]?
    public var extra: [String: AnyCodable]?

    public init(
        name: String? = nil,
        domain: String? = nil,
        industry: String? = nil,
        employeeCount: String? = nil,
        phone: String? = nil,
        linkedInURL: String? = nil,
        location: String? = nil,
        city: String? = nil,
        state: String? = nil,
        country: String? = nil,
        zipCode: String? = nil,
        timezone: String? = nil,
        customFields: [String: AnyCodable]? = nil,
        extra: [String: AnyCodable]? = nil
    ) {
        self.name = name
        self.domain = domain
        self.industry = industry
        self.employeeCount = employeeCount
        self.phone = phone
        self.linkedInURL = linkedInURL
        self.location = location
        self.city = city
        self.state = state
        self.country = country
        self.zipCode = zipCode
        self.timezone = timezone
        self.customFields = customFields
        self.extra = extra
    }

    internal func toPayload() -> [String: AnyCodable] {
        var payload: [String: AnyCodable] = [:]
        setIfNonEmpty(&payload, "name", name)
        setIfNonEmpty(&payload, "domain", domain)
        setIfNonEmpty(&payload, "industry", industry)
        setIfNonEmpty(&payload, "employee_count", employeeCount)
        setIfNonEmpty(&payload, "phone", phone)
        setIfNonEmpty(&payload, "linkedin_url", linkedInURL)
        setIfNonEmpty(&payload, "location", location)
        setIfNonEmpty(&payload, "city", city)
        setIfNonEmpty(&payload, "state", state)
        setIfNonEmpty(&payload, "country", country)
        setIfNonEmpty(&payload, "zip_code", zipCode)
        setIfNonEmpty(&payload, "timezone", timezone)
        if let customFields {
            payload["custom_fields"] = .object(customFields)
        }
        mergeExtra(&payload, extra)
        return payload
    }
}

/// Request payload for updating mutable fields on an existing company via `PATCH /companies/{id}`.
///
/// Company `domain` is immutable on update and is intentionally omitted from this type.
public struct UpdateCompanyRequest: Sendable, Equatable {
    public var name: String?
    public var industry: String?
    public var employeeCount: String?
    public var phone: String?
    public var linkedInURL: String?
    public var location: String?
    public var city: String?
    public var state: String?
    public var country: String?
    public var zipCode: String?
    public var timezone: String?
    public var extra: [String: AnyCodable]?

    public init(
        name: String? = nil,
        industry: String? = nil,
        employeeCount: String? = nil,
        phone: String? = nil,
        linkedInURL: String? = nil,
        location: String? = nil,
        city: String? = nil,
        state: String? = nil,
        country: String? = nil,
        zipCode: String? = nil,
        timezone: String? = nil,
        extra: [String: AnyCodable]? = nil
    ) {
        self.name = name
        self.industry = industry
        self.employeeCount = employeeCount
        self.phone = phone
        self.linkedInURL = linkedInURL
        self.location = location
        self.city = city
        self.state = state
        self.country = country
        self.zipCode = zipCode
        self.timezone = timezone
        self.extra = extra
    }

    internal func toPayload() -> [String: AnyCodable] {
        var payload: [String: AnyCodable] = [:]
        setIfNonEmpty(&payload, "name", name)
        setIfNonEmpty(&payload, "industry", industry)
        setIfNonEmpty(&payload, "employee_count", employeeCount)
        setIfNonEmpty(&payload, "phone", phone)
        setIfNonEmpty(&payload, "linkedin_url", linkedInURL)
        setIfNonEmpty(&payload, "location", location)
        setIfNonEmpty(&payload, "city", city)
        setIfNonEmpty(&payload, "state", state)
        setIfNonEmpty(&payload, "country", country)
        setIfNonEmpty(&payload, "zip_code", zipCode)
        setIfNonEmpty(&payload, "timezone", timezone)
        mergeExtra(&payload, extra)
        return payload
    }
}

/// Request payload for querying companies via `POST /companies/query`.
public struct QueryCompaniesRequest: Sendable, Equatable {
    public var search: String?
    public var qualifiedOnly: Bool
    public var filter: [String: AnyCodable]?
    public var sort: String?
    public var order: String?
    public var limit: Int
    public var offset: Int?
    public var cursor: String?
    public var includeMemory: Bool?
    public var columns: [String]?
    public var extra: [String: AnyCodable]?

    public init(
        search: String? = nil,
        qualifiedOnly: Bool = false,
        filter: [String: AnyCodable]? = nil,
        sort: String? = nil,
        order: String? = nil,
        limit: Int = 25,
        offset: Int? = nil,
        cursor: String? = nil,
        includeMemory: Bool? = nil,
        columns: [String]? = nil,
        extra: [String: AnyCodable]? = nil
    ) {
        self.search = search
        self.qualifiedOnly = qualifiedOnly
        self.filter = filter
        self.sort = sort
        self.order = order
        self.limit = limit
        self.offset = offset
        self.cursor = cursor
        self.includeMemory = includeMemory
        self.columns = columns
        self.extra = extra
    }

    internal func toPayload() throws -> [String: AnyCodable] {
        guard limit >= 1 else {
            throw AutotouchError.invalidArgument("limit must be at least 1")
        }

        var payload: [String: AnyCodable] = [
            "qualified_only": .bool(qualifiedOnly),
            "limit": .int(limit),
        ]
        setIfNonEmpty(&payload, "search", search)
        if let filter {
            payload["filter"] = .object(filter)
        }
        setIfNonEmpty(&payload, "sort", sort)
        setIfNonEmpty(&payload, "order", order)
        if let offset {
            payload["offset"] = .int(offset)
        }
        if let cursor = cursor?.trimmingCharacters(in: .whitespacesAndNewlines), !cursor.isEmpty {
            payload["cursor"] = .string(cursor)
        }
        if let includeMemory {
            payload["include_memory"] = .bool(includeMemory)
        }
        if let columns, !columns.isEmpty {
            payload["columns"] = .array(columns.map { .string($0) })
        }
        mergeExtra(&payload, extra)
        return payload
    }
}

/// Response returned by `POST /companies/query`.
public struct QueryCompaniesResponse: Sendable, Equatable, Codable {
    public let companies: [Company]
    public let nextCursor: String?
    public let hasMore: Bool
    public let totalCount: Int?
    public let total: Int?

    enum CodingKeys: String, CodingKey {
        case companies
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
        case totalCount = "total_count"
        case total
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.companies = try container.decodeIfPresent([Company].self, forKey: .companies) ?? []
        self.nextCursor = try container.decodeIfPresent(String.self, forKey: .nextCursor)
        self.hasMore = try container.decodeIfPresent(Bool.self, forKey: .hasMore) ?? false
        self.totalCount = try container.decodeIfPresent(Int.self, forKey: .totalCount)
        self.total = try container.decodeIfPresent(Int.self, forKey: .total)
    }
}

// MARK: - Canonical Delete

/// Canonical selection payload used for delete endpoints (`POST /leads/delete`, `POST /companies/delete`).
public struct Selection: Sendable, Equatable, Codable {
    public let mode: String
    public let ids: [String]

    public init(mode: String = "ids", ids: [String]) {
        self.mode = mode
        self.ids = ids
    }
}

/// Canonical request body for `POST /leads/delete` and `POST /companies/delete`.
///
/// Serializes as `{"selection":{"mode":"ids","ids":[...]}}`.
public struct DeleteRequest: Sendable, Equatable, Codable {
    public let selection: Selection

    public init(selection: Selection) {
        self.selection = selection
    }

    public init(ids: [String]) {
        self.selection = Selection(mode: "ids", ids: ids)
    }
}

/// Response returned by `POST /leads/delete` and `POST /companies/delete`.
public struct DeleteResponse: Sendable, Equatable, Codable {
    public let success: Bool?
    public let status: String?
    public let jobID: String?
    public let taskID: String?
    public let operationRunID: String?
    public let matchedCount: Int?
    public let queuedCount: Int?
    public let deletedCount: Int?
    public let message: String?
    public let raw: [String: AnyCodable]

    enum CodingKeys: String, CodingKey {
        case success
        case status
        case jobID = "job_id"
        case taskID = "task_id"
        case operationRunID = "operation_run_id"
        case matchedCount = "matched_count"
        case queuedCount = "queued_count"
        case deletedCount = "deleted_count"
        case message
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.success = try container.decodeIfPresent(Bool.self, forKey: .success)
        self.status = try container.decodeIfPresent(String.self, forKey: .status)
        self.jobID = try container.decodeIfPresent(String.self, forKey: .jobID)
        self.taskID = try container.decodeIfPresent(String.self, forKey: .taskID)
        self.operationRunID = try container.decodeIfPresent(String.self, forKey: .operationRunID)
        self.matchedCount = try container.decodeIfPresent(Int.self, forKey: .matchedCount)
        self.queuedCount = try container.decodeIfPresent(Int.self, forKey: .queuedCount)
        self.deletedCount = try container.decodeIfPresent(Int.self, forKey: .deletedCount)
        self.message = try container.decodeIfPresent(String.self, forKey: .message)
        self.raw = (try? decoder.singleValueContainer().decode([String: AnyCodable].self)) ?? [:]
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(success, forKey: .success)
        try container.encodeIfPresent(status, forKey: .status)
        try container.encodeIfPresent(jobID, forKey: .jobID)
        try container.encodeIfPresent(taskID, forKey: .taskID)
        try container.encodeIfPresent(operationRunID, forKey: .operationRunID)
        try container.encodeIfPresent(matchedCount, forKey: .matchedCount)
        try container.encodeIfPresent(queuedCount, forKey: .queuedCount)
        try container.encodeIfPresent(deletedCount, forKey: .deletedCount)
        try container.encodeIfPresent(message, forKey: .message)
    }
}

// MARK: - Internal Helpers

private func setIfNonEmpty(_ payload: inout [String: AnyCodable], _ key: String, _ value: String?) {
    if let value, !value.isEmpty {
        payload[key] = .string(value)
    }
}

private func mergeExtra(_ payload: inout [String: AnyCodable], _ extra: [String: AnyCodable]?) {
    guard let extra else { return }
    for (key, value) in extra {
        payload[key] = value
    }
}

private func encodeToAnyCodable<T: Encodable>(_ value: T) throws -> AnyCodable {
    let data: Data
    do {
        data = try JSONEncoder().encode(value)
    } catch {
        throw AutotouchError.encodingError(error.localizedDescription)
    }
    do {
        return try JSONDecoder().decode(AnyCodable.self, from: data)
    } catch {
        throw AutotouchError.encodingError(error.localizedDescription)
    }
}
