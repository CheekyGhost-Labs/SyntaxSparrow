//
//  VariadicParameterTests.swift
//
//
//  Copyright (c) CheekyGhost Labs 2026. All Rights Reserved.
//

@testable import SyntaxSparrow
import XCTest

final class VariadicParameterTests: XCTestCase {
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

    func assertParameter(
        _ parameter: Parameter?,
        type: EntityType,
        rawType: String,
        isVariadic: Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let parameter = try XCTUnwrap(parameter, file: file, line: line)
        XCTAssertEqual(parameter.type, type, file: file, line: line)
        XCTAssertEqual(parameter.type.description, rawType, file: file, line: line)
        XCTAssertEqual(parameter.rawType, rawType, file: file, line: line)
        XCTAssertEqual(parameter.isVariadic, isVariadic, file: file, line: line)
    }

    // MARK: - Tests

    func test_function_parametersBeforeVariadic_willNotBeVariadic() throws {
        let source = #"""
        func example(prefix: String, count: Int?, values: Int..., suffix: String) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let input = try XCTUnwrap(instanceUnderTest.functions.first?.signature.input)
        XCTAssertEqual(input.count, 4)
        try assertParameter(input[0], type: .simple("String"), rawType: "String", isVariadic: false)
        try assertParameter(input[1], type: .optional(.simple("Int")), rawType: "Int?", isVariadic: false)
        try assertParameter(input[2], type: .variadic(.simple("Int")), rawType: "Int...", isVariadic: true)
        try assertParameter(input[3], type: .simple("String"), rawType: "String", isVariadic: false)
    }

    func test_function_optionalVariadicAfterParameter_willOnlyApplyToVariadic() throws {
        let source = #"""
        func example(prefix: String, _ names: String?...) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let input = try XCTUnwrap(instanceUnderTest.functions.first?.signature.input)
        try assertParameter(input[0], type: .simple("String"), rawType: "String", isVariadic: false)
        try assertParameter(input[1], type: .variadic(.optional(.simple("String"))), rawType: "String?...", isVariadic: true)
    }

    func test_initializer_parametersBeforeVariadic_willNotBeVariadic() throws {
        let source = #"""
        struct Example {
            init(prefix: String, values: Int...) {}
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let input = try XCTUnwrap(instanceUnderTest.structures.first?.initializers.first?.parameters)
        try assertParameter(input[0], type: .simple("String"), rawType: "String", isVariadic: false)
        try assertParameter(input[1], type: .variadic(.simple("Int")), rawType: "Int...", isVariadic: true)
    }

    func test_laterFunctionInSameType_willNotLeakVariadic() throws {
        let source = #"""
        struct Example {
            func first(value: String) {}
            func second(values: Int...) {}
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let functions = try XCTUnwrap(instanceUnderTest.structures.first?.functions)
        try assertParameter(functions[0].signature.input[0], type: .simple("String"), rawType: "String", isVariadic: false)
        try assertParameter(functions[1].signature.input[0], type: .variadic(.simple("Int")), rawType: "Int...", isVariadic: true)
    }

    func test_closureType_elementsBeforeVariadic_willNotBeVariadic() throws {
        let source = #"""
        func example(handler: (Int, String...) -> Void, other: Bool) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let input = try XCTUnwrap(instanceUnderTest.functions.first?.signature.input)
        guard case let .closure(closure) = input[0].type, case let .tuple(tuple) = closure.input else {
            return XCTFail("Expected a closure with tuple input, got \(input[0].type)")
        }
        XCTAssertEqual(tuple.elements.map(\.type.description), ["Int", "String..."])
        try assertParameter(input[1], type: .simple("Bool"), rawType: "Bool", isVariadic: false)
    }

    func test_enumerationCase_valuesBeforeVariadic_willNotBeVariadic() throws {
        let source = #"""
        enum Example {
            case values(prefix: String, Int...)
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let values = try XCTUnwrap(instanceUnderTest.enumerations.first?.cases.first?.associatedValues)
        XCTAssertEqual(values.count, 2)
        try assertParameter(values[0], type: .simple("String"), rawType: "String", isVariadic: false)
        try assertParameter(values[1], type: .variadic(.simple("Int")), rawType: "Int...", isVariadic: true)
    }
}
