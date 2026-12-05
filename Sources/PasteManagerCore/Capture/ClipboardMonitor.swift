import Foundation

public protocol ClipboardReading: AnyObject {
    var changeCount: Int { get }
    func captures() -> [RawClipboardCapture]
}

public enum MonitorEvent: Equatable {
    case record(CapturedContent, SourceApplication?, Date)
    case ignored(CaptureError)
}

public final class ClipboardMonitor {
    private let reader: ClipboardReading
    private var lastChangeCount: Int
    public private(set) var state: RecordingState

    public init(reader: ClipboardReading, initialState: RecordingState = .notStarted) {
        self.reader = reader
        self.lastChangeCount = reader.changeCount
        self.state = initialState
    }

    public func start() {
        lastChangeCount = reader.changeCount
        state = .recording
    }

    public func pause() {
        lastChangeCount = reader.changeCount
        state = .paused
    }

    public func resume() {
        lastChangeCount = reader.changeCount
        state = .recording
    }

    public func clearBaseline() {
        lastChangeCount = reader.changeCount
    }

    public func consumeProgrammaticChange(_ changeCount: Int) {
        lastChangeCount = max(lastChangeCount, changeCount)
    }

    public func poll(source: SourceApplication?, at date: Date) -> [MonitorEvent] {
        guard state == .recording else { return [] }
        let currentCount = reader.changeCount
        guard currentCount != lastChangeCount else { return [] }
        lastChangeCount = currentCount

        return reader.captures().map { raw in
            do {
                let content = try CaptureValidator.validate(raw)
                return .record(content, source, date)
            } catch let error as CaptureError {
                return .ignored(error)
            } catch {
                return .ignored(.unsupported)
            }
        }
    }
}
