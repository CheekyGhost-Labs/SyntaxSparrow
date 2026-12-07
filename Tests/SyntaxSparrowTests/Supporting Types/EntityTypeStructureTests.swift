//
//  EntityTypeStructureTests.swift
//
//
//  Copyright (c) CheekyGhost Labs 2026. All Rights Reserved.
//

@testable import SyntaxSparrow
import XCTest

final class EntityTypeStructureTests: XCTestCase {
    // MARK: - Properties

    var instanceUnderTest: SyntaxTree!

    // MARK: - Lifecycle

    override func setUpWithError() throws {
        instanceUnderTest = SyntaxTree(viewMode: .sourceAccurate, sourceBuffer: "")
    }

    override func tearDownWithError() throws {
        instanceUnderTest = nil
    }

    // MARK: - Helpers

    func parameterTypes(in source: String, file: StaticString = #filePath, line: UInt = #line) throws -> [EntityType] {
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let function = try XCTUnwrap(instanceUnderTest.functions.first, file: file, line: line)
        return function.signature.input.map(\.type)
    }

    // MARK: - Tests: Wrappers

    func test_optionalAndImplicitlyUnwrapped_willWrapType() throws {
        let types = try parameterTypes(in: "func example(a: String?, b: String!, c: [String]?, d: String??) {}")
        XCTAssertEqual(types[0], .optional(.simple("String")))
        XCTAssertEqual(types[1], .implicitlyUnwrapped(.simple("String")))
        guard case let .optional(.array(array)) = types[2] else {
            return XCTFail("Expected an optional array, got \(types[2])")
        }
        XCTAssertEqual(array.elementType, .simple("String"))
        XCTAssertEqual(types[3], .optional(.optional(.simple("String"))))
        XCTAssertEqual(types.map(\.description), ["String?", "String!", "[String]?", "String??"])
    }

    func test_variadic_willWrapTheWholeType() throws {
        let types = try parameterTypes(in: "func example(a: String..., b: String?..., c: [Int]...) {}")
        XCTAssertEqual(types[0], .variadic(.simple("String")))
        XCTAssertEqual(types[1], .variadic(.optional(.simple("String"))))
        guard case .variadic(.array) = types[2] else {
            return XCTFail("Expected a variadic array, got \(types[2])")
        }
        XCTAssertEqual(types.map(\.description), ["String...", "String?...", "[Int]..."])
    }

    // MARK: - Tests: Named types

    func test_generic_willResolveNameAndArguments() throws {
        let types = try parameterTypes(in: "func example(a: Box<String>, b: Pair<Int, Box<String>>) {}")
        XCTAssertEqual(types[0], .generic(name: "Box", arguments: [.simple("String")]))
        XCTAssertEqual(types[1], .generic(name: "Pair", arguments: [
            .simple("Int"),
            .generic(name: "Box", arguments: [.simple("String")]),
        ]))
        XCTAssertEqual(types.map(\.description), ["Box<String>", "Pair<Int, Box<String>>"])
    }

    func test_member_willResolveBaseNameAndArguments() throws {
        let types = try parameterTypes(in: "func example<T: Collection>(a: T.Element, b: Factory.Value, c: Outer.Inner<Int>, d: Swift.Result<Int, Error>.Success) {}")
        XCTAssertEqual(types[0], .member(base: .simple("T"), name: "Element", arguments: []))
        XCTAssertEqual(types[1], .member(base: .simple("Factory"), name: "Value", arguments: []))
        XCTAssertEqual(types[2], .member(base: .simple("Outer"), name: "Inner", arguments: [.simple("Int")]))
        guard case let .member(base, name, _) = types[3], case .member(.simple("Swift"), "Result", let arguments) = base else {
            return XCTFail("Expected a nested member type, got \(types[3])")
        }
        XCTAssertEqual(name, "Success")
        XCTAssertEqual(arguments, [.simple("Int"), .simple("Error")])
        XCTAssertEqual(types.map(\.description), ["T.Element", "Factory.Value", "Outer.Inner<Int>", "Swift.Result<Int, Error>.Success"])
    }

    func test_metatype_willResolveKind() throws {
        let types = try parameterTypes(in: "func example<T>(a: T.Type, b: Codable.Protocol, c: (any Codable).Type) {}")
        XCTAssertEqual(types[0], .metatype(.simple("T"), kind: .type))
        XCTAssertEqual(types[1], .metatype(.simple("Codable"), kind: .protocol))
        XCTAssertEqual(types[2], .metatype(.existential(.simple("Codable")), kind: .type))
        XCTAssertEqual(types.map(\.description), ["T.Type", "Codable.Protocol", "(any Codable).Type"])
    }

    func test_composition_willResolveEachType() throws {
        let types = try parameterTypes(in: "func example(a: any Equatable & Sendable, b: (any Equatable & Sendable)?) {}")
        let composition = EntityType.composition([.simple("Equatable"), .simple("Sendable")])
        XCTAssertEqual(types[0], .existential(composition))
        XCTAssertEqual(types[1], .optional(.existential(composition)))
        XCTAssertEqual(types.map(\.description), ["any Equatable & Sendable", "(any Equatable & Sendable)?"])
    }

    // MARK: - Tests: Parameter packs

    func test_parameterPacks_willResolveElementAndExpansion() throws {
        let source = "func example<each T>(values: repeat each T, pairs: repeat [each T]) -> (repeat each T) {}"
        let types = try parameterTypes(in: source)
        XCTAssertEqual(types[0], .packExpansion(.packElement(.simple("T"))))
        guard case let .packExpansion(.array(array)) = types[1] else {
            return XCTFail("Expected a pack expansion of an array, got \(types[1])")
        }
        XCTAssertEqual(array.elementType, .packElement(.simple("T")))
        XCTAssertEqual(types.map(\.description), ["repeat each T", "repeat [each T]"])

        let function = try XCTUnwrap(instanceUnderTest.functions.first)
        XCTAssertEqual(function.signature.output, .packExpansion(.packElement(.simple("T"))))
        XCTAssertTrue(function.genericParameters[0].isParameterPack)
        XCTAssertEqual(function.signature.input.map(\.isParameterPack), [true, true])
    }

    func test_genericParameter_withoutEach_willNotBeParameterPack() throws {
        _ = try parameterTypes(in: "func example<T>(value: T) {}")
        let function = try XCTUnwrap(instanceUnderTest.functions.first)
        XCTAssertFalse(function.genericParameters[0].isParameterPack)
        XCTAssertFalse(function.signature.input[0].isParameterPack)
    }

    // MARK: - Tests: Descriptions

    func test_description_willParenthesizeTypesBeforeSuffixes() throws {
        let types = try parameterTypes(in: "func example(a: ((Int) -> Void)?, b: (any Codable)?, c: (some Codable)!) {}")
        XCTAssertEqual(types.map(\.description), ["((Int) -> Void)?", "(any Codable)?", "(some Codable)!"])
    }

    func test_description_ofExistentialAndOpaque_willIncludeKeyword() throws {
        let types = try parameterTypes(in: "func example(a: any Codable, b: some Codable, c: [any Codable]) {}")
        XCTAssertEqual(types.map(\.description), ["any Codable", "some Codable", "[any Codable]"])
    }
}
