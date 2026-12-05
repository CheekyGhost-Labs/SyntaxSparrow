//
//  ParameterTests.swift
//
//
//  Copyright (c) CheekyGhost Labs 2023. All Rights Reserved.
//

@testable import SyntaxSparrow
import XCTest

final class ParameterTests: XCTestCase {
    // MARK: - Properties

    var instanceUnderTest: SyntaxTree!

    // MARK: - Lifecycle

    override func setUpWithError() throws {
        instanceUnderTest = SyntaxTree(viewMode: .sourceAccurate, sourceBuffer: "")
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    // MARK: - Tests: Function Parameters

    func test_functionParameter_noSpecifier_resolvesExpectedValues() {
        let source = #"""
        func process(_ value: Int) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let parameter = instanceUnderTest.functions[0].signature.input[0]

        XCTAssertEqual(parameter.specifiers, [])
        XCTAssertFalse(parameter.isInOut)
        XCTAssertFalse(parameter.isBorrowing)
        XCTAssertFalse(parameter.isConsuming)
        XCTAssertFalse(parameter.isSending)
        XCTAssertFalse(parameter.isIsolated)
        XCTAssertEqual(parameter.rawType, "Int")
    }

    func test_functionParameter_inout_resolvesExpectedValues() {
        let source = #"""
        func increment(_ value: inout Int) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let parameter = instanceUnderTest.functions[0].signature.input[0]

        XCTAssertEqual(parameter.specifiers, [.inout])
        XCTAssertTrue(parameter.isInOut)
        XCTAssertFalse(parameter.isBorrowing)
        XCTAssertFalse(parameter.isConsuming)
        XCTAssertFalse(parameter.isSending)
        XCTAssertFalse(parameter.isIsolated)
        XCTAssertEqual(parameter.rawType, "inout Int")
    }

    func test_functionParameter_borrowing_resolvesExpectedValues() {
        let source = #"""
        func inspect(_ buffer: borrowing Buffer) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let parameter = instanceUnderTest.functions[0].signature.input[0]

        XCTAssertEqual(parameter.specifiers, [.borrowing])
        XCTAssertFalse(parameter.isInOut)
        XCTAssertTrue(parameter.isBorrowing)
        XCTAssertFalse(parameter.isConsuming)
        XCTAssertFalse(parameter.isSending)
        XCTAssertFalse(parameter.isIsolated)
        XCTAssertEqual(parameter.rawType, "borrowing Buffer")
    }

    func test_functionParameter_consuming_resolvesExpectedValues() {
        let source = #"""
        func store(_ buffer: consuming Buffer) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let parameter = instanceUnderTest.functions[0].signature.input[0]

        XCTAssertEqual(parameter.specifiers, [.consuming])
        XCTAssertFalse(parameter.isInOut)
        XCTAssertFalse(parameter.isBorrowing)
        XCTAssertTrue(parameter.isConsuming)
        XCTAssertFalse(parameter.isSending)
        XCTAssertFalse(parameter.isIsolated)
        XCTAssertEqual(parameter.rawType, "consuming Buffer")
    }

    func test_functionParameter_sending_resolvesExpectedValues() {
        let source = #"""
        func enqueue(_ job: sending Job) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let parameter = instanceUnderTest.functions[0].signature.input[0]

        XCTAssertEqual(parameter.specifiers, [.sending])
        XCTAssertFalse(parameter.isInOut)
        XCTAssertFalse(parameter.isBorrowing)
        XCTAssertFalse(parameter.isConsuming)
        XCTAssertTrue(parameter.isSending)
        XCTAssertFalse(parameter.isIsolated)
        XCTAssertEqual(parameter.rawType, "sending Job")
    }

    func test_functionParameter_isolated_resolvesExpectedValues() {
        let source = #"""
        func update(_ store: isolated Store) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let parameter = instanceUnderTest.functions[0].signature.input[0]

        XCTAssertEqual(parameter.specifiers, [.isolated])
        XCTAssertFalse(parameter.isInOut)
        XCTAssertFalse(parameter.isBorrowing)
        XCTAssertFalse(parameter.isConsuming)
        XCTAssertFalse(parameter.isSending)
        XCTAssertTrue(parameter.isIsolated)
        XCTAssertEqual(parameter.rawType, "isolated Store")
    }

    func test_functionParameter_multipleParameters_resolvesSpecifiersPerParameter() {
        let source = #"""
        func process(a: inout Int, b: borrowing String, c: consuming String, d: sending Job, e: isolated Store, f: Int) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let parameters = instanceUnderTest.functions[0].signature.input

        XCTAssertEqual(parameters.count, 6)
        XCTAssertEqual(parameters.map(\.specifiers), [[.inout], [.borrowing], [.consuming], [.sending], [.isolated], []])
        XCTAssertEqual(parameters.map(\.isInOut), [true, false, false, false, false, false])
        XCTAssertEqual(parameters.map(\.isBorrowing), [false, true, false, false, false, false])
        XCTAssertEqual(parameters.map(\.isConsuming), [false, false, true, false, false, false])
        XCTAssertEqual(parameters.map(\.isSending), [false, false, false, true, false, false])
        XCTAssertEqual(parameters.map(\.isIsolated), [false, false, false, false, true, false])
    }

    func test_functionParameter_multipleSpecifiers_resolvesInDeclarationOrder() {
        // Not semantically valid Swift, but the parser accepts the list and the order should be preserved.
        let source = #"""
        func process(_ value: borrowing sending Int) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let parameter = instanceUnderTest.functions[0].signature.input[0]

        XCTAssertEqual(parameter.specifiers, [.borrowing, .sending])
        XCTAssertTrue(parameter.isBorrowing)
        XCTAssertTrue(parameter.isSending)
        XCTAssertFalse(parameter.isInOut)
    }

    func test_functionParameter_specifierWithAttribute_resolvesExpectedValues() {
        let source = #"""
        func process(_ handler: sending @escaping () -> Void) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let parameter = instanceUnderTest.functions[0].signature.input[0]

        XCTAssertEqual(parameter.specifiers, [.sending])
        XCTAssertTrue(parameter.isSending)
        XCTAssertEqual(parameter.attributes.map(\.name), ["escaping"])
    }

    // MARK: - Tests: Initializer Parameters

    func test_initializerParameter_specifiers_resolvesExpectedValues() {
        let source = #"""
        struct Container {
            init(value: consuming Value, job: sending Job, count: Int) {}
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.structures.count, 1)
        XCTAssertEqual(instanceUnderTest.structures[0].initializers.count, 1)
        let parameters = instanceUnderTest.structures[0].initializers[0].parameters

        XCTAssertEqual(parameters.count, 3)
        XCTAssertEqual(parameters.map(\.specifiers), [[.consuming], [.sending], []])
        XCTAssertEqual(parameters.map(\.isConsuming), [true, false, false])
        XCTAssertEqual(parameters.map(\.isSending), [false, true, false])
    }

    // MARK: - Tests: Closure Tuple Elements

    func test_closureTupleElement_specifiers_resolvesExpectedValues() {
        let source = #"""
        func process(_ handler: (inout Int, borrowing String, consuming String, sending Job, isolated Store, Int) -> Void) {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.functions.count, 1)
        let parameter = instanceUnderTest.functions[0].signature.input[0]

        // The closure parameter itself has no specifiers
        XCTAssertEqual(parameter.specifiers, [])
        guard case let EntityType.closure(closure) = parameter.type else {
            XCTFail("parameter type should be closure")
            return
        }
        guard case let EntityType.tuple(tuple) = closure.input else {
            XCTFail("closure input should be tuple")
            return
        }
        XCTAssertEqual(tuple.elements.count, 6)
        XCTAssertEqual(tuple.elements.map(\.specifiers), [[.inout], [.borrowing], [.consuming], [.sending], [.isolated], []])
        XCTAssertEqual(tuple.elements.map(\.isInOut), [true, false, false, false, false, false])
        XCTAssertEqual(tuple.elements.map(\.isBorrowing), [false, true, false, false, false, false])
        XCTAssertEqual(tuple.elements.map(\.isConsuming), [false, false, true, false, false, false])
        XCTAssertEqual(tuple.elements.map(\.isSending), [false, false, false, true, false, false])
        XCTAssertEqual(tuple.elements.map(\.isIsolated), [false, false, false, false, true, false])
    }

    // MARK: - Tests: Enumeration Associated Values

    func test_enumAssociatedValue_noSpecifier_resolvesExpectedValues() {
        let source = #"""
        enum Example {
            case value(name: String, Int)
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        XCTAssertEqual(instanceUnderTest.enumerations.count, 1)
        let associatedValues = instanceUnderTest.enumerations[0].cases[0].associatedValues

        XCTAssertEqual(associatedValues.count, 2)
        XCTAssertEqual(associatedValues.map(\.specifiers), [[], []])
        XCTAssertEqual(associatedValues.map(\.isInOut), [false, false])
    }
}
