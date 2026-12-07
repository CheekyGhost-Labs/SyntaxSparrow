//
//  GenericRequirementTests.swift
//
//
//  Copyright (c) CheekyGhost Labs 2023. All Rights Reserved.
//

@testable import SyntaxSparrow
import XCTest

final class GenericRequirementTests: XCTestCase {
    // MARK: - Properties

    var instanceUnderTest: SyntaxTree!

    // MARK: - Lifecycle

    override func setUpWithError() throws {
        instanceUnderTest = SyntaxTree(viewMode: .sourceAccurate, sourceBuffer: "")
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    // MARK: - Helpers

    func requirements(in source: String, file: StaticString = #filePath, line: UInt = #line) throws -> [GenericRequirement] {
        instanceUnderTest.updateToSource(source)
        instanceUnderTest.collectChildren()
        let function = try XCTUnwrap(instanceUnderTest.functions.first, file: file, line: line)
        return function.genericRequirements
    }

    // MARK: - Tests

    func test_conformanceAndSameType_willResolveBothSides() throws {
        let source = "func example<C: Collection>(_ value: C) where C.Element: Equatable, C.Element == Int {}"
        let requirements = try requirements(in: source)
        XCTAssertEqual(requirements.map(\.relation), [.conformance, .sameType])
        XCTAssertEqual(requirements.map(\.leftTypeIdentifier), ["C.Element", "C.Element"])
        XCTAssertEqual(requirements.map(\.rightTypeIdentifier), ["Equatable", "Int"])
    }

    func test_classConstraint_willBeConformance() throws {
        let source = "func example<T>(_ value: T) where T: AnyObject {}"
        let requirement = try XCTUnwrap(try requirements(in: source).first)
        XCTAssertEqual(requirement.relation, .conformance)
        XCTAssertEqual(requirement.leftTypeIdentifier, "T")
        XCTAssertEqual(requirement.rightTypeIdentifier, "AnyObject")
    }

    func test_protocolSelfClassConstraint_willBeConformance() throws {
        instanceUnderTest.updateToSource("protocol Cache where Self: AnyObject {}")
        instanceUnderTest.collectChildren()
        let requirement = try XCTUnwrap(instanceUnderTest.protocols.first?.genericRequirements.first)
        XCTAssertEqual(requirement.relation, .conformance)
        XCTAssertEqual(requirement.leftTypeIdentifier, "Self")
        XCTAssertEqual(requirement.rightTypeIdentifier, "AnyObject")
    }

    func test_layoutConstraint_willResolveConstrainedTypeAndConstraint() throws {
        let source = "func example<T, U, V>(_ value: T) where T: _Trivial(32), U: _TrivialAtMost(64, 8), V: _NativeClass {}"
        let requirements = try requirements(in: source)
        XCTAssertEqual(requirements.map(\.relation), [.layout, .layout, .layout])
        XCTAssertEqual(requirements.map(\.leftTypeIdentifier), ["T", "U", "V"])
        XCTAssertEqual(requirements.map(\.rightTypeIdentifier), ["_Trivial(32)", "_TrivialAtMost(64, 8)", "_NativeClass"])
    }
}

// MARK: - Entity Types

extension GenericRequirementTests {
    func test_entityTypes_willResolveStructuredSides() throws {
        let source = "func example<C: Collection, T>(_ value: C, _ other: T) where C.Element == Int, T: Equatable & Sendable {}"
        let requirements = try requirements(in: source)
        XCTAssertEqual(requirements[0].leftType, .member(base: .simple("C"), name: "Element", arguments: []))
        XCTAssertEqual(requirements[0].rightType, .simple("Int"))
        XCTAssertEqual(requirements[1].leftType, .simple("T"))
        XCTAssertEqual(requirements[1].rightType, .composition([.simple("Equatable"), .simple("Sendable")]))
    }

    #if swift(>=6.1)
    func test_entityTypes_forValueSameType_willResolveValueAsWritten() throws {
        let requirement = try XCTUnwrap(try requirements(in: "func example<let N: Int>() where N == 3 {}").first)
        XCTAssertEqual(requirement.relation, .sameType)
        XCTAssertEqual(requirement.leftType, .simple("N"))
        XCTAssertEqual(requirement.rightType, .simple("3"))
    }
    #endif

    func test_entityTypes_forLayoutConstraint_willHaveNoRightType() throws {
        let requirement = try XCTUnwrap(try requirements(in: "func example<T>(_ value: T) where T: _Trivial(32) {}").first)
        XCTAssertEqual(requirement.leftType, .simple("T"))
        XCTAssertNil(requirement.rightType)
    }
}
