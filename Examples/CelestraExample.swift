// MARK: - Example: Celestra Integration

import SwiftUI
import Mem0Client

// MARK: - Setup

@main
struct CelestraApp: App {
    // Initialize once at app launch
    private let preferences = CelestraPreferences(
        apiKey: ProcessInfo.processInfo.environment["MEM0_API_KEY"] ?? "",
        visitorId: AnonymousVisitor.id
    )
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.preferences, preferences)
        }
    }
}

// MARK: - Environment Key

struct PreferencesKey: EnvironmentKey {
    static let defaultValue: CelestraPreferences? = nil
}

extension EnvironmentValues {
    var preferences: CelestraPreferences? {
        get { self[PreferencesKey.self] }
        set { self[PreferencesKey.self] = newValue }
    }
}

// MARK: - Recording Preferences (fire and forget)

struct ArticleView: View {
    let article: Article
    @Environment(\.preferences) private var preferences
    @State private var appeared = Date()
    
    var body: some View {
        ScrollView {
            Text(article.content)
        }
        .onDisappear {
            // Record read with dwell time
            let dwellTime = Date().timeIntervalSince(appeared)
            Task {
                await preferences?.read(
                    article: article.title,
                    feed: article.feedName,
                    topics: article.tags,
                    dwellTime: dwellTime
                )
            }
        }
        .toolbar {
            Button("Save") {
                Task {
                    await preferences?.saved(
                        article: article.title,
                        topics: article.tags
                    )
                }
            }
        }
    }
}

struct FeedListView: View {
    @Environment(\.preferences) private var preferences
    
    func subscribe(to feed: Feed) {
        // ... add to subscriptions ...
        
        Task {
            await preferences?.subscribed(
                to: feed.title,
                category: feed.category
            )
        }
    }
    
    func unsubscribe(from feed: Feed) {
        // ... remove from subscriptions ...
        
        Task {
            await preferences?.unsubscribed(from: feed.title)
        }
    }
}

// MARK: - Using Preferences for Recommendations

struct RecommendationsView: View {
    @Environment(\.preferences) private var preferences
    @State private var interests: [String] = []
    @State private var suggestedFeeds: [Feed] = []
    
    var body: some View {
        List {
            Section("Your Interests") {
                ForEach(interests, id: \.self) { interest in
                    Text(interest)
                }
            }
            
            Section("Suggested Feeds") {
                ForEach(suggestedFeeds) { feed in
                    FeedRow(feed: feed)
                }
            }
        }
        .task {
            await loadRecommendations()
        }
    }
    
    private func loadRecommendations() async {
        guard let preferences else { return }
        
        // Get user's interests from Mem0
        interests = await preferences.interests()
        
        // Use interests to find matching feeds
        // (This part would query your feed catalog)
        suggestedFeeds = await FeedCatalog.shared.search(
            matching: interests
        )
    }
}

// MARK: - Smart Article Ranking

class ArticleRanker {
    private let preferences: CelestraPreferences
    
    init(preferences: CelestraPreferences) {
        self.preferences = preferences
    }
    
    /// Rank articles by predicted user interest
    func rank(_ articles: [Article]) async -> [Article] {
        // Get user's interests and disinterests
        async let interests = preferences.interests()
        async let disinterests = preferences.disinterests()
        
        let (likes, dislikes) = await (interests, disinterests)
        let likeSet = Set(likes.map { $0.lowercased() })
        let dislikeSet = Set(dislikes.map { $0.lowercased() })
        
        // Score each article
        let scored = articles.map { article -> (Article, Int) in
            var score = 0
            for tag in article.tags {
                let lower = tag.lowercased()
                if likeSet.contains(where: { lower.contains($0) || $0.contains(lower) }) {
                    score += 10
                }
                if dislikeSet.contains(where: { lower.contains($0) || $0.contains(lower) }) {
                    score -= 5
                }
            }
            return (article, score)
        }
        
        return scored
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }
}

// MARK: - Privacy Controls

struct PrivacySettingsView: View {
    @Environment(\.preferences) private var preferences
    @State private var showingResetConfirmation = false
    
    var body: some View {
        Form {
            Section {
                Text("Celestra learns your reading preferences to improve recommendations. This data is anonymous and not linked to your identity.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Section {
                Button("View My Anonymous ID") {
                    // Show the anonymous UUID
                    print(AnonymousVisitor.id)
                }
                
                Button("Reset All Preferences", role: .destructive) {
                    showingResetConfirmation = true
                }
            }
        }
        .confirmationDialog(
            "Reset Preferences?",
            isPresented: $showingResetConfirmation
        ) {
            Button("Reset", role: .destructive) {
                Task {
                    try? await preferences?.reset()
                    AnonymousVisitor.reset()
                }
            }
        } message: {
            Text("This will delete all learned preferences and create a new anonymous identity.")
        }
    }
}

// MARK: - Stub Types (for compilation)

struct Article: Identifiable {
    let id: UUID
    let title: String
    let content: String
    let feedName: String
    let tags: [String]
}

struct Feed: Identifiable {
    let id: UUID
    let title: String
    let category: String
}

struct FeedRow: View {
    let feed: Feed
    var body: some View { Text(feed.title) }
}

struct ContentView: View {
    var body: some View { Text("Celestra") }
}

enum FeedCatalog {
    static let shared = FeedCatalog.self
    static func search(matching: [String]) async -> [Feed] { [] }
}
