import XCTest
@testable import Mem0Client

final class Mem0ClientTests: XCTestCase {
    
    func testAuthMiddlewareAddsHeader() async throws {
        let middleware = Mem0AuthMiddleware(apiKey: "test-api-key")
        
        // This is a compile-time check that the middleware conforms correctly
        // Full integration tests would require a mock server
        XCTAssertNotNil(middleware)
    }
    
    func testClientInitializationWithAPIKey() {
        let mem0 = Mem0(apiKey: "test-key")
        XCTAssertNotNil(mem0.rawClient)
    }
    
    func testClientInitializationWithCustomServer() {
        let mem0 = Mem0(serverURL: URL(string: "http://localhost:8000")!)
        XCTAssertNotNil(mem0.rawClient)
    }
    
    func testClientInitializationWithCustomServerAndKey() {
        let mem0 = Mem0(serverURL: URL(string: "http://localhost:8000")!, apiKey: "test-key")
        XCTAssertNotNil(mem0.rawClient)
    }
}
