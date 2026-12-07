//
//  TriviaTypeTests.swift
//
//
//  Copyright (c) CheekyGhost Labs 2026. All Rights Reserved.
//

@testable import SyntaxSparrow
import XCTest

final class TriviaTypeTests: XCTestCase {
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

    func leadingTriviaOfFirstFunction(in source: String) throws -> TriviaType {
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let function = try XCTUnwrap(instanceUnderTest.functions.first)
        return function.leadingTrivia
    }

    // MARK: - Tests: Comments

    func test_commentKinds_willResolveKindTextAndRaw() throws {
        let source = #"""
        /// Documentation line
        /** Documentation block */
        // Line comment
        /* Block comment */
        func example() {}
        """#
        let trivia = try leadingTriviaOfFirstFunction(in: source)
        XCTAssertEqual(trivia.comments, [
            .init(kind: .docLine, text: "Documentation line", raw: "/// Documentation line"),
            .init(kind: .docBlock, text: "Documentation block", raw: "/** Documentation block */"),
            .init(kind: .line, text: "Line comment", raw: "// Line comment"),
            .init(kind: .block, text: "Block comment", raw: "/* Block comment */"),
        ])
    }

    func test_commentText_willTrimWhitespaceButKeepContent() throws {
        let source = #"""
        //no space
        //    indented
        /*
          multi
          line
        */
        func example() {}
        """#
        let trivia = try leadingTriviaOfFirstFunction(in: source)
        XCTAssertEqual(trivia.comments.map(\.text), ["no space", "indented", "multi\n  line"])
        XCTAssertEqual(trivia.comments[0].description, "//no space")
    }

    // MARK: - Tests: Pieces

    func test_pieces_willIncludeCommentsAndNewlinesInOrder_droppingSpaces() throws {
        let source = #"""
        // first

        // second
        func example() {}
        """#
        let trivia = try leadingTriviaOfFirstFunction(in: source)
        XCTAssertEqual(trivia.pieces, [
            .comment(.init(kind: .line, text: "first", raw: "// first")),
            .newlines(2),
            .comment(.init(kind: .line, text: "second", raw: "// second")),
            .newlines(1),
        ])
    }

    func test_pieces_willMergeNewlinesSeparatedByIndentation() throws {
        let source = "struct Container {\n    // marker\n    \n    func example() {}\n}"
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let function = try XCTUnwrap(instanceUnderTest.structures.first?.functions.first)
        XCTAssertEqual(function.leadingTrivia.pieces, [
            .newlines(1),
            .comment(.init(kind: .line, text: "marker", raw: "// marker")),
            .newlines(2),
        ])
    }

    func test_noTrivia_willResolveEmpty() throws {
        let trivia = try leadingTriviaOfFirstFunction(in: "func example() {}")
        XCTAssertTrue(trivia.pieces.isEmpty)
        XCTAssertTrue(trivia.comments.isEmpty)
    }

    // MARK: - Tests: Equatable

    func test_equality_willCompareSourceTrivia() throws {
        let first = try leadingTriviaOfFirstFunction(in: "// a\nfunc example() {}")
        let second = try leadingTriviaOfFirstFunction(in: "// a\nfunc other() {}")
        let third = try leadingTriviaOfFirstFunction(in: "// b\nfunc example() {}")
        XCTAssertEqual(first, second)
        XCTAssertNotEqual(first, third)
        XCTAssertEqual(first.description, "// a\n")
    }
}
