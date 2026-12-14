import Foundation

/// Errors returned by ``AutotouchClient`` and its resource services.
public enum AutotouchError: Error, LocalizedError, Sendable {
    /// No API key was provided or `AUTOTOUCH_API_KEY` was unset/empty.
    case missingAPIKey
    /// The configured base URL or constructed endpoint URL is invalid.
    case invalidURL(String)
    /// A caller-supplied argument failed client-side validation.
    case invalidArgument(String)
    /// The HTTP transport returned a non-HTTP or malformed response.
    case invalidResponse
    /// The Autotouch REST API returned an HTTP 4xx or 5xx error response.
    case apiError(statusCode: Int, message: String, body: AnyCodable?, rawBody: Data)
    /// Failed to JSON-encode a request payload.
    case encodingError(String)
    /// Failed to JSON-decode an API response payload.
    case decodingError(String)
    /// The underlying network transport threw an error.
    case transportError(String)

    /// The HTTP status code if this error is an ``apiError(statusCode:message:body:rawBody:)``.
    public var statusCode: Int? {
        if case .apiError(let code, _, _, _) = self {
            return code
        }
        return nil
    }

    /// Returns `true` when the API rejected authentication (HTTP 401).
    public var isAuthError: Bool {
        statusCode == 401
    }

    /// Returns `true` when the API key lacks the required scope or permission (HTTP 403).
    public var isForbidden: Bool {
        statusCode == 403
    }

    /// Returns `true` when the requested resource was not found (HTTP 404).
    public var isNotFound: Bool {
        statusCode == 404
    }

    /// Returns `true` when the request failed validation (HTTP 400 or 422).
    public var isValidationError: Bool {
        statusCode == 400 || statusCode == 422
    }

    /// Returns `true` when the request was rate-limited (HTTP 429).
    public var isRateLimited: Bool {
        statusCode == 429
    }

    /// Returns `true` when the API returned an HTTP 5xx server error.
    public var isServerError: Bool {
        guard let code = statusCode else { return false }
        return (500..<600).contains(code)
    }

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "autotouch: missing API key; pass an apiKey to AutotouchClient or set AUTOTOUCH_API_KEY"
        case .invalidURL(let url):
            return "autotouch: invalid URL: \(url)"
        case .invalidArgument(let message):
            return "autotouch: invalid argument: \(message)"
        case .invalidResponse:
            return "autotouch: received a non-HTTP response"
        case .apiError(let statusCode, let message, _, _):
            if message.isEmpty {
                return "autotouch: HTTP \(statusCode)"
            }
            return "autotouch: HTTP \(statusCode): \(message)"
        case .encodingError(let message):
            return "autotouch: failed to encode request: \(message)"
        case .decodingError(let message):
            return "autotouch: failed to decode response: \(message)"
        case .transportError(let message):
            return "autotouch: transport error: \(message)"
        }
    }

    internal static func extractMessage(statusCode: Int, body: AnyCodable?, rawBody: Data) -> String {
        if let object = body?.objectValue {
            if let detail = object["detail"], let extracted = extractDetailMessage(detail), !extracted.isEmpty {
                return extracted
            }
            for key in ["message", "error"] {
                if let text = object[key]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
                    return text
                }
            }
        } else if let text = body?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
            return text
        } else if let rawText = String(data: rawBody, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !rawText.isEmpty {
            return rawText
        }

        return "request failed with status \(statusCode)"
    }

    private static func extractDetailMessage(_ detail: AnyCodable) -> String? {
        switch detail {
        case .string(let text):
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        case .array(let items):
            let parts = items.compactMap { item -> String? in
                guard let msg = item.objectValue?["msg"]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
                      !msg.isEmpty
                else {
                    return nil
                }
                return msg
            }
            return parts.isEmpty ? nil : parts.joined(separator: "; ")
        case .object(let dict):
            for key in ["message", "error", "detail"] {
                if let text = dict[key]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
                    return text
                }
            }
            return nil
        default:
            return nil
        }
    }
}
