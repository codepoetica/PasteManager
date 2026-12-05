import Foundation

public struct RetentionSummary: Equatable {
    public let pinnedCount: Int
    public let pinnedImageBytes: Int64

    public init(pinnedCount: Int, pinnedImageBytes: Int64) {
        self.pinnedCount = pinnedCount
        self.pinnedImageBytes = pinnedImageBytes
    }
}
