import AppKit
import Testing
@testable import MacMonView

@MainActor
@Test func statusItemImageKeepsItsSizeAsReadingsChange() throws {
    let short = StatusItemReadings(sample: SamplePoint(
        receivedAt: .now, cpuTemperatureC: 9, gpuTemperatureC: nil,
        cpuUtilization: 0.04, gpuUtilization: 0
    ))
    let wide = StatusItemReadings(sample: SamplePoint(
        receivedAt: .now, cpuTemperatureC: 150, gpuTemperatureC: -20,
        cpuUtilization: 1, gpuUtilization: 0.99
    ))
    let empty = StatusItemReadings(sample: nil)

    #expect(short != wide)
    #expect(wide.accessibilityLabel == "CPU 100%, 150°; GPU 99%, -20°")
    let images = [short, wide, empty].map { $0.makeImage() }
    for image in images {
        #expect(image.isTemplate)
        #expect(image.size == images[0].size)
        #expect(image.size.width < StatusItemReadings.itemWidth)
        let tiff = try #require(image.tiffRepresentation)
        let bitmap = try #require(NSBitmapImageRep(data: tiff))
        let rowHeight = bitmap.pixelsHigh / 2
        let columnEnds = [0, bitmap.pixelsWide * 23 / 78, bitmap.pixelsWide * 49 / 78, bitmap.pixelsWide]
        for row in 0..<2 {
            for column in 0..<3 {
                let rows = (row * rowHeight)..<((row + 1) * rowHeight)
                let columns = columnEnds[column]..<columnEnds[column + 1]
                let hasInk = rows.contains { y in
                    columns.contains { x in (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5 }
                }
                #expect(hasInk, "Each chip row must draw a label, utilization and temperature.")
            }
        }
    }
}
