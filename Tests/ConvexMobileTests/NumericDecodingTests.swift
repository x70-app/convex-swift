import XCTest
import ConvexMobile

final class NumericDecodingTests: XCTestCase {
  private func reject<T: Decodable>(_ type: T.Type, _ key: String, _ encoded: String) {
    let payload = Data("{\"$\(key)\":\"\(encoded)\"}".utf8)
    XCTAssertThrowsError(try JSONDecoder().decode(type, from: payload)) {
      XCTAssertTrue($0 is DecodingError)
    }
  }

  func testRange() {
    reject(ConvexInt<Int8>.self, "integer", "gAAAAAAAAAA=")
    reject(OptionalConvexInt<UInt64>.self, "integer", "//////////8=")
    reject(ConvexFloat<Float>.self, "float", "////////738=")
    reject(OptionalConvexFloat<Float>.self, "float", "////////738=")
  }

  func testMalformedNumbers() {
    for value in ["!", "AA==", "AAAAAAAAAAAA"] {
      reject(ConvexInt<Int64>.self, "integer", value)
      reject(OptionalConvexInt<Int64>.self, "integer", value)
      reject(ConvexFloat<Double>.self, "float", value)
      reject(OptionalConvexFloat<Double>.self, "float", value)
    }
  }

  func testValidNumbers() throws {
    let decoder = JSONDecoder()
    XCTAssertEqual(try decoder.decode(ConvexInt<Int8>.self,
      from: Data(#"{"$integer":"//////////8="}"#.utf8)).wrappedValue, -1)
    XCTAssertTrue(try decoder.decode(ConvexFloat<Float>.self,
      from: Data(#"{"$float":"AAAAAAAA+H8="}"#.utf8)).wrappedValue.isNaN)
  }
}
