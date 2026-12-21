//
//  Decoding.swift
//  ConvexMobile
//
//  Created by Christian Wyglendowski on 10/1/24.
//

import Foundation

private extension KeyedDecodingContainer {
  func convexBits(forKey key: Key) throws -> UInt64 {
    let encoded = try decode(String.self, forKey: key)
    guard let bytes = Data(base64Encoded: encoded), bytes.count == 8 else {
      throw DecodingError.dataCorruptedError(
        forKey: key, in: self, debugDescription: "Expected eight Base64-encoded bytes")
    }
    return bytes.reversed().reduce(UInt64(0)) { ($0 << 8) | UInt64($1) }
  }

  func convexInteger<T: FixedWidthInteger>(_ type: T.Type, forKey key: Key) throws -> T {
    let value = Int64(bitPattern: try convexBits(forKey: key))
    guard let result = T(exactly: value) else {
      throw DecodingError.dataCorruptedError(
        forKey: key, in: self, debugDescription: "Integer outside destination range")
    }
    return result
  }

  func convexFloat<T: BinaryFloatingPoint>(_ type: T.Type, forKey key: Key) throws -> T {
    let value = Double(bitPattern: try convexBits(forKey: key))
    let result = T(value)
    guard !value.isFinite || (result.isFinite && (value == 0 || result != 0)) else {
      throw DecodingError.dataCorruptedError(
        forKey: key, in: self, debugDescription: "Float outside destination range")
    }
    return result
  }
}

@propertyWrapper
public struct ConvexInt<IntegerType: FixedWidthInteger>: Decodable, Equatable {
  public var wrappedValue: IntegerType

  public init(wrappedValue: IntegerType) {
    self.wrappedValue = wrappedValue
  }

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: ConvexTypeKey.self)
    self.wrappedValue = try container.convexInteger(IntegerType.self, forKey: .integer)
  }

  enum ConvexTypeKey: String, CodingKey {
    case integer = "$integer"
  }
}

@propertyWrapper
public struct OptionalConvexInt<IntegerType: FixedWidthInteger>: Decodable, Equatable {
  public var wrappedValue: IntegerType?

  public init(wrappedValue: IntegerType?) {
    self.wrappedValue = wrappedValue
  }

  public init(from decoder: Decoder) throws {
    if let container = try? decoder.container(keyedBy: ConvexTypeKey.self) {
      self.wrappedValue = try container.convexInteger(IntegerType.self, forKey: .integer)
    }
  }

  enum ConvexTypeKey: String, CodingKey {
    case integer = "$integer"
  }
}

@propertyWrapper
public struct ConvexFloat<FloatingPointType: BinaryFloatingPoint & Decodable>: Decodable, Equatable
{
  public var wrappedValue: FloatingPointType

  public init(wrappedValue: FloatingPointType) {
    self.wrappedValue = wrappedValue
  }

  public init(from decoder: Decoder) throws {
    if let container = try? decoder.container(keyedBy: ConvexTypeKey.self) {
      self.wrappedValue = try container.convexFloat(FloatingPointType.self, forKey: .float)
    } else {
      self.wrappedValue = try decoder.singleValueContainer().decode(FloatingPointType.self)
    }
  }

  enum ConvexTypeKey: String, CodingKey {
    case float = "$float"
  }
}

@propertyWrapper
public struct OptionalConvexFloat<FloatingPointType: BinaryFloatingPoint & Decodable>: Decodable,
  Equatable
{
  public var wrappedValue: FloatingPointType?

  public init(wrappedValue: FloatingPointType?) {
    self.wrappedValue = wrappedValue
  }

  public init(from decoder: Decoder) throws {
    if let container = try? decoder.container(keyedBy: ConvexTypeKey.self) {
      self.wrappedValue = try container.convexFloat(FloatingPointType.self, forKey: .float)
    } else {
      if let value = try? decoder.singleValueContainer().decode(FloatingPointType.self) {
        self.wrappedValue = value
      }
    }
  }

  enum ConvexTypeKey: String, CodingKey {
    case float = "$float"
  }
}

// This allows for decoding OptionalConvex[Int|Float] when the associated key isn't present in the payload.
extension KeyedDecodingContainer {
  public func decode<T>(_ type: OptionalConvexInt<T>.Type, forKey key: Self.Key) throws
    -> OptionalConvexInt<T>
  {
    return try decodeIfPresent(type, forKey: key) ?? OptionalConvexInt(wrappedValue: nil)
  }

  public func decode<T>(_ type: OptionalConvexFloat<T>.Type, forKey key: Self.Key) throws
    -> OptionalConvexFloat<T>
  {
    return try decodeIfPresent(type, forKey: key) ?? OptionalConvexFloat(wrappedValue: nil)
  }
}
