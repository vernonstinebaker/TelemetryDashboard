import Foundation

public enum StatParseError: Error, Equatable, Sendable {
    case emptyLine
    case oversizedLine
    case wrongTokenCount
    case invalidNumber(field: String)
    case outOfRange(field: String)
    case invalidCoreList
    case invalidHost
    case invalidStuckFlag
}
