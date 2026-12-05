import Foundation

public enum InteractionPolicy {
    public static func recordingStateAfterToggle(_ state: RecordingState) -> RecordingState {
        switch state {
        case .notStarted:
            return .notStarted
        case .paused:
            return .recording
        case .recording:
            return .paused
        }
    }

    public static func shouldDeleteHistory(isEditingText: Bool) -> Bool {
        !isEditingText
    }
}
