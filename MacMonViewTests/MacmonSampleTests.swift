import Foundation
import XCTest
@testable import MacMonView

final class MacmonSampleTests: XCTestCase {
    func testDecodesActiveRatiosAndNullableTemperatures() throws {
        let json = #"{"timestamp":"2026-12-23T00:00:00+00:00","cpu_active_ratio":0,"gpu_active_ratio":0.25,"cpu_power":1.234,"gpu_power":null,"temp":{"cpu_temp_avg":null,"gpu_temp_avg":48.2}}"#
        let sample = try JSONDecoder().decode(MacmonSample.self, from: Data(json.utf8))
        XCTAssertEqual(sample.cpuActiveRatio, 0)
        XCTAssertEqual(sample.gpuActiveRatio, 0.25)
        XCTAssertNil(sample.cpuTemperatureC)
        XCTAssertEqual(sample.gpuTemperatureC, 48.2)
        XCTAssertEqual(sample.cpuPowerW, 1.234)
        XCTAssertNil(sample.gpuPowerW)
    }

    func testMissingOrInvalidPowerDoesNotDiscardOtherMetrics() throws {
        let json = #"{"cpu_active_ratio":0.5,"gpu_active_ratio":0.25,"cpu_power":-1,"temp":{"cpu_temp_avg":40,"gpu_temp_avg":39}}"#
        let sample = try JSONDecoder().decode(MacmonSample.self, from: Data(json.utf8))
        XCTAssertNil(sample.cpuPowerW)
        XCTAssertNil(sample.gpuPowerW)
        XCTAssertEqual(sample.cpuActiveRatio, 0.5)
    }

    func testRejectsOutOfRangeUsage() {
        let json = #"{"cpu_active_ratio":1.2,"gpu_active_ratio":0,"temp":{"cpu_temp_avg":40,"gpu_temp_avg":40}}"#
        XCTAssertThrowsError(try JSONDecoder().decode(MacmonSample.self, from: Data(json.utf8)))
    }
}

final class NDJSONReaderTests: XCTestCase {
    func testReadsLinesAcrossChunksAndDiscardsIncompleteEOF() {
        var reader = NDJSONReader()
        XCTAssertTrue(reader.append(Data("{\"a\":".utf8)).isEmpty)
        XCTAssertEqual(reader.append(Data("1}\n{\"a\":2}\npartial".utf8)).map { String(decoding: $0, as: UTF8.self) }, ["{\"a\":1}", "{\"a\":2}"])
        reader.discardIncompleteLine()
        XCTAssertTrue(reader.buffer.isEmpty)
    }

    func testSkipsOversizedLineAndResumesAtNextLine() {
        var reader = NDJSONReader(maximumLineBytes: 8)
        XCTAssertEqual(reader.append(Data("1234567890\nokay\n".utf8)).map { String(decoding: $0, as: UTF8.self) }, ["okay"])
    }
}
