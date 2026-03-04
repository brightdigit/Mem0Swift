import Foundation
import OpenAPIRuntime
import OpenAPIURLSession
import HTTPTypes

// MARK: - Authentication Middleware

/// Middleware that adds Token authentication to all requests
public struct Mem0AuthMiddleware: ClientMiddleware {
    private let apiKey: String
    
    public init(apiKey: String) {
        self.apiKey = apiKey
    }
    
    public func intercept(
        _ request: HTTPRequest,
        body: HTTPBody?,
        baseURL: URL,
        operationID: String,
        next: (HTTPRequest, HTTPBody?, URL) async throws -> (HTTPResponse, HTTPBody?)
    ) async throws -> (HTTPResponse, HTTPBody?) {
        var request = request
        request.headerFields[.authorization] = "Token \(apiKey)"
        return try await next(request, body, baseURL)
    }
}

// MARK: - Mem0 Client Wrapper

/// A convenience wrapper around the generated Mem0 API client
public struct Mem0 {
    private let client: Client
    
    /// Initialize with API key for the hosted Platform (api.mem0.ai)
    /// - Parameters:
    ///   - apiKey: Your Mem0 API key from https://app.mem0.ai/dashboard/api-keys
    ///   - orgId: Optional organization ID
    ///   - projectId: Optional project ID
    public init(apiKey: String, orgId: String? = nil, projectId: String? = nil) {
        self.client = Client(
            serverURL: URL(string: "https://api.mem0.ai/")!,
            transport: URLSessionTransport(),
            middlewares: [Mem0AuthMiddleware(apiKey: apiKey)]
        )
    }
    
    /// Initialize with a custom server URL (for self-hosted instances)
    /// - Parameters:
    ///   - serverURL: The base URL of your Mem0 server
    ///   - apiKey: Optional API key (self-hosted may not require auth)
    public init(serverURL: URL, apiKey: String? = nil) {
        var middlewares: [any ClientMiddleware] = []
        if let apiKey {
            middlewares.append(Mem0AuthMiddleware(apiKey: apiKey))
        }
        self.client = Client(
            serverURL: serverURL,
            transport: URLSessionTransport(),
            middlewares: middlewares
        )
    }
    
    /// Access the underlying generated client for advanced usage
    public var rawClient: Client { client }
}

// MARK: - Memory Operations

extension Mem0 {
    
    /// Add memories from a conversation
    /// - Parameters:
    ///   - messages: Array of conversation messages
    ///   - userId: User ID to associate memories with
    ///   - agentId: Optional agent ID
    ///   - metadata: Optional metadata dictionary
    /// - Returns: The add memories response with extracted facts
    public func add(
        messages: [[String: String]],
        userId: String? = nil,
        agentId: String? = nil,
        metadata: [String: String]? = nil
    ) async throws -> Operations.memories_create.Output {
        // Build the request using the generated types
        let input = Operations.memories_create.Input(
            body: .json(.init(
                messages: messages.map { msg in
                    .init(additionalProperties: .init(
                        msg.mapValues { .init(value1: $0) }
                    ))
                },
                agent_id: agentId,
                user_id: userId,
                metadata: metadata.map { .init(additionalProperties: .init()) }
            ))
        )
        return try await client.memories_create(input)
    }
    
    /// Search memories using semantic similarity
    /// - Parameters:
    ///   - query: Search query string
    ///   - userId: Filter by user ID
    ///   - agentId: Filter by agent ID
    ///   - limit: Maximum number of results (default: 10)
    /// - Returns: Array of matching memories
    public func search(
        query: String,
        userId: String? = nil,
        agentId: String? = nil,
        limit: Int = 10
    ) async throws -> Operations.memories_search.Output {
        let input = Operations.memories_search.Input(
            body: .json(.init(
                query: query,
                agent_id: agentId,
                user_id: userId,
                top_k: limit
            ))
        )
        return try await client.memories_search(input)
    }
    
    /// Get all memories for a user or agent
    /// - Parameters:
    ///   - userId: Filter by user ID
    ///   - agentId: Filter by agent ID
    ///   - page: Page number (default: 1)
    ///   - pageSize: Results per page (default: 100)
    /// - Returns: Array of memories
    public func getAll(
        userId: String? = nil,
        agentId: String? = nil,
        page: Int = 1,
        pageSize: Int = 100
    ) async throws -> Operations.memories_list.Output {
        let input = Operations.memories_list.Input(
            query: .init(
                user_id: userId,
                agent_id: agentId,
                page: page,
                page_size: pageSize
            )
        )
        return try await client.memories_list(input)
    }
    
    /// Get a specific memory by ID
    /// - Parameter memoryId: The memory's unique identifier
    /// - Returns: The memory details
    public func get(memoryId: String) async throws -> Operations.memories_read.Output {
        let input = Operations.memories_read.Input(
            path: .init(memory_id: memoryId)
        )
        return try await client.memories_read(input)
    }
    
    /// Update a memory's content
    /// - Parameters:
    ///   - memoryId: The memory's unique identifier
    ///   - text: New text content for the memory
    /// - Returns: The updated memory
    public func update(memoryId: String, text: String) async throws -> Operations.memories_update.Output {
        let input = Operations.memories_update.Input(
            path: .init(memory_id: memoryId),
            body: .json(.init(text: text))
        )
        return try await client.memories_update(input)
    }
    
    /// Delete a specific memory
    /// - Parameter memoryId: The memory's unique identifier
    public func delete(memoryId: String) async throws -> Operations.memories_delete_2.Output {
        let input = Operations.memories_delete_2.Input(
            path: .init(memory_id: memoryId)
        )
        return try await client.memories_delete_2(input)
    }
    
    /// Delete all memories for a user or agent
    /// - Parameters:
    ///   - userId: Delete all memories for this user
    ///   - agentId: Delete all memories for this agent
    public func deleteAll(
        userId: String? = nil,
        agentId: String? = nil
    ) async throws -> Operations.memories_delete.Output {
        let input = Operations.memories_delete.Input(
            query: .init(
                user_id: userId,
                agent_id: agentId
            )
        )
        return try await client.memories_delete(input)
    }
    
    /// Get the history of changes for a memory
    /// - Parameter memoryId: The memory's unique identifier
    /// - Returns: Array of history entries
    public func history(memoryId: String) async throws -> Operations.memories_history_list.Output {
        let input = Operations.memories_history_list.Input(
            path: .init(memory_id: memoryId)
        )
        return try await client.memories_history_list(input)
    }
}

// MARK: - Entity Operations

extension Mem0 {
    
    /// List all entities (users, agents, apps, runs)
    public func listEntities(
        orgId: String? = nil,
        projectId: String? = nil
    ) async throws -> Operations.entities_list.Output {
        let input = Operations.entities_list.Input(
            query: .init(
                org_id: orgId,
                project_id: projectId
            )
        )
        return try await client.entities_list(input)
    }
    
    /// Delete an entity and all its memories
    /// - Parameters:
    ///   - entityType: Type of entity (user, agent, app, run)
    ///   - entityId: The entity's unique identifier
    public func deleteEntity(
        entityType: Operations.entities_delete.Input.Path.entity_typePayload,
        entityId: String
    ) async throws -> Operations.entities_delete.Output {
        let input = Operations.entities_delete.Input(
            path: .init(
                entity_type: entityType,
                entity_id: entityId
            )
        )
        return try await client.entities_delete(input)
    }
}
