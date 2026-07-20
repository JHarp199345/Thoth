import Foundation

public struct PolicyChangeSuggestion: Codable, Identifiable, Sendable {
    public let id: UUID
    public let field: String
    public let recommendation: String
    public let reason: String

    public init(field: String, recommendation: String, reason: String) {
        self.id = UUID()
        self.field = field
        self.recommendation = recommendation
        self.reason = reason
    }

    private enum CodingKeys: String, CodingKey { case field, recommendation, reason }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID()
        self.field = try values.decode(String.self, forKey: .field)
        self.recommendation = try values.decode(String.self, forKey: .recommendation)
        self.reason = try values.decode(String.self, forKey: .reason)
    }

    public func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(field, forKey: .field)
        try values.encode(recommendation, forKey: .recommendation)
        try values.encode(reason, forKey: .reason)
    }
}

public struct LocalPlanningAdvice: Codable, Sendable {
    public let summary: String
    public let questions: [String]
    public let suggestedChanges: [PolicyChangeSuggestion]
    public let risks: [String]
}

public enum LocalPlannerError: LocalizedError {
    case unavailable
    case malformedResponse

    public var errorDescription: String? {
        switch self {
        case .unavailable: "The selected local model is unavailable. Start Ollama and make sure qwen3.6:27b is installed."
        case .malformedResponse: "The local model returned a response Thoth could not understand. No policy was changed."
        }
    }
}

public enum LocalModelProviderKind: String, Codable, CaseIterable, Sendable {
    case ollama
    case openAICompatible

    public var displayName: String {
        switch self {
        case .ollama: "Ollama"
        case .openAICompatible: "OpenAI-compatible (LM Studio, etc.)"
        }
    }
}

public struct LocalModelProvider: Codable, Sendable {
    public var kind: LocalModelProviderKind
    public var endpoint: String
    public var model: String

    public init(kind: LocalModelProviderKind, endpoint: String, model: String) {
        self.kind = kind
        self.endpoint = endpoint
        self.model = model
    }

    public static let ollamaQwen = LocalModelProvider(kind: .ollama, endpoint: "http://127.0.0.1:11434/api/chat", model: "qwen3.6:27b")
    public static let lmStudioDefault = LocalModelProvider(kind: .openAICompatible, endpoint: "http://127.0.0.1:1234/v1/chat/completions", model: "local-model")
}

/// A deliberately narrow local-model client. It can propose policy changes but never saves or applies them.
public struct LocalPlanner: Sendable {
    public init() {}

    public func advise(on policy: ProjectConstitution, userNotes: String, provider: LocalModelProvider = .ollamaQwen) async throws -> LocalPlanningAdvice {
        guard let endpoint = URL(string: provider.endpoint) else { throw LocalPlannerError.unavailable }
        let policyJSON = try JSONEncoder().encode(policy)
        let policyText = String(decoding: policyJSON, as: UTF8.self)
        let system = """
        You are Thoth's local planning assistant. You help a person decide how to organize one project.
        You may recommend an editable project-policy change, but you may not claim to move, delete, rename, save, execute, or inspect files beyond the supplied policy facts. Do not give shell commands.
        Return JSON only with exactly these keys: summary (string), questions (array of strings), suggestedChanges (array of objects with field, recommendation, reason), risks (array of strings). Keep suggestions concrete and conservative. Use no more than 3 questions, 3 suggested changes, and 3 risks. Keep every string under 25 words.
        """
        let user = "Current draft policy JSON:\n\(policyText)\n\nUser's planning notes:\n\(userNotes)"
        let responseText: String
        switch provider.kind {
        case .ollama:
            let requestBody = OllamaChatRequest(
                model: provider.model,
                messages: [.init(role: "system", content: system), .init(role: "user", content: user)],
                stream: false,
                think: false,
                format: "json",
                options: .init(temperature: 0.2, numPredict: 400)
            )
            responseText = try await postJSON(requestBody, to: endpoint, decode: OllamaChatResponse.self).message.content
        case .openAICompatible:
            let requestBody = OpenAIChatRequest(
                model: provider.model,
                messages: [.init(role: "system", content: system), .init(role: "user", content: user)],
                temperature: 0.2,
                maxTokens: 400,
                responseFormat: .init(type: "json_object")
            )
            responseText = try await postJSON(requestBody, to: endpoint, decode: OpenAIChatResponse.self).choices.first?.message.content ?? ""
        }

        guard let responseData = responseText.data(using: .utf8) else { throw LocalPlannerError.malformedResponse }
        do { return try JSONDecoder().decode(LocalPlanningAdvice.self, from: responseData) }
        catch { throw LocalPlannerError.malformedResponse }
    }

    private func postJSON<Request: Encodable, Response: Decodable>(_ body: Request, to endpoint: URL, decode: Response.Type) async throws -> Response {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { throw LocalPlannerError.unavailable }
        return try JSONDecoder().decode(Response.self, from: data)
    }
}

private struct OllamaChatRequest: Codable, Sendable {
    struct Message: Codable, Sendable { let role: String; let content: String }
    struct Options: Codable, Sendable { let temperature: Double; let numPredict: Int
        enum CodingKeys: String, CodingKey { case temperature; case numPredict = "num_predict" }
    }
    let model: String
    let messages: [Message]
    let stream: Bool
    let think: Bool
    let format: String
    let options: Options
}

private struct OllamaChatResponse: Codable, Sendable {
    struct Message: Codable, Sendable { let content: String }
    let message: Message
}

private struct OpenAIChatRequest: Codable, Sendable {
    struct Message: Codable, Sendable { let role: String; let content: String }
    struct ResponseFormat: Codable, Sendable { let type: String }
    let model: String
    let messages: [Message]
    let temperature: Double
    let maxTokens: Int
    let responseFormat: ResponseFormat
    enum CodingKeys: String, CodingKey { case model, messages, temperature; case maxTokens = "max_tokens"; case responseFormat = "response_format" }
}

private struct OpenAIChatResponse: Codable, Sendable {
    struct Choice: Codable, Sendable {
        struct Message: Codable, Sendable { let content: String }
        let message: Message
    }
    let choices: [Choice]
}
