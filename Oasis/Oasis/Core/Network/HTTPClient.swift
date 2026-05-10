import Foundation

/// Thin transport. Endpoints emit fully-formed `URLRequest`s; the client just
/// executes them and returns response bytes. Decoding lives in the repository.
protocol HTTPClient {
    func send(_ request: URLRequest) async throws -> Data
}
