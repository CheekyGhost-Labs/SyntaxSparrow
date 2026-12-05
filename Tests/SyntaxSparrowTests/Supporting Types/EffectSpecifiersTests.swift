//
//  EffectSpecifiersTests.swift
//
//
//  Copyright (c) CheekyGhost Labs 2025. All Rights Reserved.
//

@testable import SyntaxSparrow
import XCTest

final class EffectSpecifiersTests: XCTestCase {
    // MARK: - Properties

    var instanceUnderTest: SyntaxTree!

    // MARK: - Lifecycle

    override func setUpWithError() throws {
        instanceUnderTest = SyntaxTree(viewMode: .sourceAccurate, sourceBuffer: "")
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    // MARK: - Tests: Function

    func test_function_untypedThrows_resolvesExpectedValues() throws {
        let source = #"""
        func execute() async throws {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let specifiers = try XCTUnwrap(instanceUnderTest.functions[0].signature.effectSpecifiers)

        XCTAssertEqual(specifiers.throwsSpecifier, "throws")
        XCTAssertEqual(specifiers.asyncSpecifier, "async")
        XCTAssertNil(specifiers.throwsIdentifier)
        XCTAssertNil(specifiers.throwsType)
    }

    func test_function_typedThrows_identifierType_resolvesExpectedValues() throws {
        let source = #"""
        func execute() throws(SpecificErrorType) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let function = instanceUnderTest.functions[0]
        let specifiers = try XCTUnwrap(function.signature.effectSpecifiers)

        XCTAssertEqual(specifiers.throwsSpecifier, "throws")
        XCTAssertNil(specifiers.asyncSpecifier)
        XCTAssertEqual(specifiers.throwsIdentifier, "SpecificErrorType")
        XCTAssertEqual(specifiers.throwsType, .simple("SpecificErrorType"))
        // Function conveniences
        XCTAssertEqual(function.throwsIdentifier, "SpecificErrorType")
        XCTAssertEqual(function.throwsType, .simple("SpecificErrorType"))
    }

    func test_function_typedThrows_memberType_resolvesExpectedValues() throws {
        let source = #"""
        func execute() async throws(Networking.Error) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let specifiers = try XCTUnwrap(instanceUnderTest.functions[0].signature.effectSpecifiers)

        XCTAssertEqual(specifiers.throwsSpecifier, "throws")
        XCTAssertEqual(specifiers.asyncSpecifier, "async")
        XCTAssertEqual(specifiers.throwsIdentifier, "Networking.Error")
        XCTAssertEqual(specifiers.throwsType?.description, "Networking.Error")
    }

    func test_function_typedThrows_existentialType_resolvesExpectedValues() throws {
        let source = #"""
        func execute() throws(any Error) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let specifiers = try XCTUnwrap(instanceUnderTest.functions[0].signature.effectSpecifiers)

        XCTAssertEqual(specifiers.throwsIdentifier, "any Error")
        XCTAssertNotNil(specifiers.throwsType)
    }

    func test_function_typedThrows_genericParameterType_resolvesExpectedValues() throws {
        let source = #"""
        func execute<E: Error>(_ handler: () throws(E) -> Void) throws(E) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let specifiers = try XCTUnwrap(instanceUnderTest.functions[0].signature.effectSpecifiers)

        XCTAssertEqual(specifiers.throwsIdentifier, "E")
        XCTAssertEqual(specifiers.throwsType, .simple("E"))
    }

    func test_function_typedThrows_genericType_resolvesExpectedValues() throws {
        let source = #"""
        func execute() throws(ValidationError<Form>) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let specifiers = try XCTUnwrap(instanceUnderTest.functions[0].signature.effectSpecifiers)

        XCTAssertEqual(specifiers.throwsIdentifier, "ValidationError<Form>")
        XCTAssertEqual(specifiers.throwsType?.description, "ValidationError<Form>")
    }

    func test_function_typedThrows_never_resolvesExpectedValues() throws {
        let source = #"""
        func execute() throws(Never) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let specifiers = try XCTUnwrap(instanceUnderTest.functions[0].signature.effectSpecifiers)

        XCTAssertEqual(specifiers.throwsIdentifier, "Never")
        XCTAssertEqual(specifiers.throwsType, .simple("Never"))
    }

    func test_function_rethrows_resolvesExpectedValues() throws {
        let source = #"""
        func execute(_ handler: () throws -> Void) rethrows {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let specifiers = try XCTUnwrap(instanceUnderTest.functions[0].signature.effectSpecifiers)

        XCTAssertEqual(specifiers.throwsSpecifier, "rethrows")
        XCTAssertNil(specifiers.throwsIdentifier)
        XCTAssertNil(specifiers.throwsType)
    }

    // MARK: - Tests: Initializer

    func test_initializer_typedThrows_resolvesExpectedValues() throws {
        let source = #"""
        struct Container {
            init() throws(Networking.Error) {}
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.structures.count, 1)
        XCTAssertEqual(instanceUnderTest.structures[0].initializers.count, 1)
        let specifiers = try XCTUnwrap(instanceUnderTest.structures[0].initializers[0].effectSpecifiers)

        XCTAssertEqual(specifiers.throwsSpecifier, "throws")
        XCTAssertEqual(specifiers.throwsIdentifier, "Networking.Error")
        XCTAssertEqual(specifiers.throwsType?.description, "Networking.Error")
    }

    // MARK: - Tests: Accessor

    func test_accessor_typedThrows_resolvesExpectedValues() throws {
        let source = #"""
        var value: Int {
            get async throws(SpecificErrorType) { 0 }
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.variables.count, 1)
        XCTAssertEqual(instanceUnderTest.variables[0].accessors.count, 1)
        let accessor = instanceUnderTest.variables[0].accessors[0]
        let specifiers = try XCTUnwrap(accessor.effectSpecifiers)

        XCTAssertEqual(specifiers.throwsSpecifier, "throws")
        XCTAssertEqual(specifiers.asyncSpecifier, "async")
        XCTAssertEqual(specifiers.throwsIdentifier, "SpecificErrorType")
        XCTAssertEqual(specifiers.throwsType, .simple("SpecificErrorType"))
        // Accessor conveniences
        XCTAssertTrue(accessor.isThrowing)
        XCTAssertTrue(accessor.isAsync)
        XCTAssertEqual(accessor.throwsIdentifier, "SpecificErrorType")
        XCTAssertEqual(accessor.throwsType, .simple("SpecificErrorType"))
    }

    func test_accessor_untypedThrows_resolvesExpectedValues() throws {
        let source = #"""
        var value: Int {
            get throws { 0 }
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.variables.count, 1)
        XCTAssertEqual(instanceUnderTest.variables[0].accessors.count, 1)
        let accessor = instanceUnderTest.variables[0].accessors[0]

        XCTAssertTrue(accessor.isThrowing)
        XCTAssertFalse(accessor.isAsync)
        XCTAssertNil(accessor.throwsIdentifier)
        XCTAssertNil(accessor.throwsType)
    }

    // MARK: - Tests: Closure

    func test_closure_typedThrows_resolvesExpectedValues() throws {
        let source = #"""
        func execute(_ handler: (Int) async throws(Networking.Error) -> Void) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let function = instanceUnderTest.functions[0]
        // The function itself does not throw
        XCTAssertNil(function.signature.effectSpecifiers)
        guard case let EntityType.closure(closure) = function.signature.input[0].type else {
            XCTFail("parameter type should be closure")
            return
        }
        let specifiers = try XCTUnwrap(closure.effectSpecifiers)

        XCTAssertEqual(specifiers.throwsSpecifier, "throws")
        XCTAssertEqual(specifiers.asyncSpecifier, "async")
        XCTAssertEqual(specifiers.throwsIdentifier, "Networking.Error")
        XCTAssertEqual(specifiers.throwsType?.description, "Networking.Error")
    }
}
