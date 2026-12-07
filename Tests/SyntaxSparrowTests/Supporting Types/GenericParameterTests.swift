//
//  GenericParameterTests.swift
//
//
//  Copyright (c) CheekyGhost Labs 2023. All Rights Reserved.
//

@testable import SyntaxSparrow
import XCTest

final class GenericParameterTests: XCTestCase {
    // MARK: - Properties

    var instanceUnderTest: SyntaxTree!

    // MARK: - Lifecycle

    override func setUpWithError() throws {
        instanceUnderTest = SyntaxTree(viewMode: .sourceAccurate, sourceBuffer: "")
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    // MARK: - Tests
}

// MARK: - Inherited Type

extension GenericParameterTests {
    func test_inheritedType_willResolveStructuredConstraint() throws {
        instanceUnderTest.updateToSource("func example<A, B: Equatable, C: AnyObject & Sendable, D: Collection<Int>>() {}")
        instanceUnderTest.collectChildren()
        let parameters = try XCTUnwrap(instanceUnderTest.functions.first?.genericParameters)
        XCTAssertNil(parameters[0].inheritedType)
        XCTAssertEqual(parameters[1].inheritedType, .simple("Equatable"))
        XCTAssertEqual(parameters[2].inheritedType, .composition([.simple("AnyObject"), .simple("Sendable")]))
        XCTAssertEqual(parameters[3].inheritedType, .generic(name: "Collection", arguments: [.simple("Int")]))
    }
}
