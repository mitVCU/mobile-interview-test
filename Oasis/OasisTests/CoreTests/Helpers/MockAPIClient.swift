import Foundation
@testable import Oasis

/// `APIClient` test double. Stages a typed value (or thrown error) per call;
/// view-model tests assert against captured endpoints and call counts.
///
/// `send` / `sendLossyArray` are generic, so we erase the staged value as
/// `Any` and cast on the way out. A wrong-type stage is a test-author bug —
/// `fatalError` makes it obvious instead of silently returning garbage.
actor MockAPIClient: APIClient {

    private(set) var sendCallCount = 0
    private(set) var sendLossyArrayCallCount = 0
    private(set) var capturedEndpoints: [Endpoint] = []

    private var sendValue: Any?
    private var sendError: Error?
    private var lossyValue: Any?
    private var lossyError: Error?
    private var artificialDelay: Duration = .zero

    func setSendResult<T: Sendable>(_ value: T) {
        sendValue = value
        sendError = nil
    }

    func setSendFailure(_ error: Error) {
        sendError = error
        sendValue = nil
    }

    func setLossyResult<T: Sendable>(_ value: [T]) {
        lossyValue = value
        lossyError = nil
    }

    func setLossyFailure(_ error: Error) {
        lossyError = error
        lossyValue = nil
    }

    func setDelay(_ delay: Duration) {
        artificialDelay = delay
    }

    func send<T: Decodable & Sendable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        sendCallCount += 1
        capturedEndpoints.append(endpoint)
        if artificialDelay > .zero {
            try await Task.sleep(for: artificialDelay)
        }
        if let error = sendError { throw error }
        guard let value = sendValue as? T else {
            fatalError("MockAPIClient.send not configured for \(T.self) (have \(String(describing: sendValue)))")
        }
        return value
    }

    func sendLossyArray<T: Decodable & Sendable>(_ endpoint: Endpoint, of type: T.Type) async throws -> [T] {
        sendLossyArrayCallCount += 1
        capturedEndpoints.append(endpoint)
        if artificialDelay > .zero {
            try await Task.sleep(for: artificialDelay)
        }
        if let error = lossyError { throw error }
        guard let value = lossyValue as? [T] else {
            fatalError("MockAPIClient.sendLossyArray not configured for [\(T.self)] (have \(String(describing: lossyValue)))")
        }
        return value
    }
}
