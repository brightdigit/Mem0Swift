import Foundation
import Mem0Client

// MARK: - Celestra Preference Tracker

/// Tracks reading preferences anonymously via Mem0.
/// Mem0's LLM extracts and matches preferences automatically.
public actor CelestraPreferences {
    private let mem0: Mem0
    private let visitorId: String
    
    /// Initialize with anonymous visitor ID
    /// - Parameters:
    ///   - apiKey: Mem0 API key
    ///   - visitorId: Anonymous identifier (UUID recommended)
    public init(apiKey: String, visitorId: String) {
        self.mem0 = Mem0(apiKey: apiKey)
        self.visitorId = visitorId
    }
    
    // MARK: - Record Events
    
    /// Record a feed subscription
    public func subscribed(to feed: String, category: String? = nil) async {
        var text = "Subscribed to feed: \(feed)"
        if let category {
            text += " (category: \(category))"
        }
        try? await record(text)
    }
    
    /// Record an unsubscribe
    public func unsubscribed(from feed: String) async {
        try? await record("Unsubscribed from feed: \(feed)")
    }
    
    /// Record article read
    public func read(
        article: String,
        feed: String,
        topics: [String] = [],
        dwellTime: TimeInterval? = nil
    ) async {
        var text = "Read article '\(article)' from \(feed)"
        if !topics.isEmpty {
            text += ". Topics: \(topics.joined(separator: ", "))"
        }
        if let dwell = dwellTime {
            let engagement = dwell > 120 ? "read thoroughly" : dwell > 30 ? "read" : "skimmed"
            text += ". Engagement: \(engagement)"
        }
        try? await record(text)
    }
    
    /// Record article skip/ignore
    public func skipped(article: String, topics: [String] = []) async {
        var text = "Skipped article '\(article)'"
        if !topics.isEmpty {
            text += " about \(topics.joined(separator: ", "))"
        }
        try? await record(text)
    }
    
    /// Record article saved/bookmarked
    public func saved(article: String, topics: [String] = []) async {
        var text = "Saved article '\(article)'"
        if !topics.isEmpty {
            text += " about \(topics.joined(separator: ", "))"
        }
        try? await record(text)
    }
    
    // MARK: - Query Preferences
    
    /// Get topics this user is interested in
    public func interests() async -> [String] {
        await search("topics and subjects this user is most interested in")
    }
    
    /// Get topics this user ignores or dislikes
    public func disinterests() async -> [String] {
        await search("topics this user skips, ignores, or seems uninterested in")
    }
    
    /// Check if user would likely be interested in given topics
    public func relevance(of topics: [String]) async -> [String] {
        await search("how interested is this user in: \(topics.joined(separator: ", "))")
    }
    
    /// Get feed preferences
    public func feedPreferences() async -> [String] {
        await search("feeds and sources this user prefers or engages with most")
    }
    
    /// General preference query
    public func query(_ question: String) async -> [String] {
        await search(question)
    }
    
    // MARK: - Data Management
    
    /// Delete all stored preferences (GDPR/privacy compliance)
    public func reset() async throws {
        try await mem0.deleteAll(userId: visitorId)
    }
    
    // MARK: - Private
    
    private func record(_ text: String) async throws {
        _ = try await mem0.add(
            messages: [["role": "user", "content": text]],
            userId: visitorId
        )
    }
    
    private func search(_ query: String) async -> [String] {
        do {
            let response = try await mem0.search(
                query: query,
                userId: visitorId,
                limit: 10
            )
            return extractMemories(from: response)
        } catch {
            return []
        }
    }
    
    private func extractMemories(from response: Operations.memories_search.Output) -> [String] {
        guard case .ok(let okResponse) = response,
              case .json(let memories) = okResponse.body else {
            return []
        }
        return memories.compactMap { $0.memory }
    }
}

// MARK: - Anonymous ID Helper

public enum AnonymousVisitor {
    private static let key = "com.celestra.visitorId"
    
    /// Get or create a persistent anonymous visitor ID
    public static var id: String {
        if let existing = UserDefaults.standard.string(forKey: key) {
            return existing
        }
        let new = UUID().uuidString
        UserDefaults.standard.set(new, forKey: key)
        return new
    }
    
    /// Reset visitor ID (creates new anonymous identity)
    public static func reset() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
