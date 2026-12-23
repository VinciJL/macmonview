import AppKit
import Testing
@testable import MacMonView

@MainActor
@Test func statusItemImageKeepsItsSizeAsReadingsChange() throws {
    let short = StatusItemReadings(sample: SamplePoint(
        receivedAt: .now, cpuTemperatureC: 9, gpuTemperatureC: nil,
        cpuPowerW: 0.2, gpuPowerW: 0,
        cpuUtilization: 0.04, gpuUtilization: 0
    ))
    let wide = StatusItemReadings(sample: SamplePoint(
        receivedAt: .now, cpuTemperatureC: 150, gpuTemperatureC: -20,
        cpuPowerW: 99.9, gpuPowerW: 12.3,
        cpuUtilization: 1, gpuUtilization: 0.99
    ))
    let empty = StatusItemReadings(sample: nil)

    #expect(short != wide)
    #expect(wide.accessibilityLabel == "CPU 100% 150° 99.9W; GPU 99% -20° 12.3W")
    #expect(short.makeImage().size.width == wide.makeImage().size.width)
    #expect(StatusItemReadings.itemWidth(for: .saved) == 116)
    let images = [short, wide, empty].map { $0.makeImage() }
    for image in images {
        #expect(image.isTemplate)
        #expect(image.size == images[0].size)
        let tiff = try #require(image.tiffRepresentation)
        let bitmap = try #require(NSBitmapImageRep(data: tiff))
        let rowHeight = bitmap.pixelsHigh / 2
        let columnEnds = (0...4).map { bitmap.pixelsWide * $0 / 4 }
        for row in 0..<2 {
            for column in 0..<4 {
                let rows = (row * rowHeight)..<((row + 1) * rowHeight)
                let columns = columnEnds[column]..<columnEnds[column + 1]
                let hasInk = rows.contains { y in
                    columns.contains { x in (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5 }
                }
                let cellInk = rows.reduce(0) { count, y in
                    count + columns.reduce(0) { $0 + (((bitmap.colorAt(x: $1, y: y)?.alphaComponent ?? 0) > 0.05) ? 1 : 0) }
                }
                #expect(hasInk, "Expected ink in row \(row), column \(column), image \(bitmap.pixelsWide)x\(bitmap.pixelsHigh), cell ink \(cellInk).")
            }
        }
    }
}

@MainActor
@Test func statusItemWidthTracksSelectionAndNotReadings() {
    let minimal = StatusItemDisplayOptions(utilization: true, temperature: false, power: false)
    let full = StatusItemDisplayOptions(utilization: true, temperature: true, power: true)
    #expect(StatusItemReadings.itemWidth(for: minimal) < StatusItemReadings.itemWidth(for: full))
    let sample = SamplePoint(
        receivedAt: .now, cpuTemperatureC: 40, gpuTemperatureC: 41,
        cpuPowerW: 1.5, gpuPowerW: 2.5, cpuUtilization: 0.4, gpuUtilization: 0.5
    )
    let compact = StatusItemReadings(sample: sample, options: minimal)
    let changed = StatusItemReadings(sample: SamplePoint(
        receivedAt: .now, cpuTemperatureC: 90, gpuTemperatureC: 91,
        cpuPowerW: 14.5, gpuPowerW: 25.5, cpuUtilization: 1, gpuUtilization: 0.99
    ), options: minimal)
    #expect(compact.makeImage().size.width == changed.makeImage().size.width)
    #expect(compact.accessibilityLabel == "CPU 40%; GPU 50%")
}
