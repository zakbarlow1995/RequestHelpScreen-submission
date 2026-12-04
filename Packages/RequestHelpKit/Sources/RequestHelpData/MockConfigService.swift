import Foundation
import RequestHelpCore

public enum MockConfigServiceError: Error, Equatable, Sendable {
    case noResponse
    case unavailable
}

/// The delay mechanism used by `MockConfigService`. Tests can inject an
/// immediate sleeper; the default uses `Task.sleep`.
public protocol AsyncSleeper: Sendable {
    func sleep(for duration: Duration) async throws
}

public struct TaskSleeper: AsyncSleeper {
    public init() {}

    public func sleep(for duration: Duration) async throws {
        try await Task.sleep(for: duration)
    }
}

/// A config service for the demo app and tests.
///
/// Each response carries the raw JSON and a delay, so overlapping refreshes can
/// be scripted (for example v8 after one second, then v6 after three). When the
/// queue is empty the most recent response is served again, which makes pull to
/// refresh behave like a real service that keeps returning the current version.
public actor MockConfigService: ConfigService {
    public struct Response: Sendable {
        public enum Payload: Sendable {
            case data(Data)
            case failure(MockConfigServiceError)
        }

        public let payload: Payload
        public let delay: Duration

        public init(payload: Payload, delay: Duration = .zero) {
            self.payload = payload
            self.delay = delay
        }

        public static func data(_ data: Data, delay: Duration = .zero) -> Response {
            Response(payload: .data(data), delay: delay)
        }

        public static func failure(
            _ error: MockConfigServiceError = .unavailable,
            delay: Duration = .zero
        ) -> Response {
            Response(payload: .failure(error), delay: delay)
        }
    }

    private var queued: [Response] = []
    private var lastResponse: Response?
    private let sleeper: any AsyncSleeper

    public init(
        responses: [Response] = [],
        sleeper: any AsyncSleeper = TaskSleeper()
    ) {
        self.queued = responses
        self.sleeper = sleeper
    }

    public func enqueue(_ response: Response) {
        queued.append(response)
    }

    public func replaceQueue(with responses: [Response]) {
        queued = responses
        lastResponse = nil
    }

    public func reset() {
        queued.removeAll()
        lastResponse = nil
    }

    public func fetchConfigData() async throws -> Data {
        let response: Response
        if queued.isEmpty {
            guard let lastResponse else { throw MockConfigServiceError.noResponse }
            response = lastResponse
        } else {
            response = queued.removeFirst()
            lastResponse = response
        }

        if response.delay > .zero {
            try await sleeper.sleep(for: response.delay)
        }

        switch response.payload {
        case .data(let data):
            return data
        case .failure(let error):
            throw error
        }
    }
}
