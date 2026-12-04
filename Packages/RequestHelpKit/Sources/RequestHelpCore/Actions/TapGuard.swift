import Foundation

/// Guards the whole tap-to-presentation operation for one Request help screen.
///
/// The guard lives next to the screen's presentation state rather than in the
/// domain action picker: it has to span the install sheet, the in-app browser
/// and the asynchronous URL open, and it must not leak across screens. A short
/// cooldown also catches taps that land just after a fast action completes.
public actor TapGuard {
    private var isBusy = false
    private var lastActionEnded: Date?
    private let cooldown: TimeInterval
    private let clock: @Sendable () -> Date

    /// - Parameters:
    ///   - cooldown: How long to reject taps after an action ends.
    ///   - clock: The time source. Inject a fixed or controllable clock in tests;
    ///     the default uses the system clock.
    public init(
        cooldown: TimeInterval = 0.6,
        clock: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.cooldown = cooldown
        self.clock = clock
    }

    /// Returns `true` for the one tap that is allowed to start an action.
    public func begin(at date: Date? = nil) -> Bool {
        let date = date ?? clock()
        guard !isBusy else { return false }
        if let lastActionEnded, date.timeIntervalSince(lastActionEnded) < cooldown {
            return false
        }
        isBusy = true
        return true
    }

    public func end(at date: Date? = nil) {
        isBusy = false
        lastActionEnded = date ?? clock()
    }
}
