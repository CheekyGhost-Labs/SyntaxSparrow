//
//  DeclarationTriviaTests.swift
//
//
//  Copyright (c) CheekyGhost Labs 2026. All Rights Reserved.
//

@testable import SyntaxSparrow
import XCTest

final class DeclarationTriviaTests: XCTestCase {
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

    func assertTrivia(
        _ declaration: (any Declaration)?,
        leading: [String],
        trailing: [String] = [],
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let declaration = try XCTUnwrap(declaration, file: file, line: line)
        XCTAssertEqual(declaration.leadingTrivia.comments.map(\.text), leading, file: file, line: line)
        XCTAssertEqual(declaration.trailingTrivia.comments.map(\.text), trailing, file: file, line: line)
    }

    // MARK: - Tests: Declarations

    func test_typeDeclarations_willResolveLeadingAndTrailingComments() throws {
        let source = #"""
        // class
        class ExampleClass {} // class trailing
        // struct
        struct ExampleStruct {} // struct trailing
        // enum
        enum ExampleEnum {} // enum trailing
        // protocol
        protocol ExampleProtocol {} // protocol trailing
        // actor
        actor ExampleActor {} // actor trailing
        // extension
        extension ExampleClass {} // extension trailing
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        try assertTrivia(instanceUnderTest.classes.first, leading: ["class"], trailing: ["class trailing"])
        try assertTrivia(instanceUnderTest.structures.first, leading: ["struct"], trailing: ["struct trailing"])
        try assertTrivia(instanceUnderTest.enumerations.first, leading: ["enum"], trailing: ["enum trailing"])
        try assertTrivia(instanceUnderTest.protocols.first, leading: ["protocol"], trailing: ["protocol trailing"])
        try assertTrivia(instanceUnderTest.actors.first, leading: ["actor"], trailing: ["actor trailing"])
        try assertTrivia(instanceUnderTest.extensions.first, leading: ["extension"], trailing: ["extension trailing"])
    }

    func test_memberDeclarations_willResolveLeadingAndTrailingComments() throws {
        let source = #"""
        class Example {
            // function
            func load() {} // function trailing

            // initializer
            init() {} // initializer trailing

            // deinitializer
            deinit {} // deinitializer trailing

            // subscript
            subscript(index: Int) -> Int { index } // subscript trailing

            // typealias
            typealias Value = Int // typealias trailing
        }

        protocol Requirements {
            // associatedtype
            associatedtype Item // associatedtype trailing
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let example = try XCTUnwrap(instanceUnderTest.classes.first)
        try assertTrivia(example.functions.first, leading: ["function"], trailing: ["function trailing"])
        try assertTrivia(example.initializers.first, leading: ["initializer"], trailing: ["initializer trailing"])
        try assertTrivia(example.deinitializers.first, leading: ["deinitializer"], trailing: ["deinitializer trailing"])
        try assertTrivia(example.subscripts.first, leading: ["subscript"], trailing: ["subscript trailing"])
        try assertTrivia(example.typealiases.first, leading: ["typealias"], trailing: ["typealias trailing"])
        try assertTrivia(instanceUnderTest.protocols.first?.associatedTypes.first, leading: ["associatedtype"], trailing: ["associatedtype trailing"])
    }

    func test_otherDeclarations_willResolveLeadingAndTrailingComments() throws {
        let source = #"""
        // import
        import Foundation // import trailing
        // operator
        infix operator +++ // operator trailing
        // precedence group
        precedencegroup ExamplePrecedence {} // precedence group trailing
        // conditional compilation
        #if DEBUG
        #endif // conditional compilation trailing
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        try assertTrivia(instanceUnderTest.imports.first, leading: ["import"], trailing: ["import trailing"])
        try assertTrivia(instanceUnderTest.operators.first, leading: ["operator"], trailing: ["operator trailing"])
        try assertTrivia(instanceUnderTest.precedenceGroups.first, leading: ["precedence group"], trailing: ["precedence group trailing"])
        try assertTrivia(
            instanceUnderTest.conditionalCompilationBlocks.first,
            leading: ["conditional compilation"],
            trailing: ["conditional compilation trailing"]
        )
    }

    // MARK: - Tests: Parent node declarations

    func test_variableBindings_willShareTheDeclarationTrivia() throws {
        let source = #"""
        struct Example {
            // single
            var timeout: Int = 30 // in seconds

            // multiple
            var first: Int = 1, second: Int = 2 // both
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let variables = try XCTUnwrap(instanceUnderTest.structures.first?.variables)
        XCTAssertEqual(variables.count, 3)
        try assertTrivia(variables[0], leading: ["single"], trailing: ["in seconds"])
        try assertTrivia(variables[1], leading: ["multiple"], trailing: ["both"])
        try assertTrivia(variables[2], leading: ["multiple"], trailing: ["both"])
    }

    func test_enumerationCases_willShareTheCaseDeclarationTrivia() throws {
        let source = #"""
        enum Direction {
            // vertical
            case up, down // both

            // horizontal
            case left
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let cases = try XCTUnwrap(instanceUnderTest.enumerations.first?.cases)
        XCTAssertEqual(cases.count, 3)
        try assertTrivia(cases[0], leading: ["vertical"], trailing: ["both"])
        try assertTrivia(cases[1], leading: ["vertical"], trailing: ["both"])
        try assertTrivia(cases[2], leading: ["horizontal"])
    }

    // MARK: - Tests: Placement

    func test_leadingTrivia_willIncludeCommentsAboveAttributes() throws {
        let source = #"""
        // above attributes
        @MainActor
        final class Example {}
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        try assertTrivia(instanceUnderTest.classes.first, leading: ["above attributes"])
    }

    func test_leadingTrivia_willExcludeCommentsBelongingToThePreviousDeclaration() throws {
        let source = #"""
        struct Example {
            var first: Int // first trailing
            // second leading
            var second: Int
        }
        """#
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let variables = try XCTUnwrap(instanceUnderTest.structures.first?.variables)
        try assertTrivia(variables[0], leading: [], trailing: ["first trailing"])
        try assertTrivia(variables[1], leading: ["second leading"])
    }
}
