import Foundation

struct NDJSONReader {
    private(set) var buffer = Data()
    private var discardingOversizedLine = false
    let maximumLineBytes: Int

    init(maximumLineBytes: Int = 256 * 1024) {
        self.maximumLineBytes = maximumLineBytes
    }

    mutating func append(_ data: Data) -> [Data] {
        buffer.append(data)
        var lines: [Data] = []

        while let newline = buffer.firstIndex(of: 0x0A) {
            if !discardingOversizedLine && newline <= maximumLineBytes {
                var line = Data(buffer[..<newline])
                if line.last == 0x0D { line.removeLast() }
                if !line.isEmpty { lines.append(line) }
            }
            if discardingOversizedLine || newline > maximumLineBytes {
                discardingOversizedLine = true
            }
            buffer.removeSubrange(...newline)
            discardingOversizedLine = false
        }

        if buffer.count > maximumLineBytes {
            buffer.removeAll(keepingCapacity: true)
            discardingOversizedLine = true
        }
        return lines
    }

    mutating func discardIncompleteLine() {
        buffer.removeAll(keepingCapacity: true)
        discardingOversizedLine = false
    }
}
