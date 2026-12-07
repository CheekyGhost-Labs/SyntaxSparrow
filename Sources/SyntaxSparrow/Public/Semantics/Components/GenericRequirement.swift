//
//  GenericRequirement.swift
//
//
//  Copyright (c) CheekyGhost Labs 2023. All Rights Reserved.
//

import Foundation
import SwiftSyntax

/// Struct representing a requirement in a generic `where` clause.
///
/// A generic type or function can specify one or more requirements in a `where` clause before the opening curly brace `{`
/// of its body. Each requirement establishes a ``SyntaxSparrow/GenericRequirement/Relation`` between a left-hand side and a
/// right-hand side.
///
/// For example, in the following declaration, two generic requirements are defined:
/// ```swift
/// func difference<C1: Collection, C2: Collection>(between lhs: C1, and rhs: C2) -> [C1.Element]
///     where C1.Element: Equatable, C1.Element == C2.Element { ... }
/// ```
/// | Requirement | `relation` | `leftTypeIdentifier` | `rightTypeIdentifier` |
/// |---|---|---|---|
/// | `C1.Element: Equatable` | `.conformance` | `"C1.Element"` | `"Equatable"` |
/// | `C1.Element == C2.Element` | `.sameType` | `"C1.Element"` | `"C2.Element"` |
///
/// Class constraints such as `Self: AnyObject` or `T: AnyObject` are `.conformance` relations:
/// ```swift
/// protocol Cache where Self: AnyObject { ... }
/// ```
/// | Requirement | `relation` | `leftTypeIdentifier` | `rightTypeIdentifier` |
/// |---|---|---|---|
/// | `Self: AnyObject` | `.conformance` | `"Self"` | `"AnyObject"` |
///
/// A `.layout` relation is only used for the underscored layout constraints, such as `_Trivial`, `_TrivialAtMost` or
/// `_NativeClass`. These are rarely seen outside the standard library (mostly within `@_specialize` attributes).
/// ```swift
/// func copy<T>(_ value: T) where T: _Trivial(32) { ... }
/// ```
/// | Requirement | `relation` | `leftTypeIdentifier` | `rightTypeIdentifier` |
/// |---|---|---|---|
/// | `T: _Trivial(32)` | `.layout` | `"T"` | `"_Trivial(32)"` |
public struct GenericRequirement: DeclarationComponent {
    // MARK: - Supplementary

    /**
     A relation between the two types identified
     in the generic requirement.

     For example,
     the declaration `struct S<T: Equatable>`
     has a single generic requirement
     that the type identified by `"T"`
     conforms to the type identified by `"Equatable"`.
     */
    public enum Relation: String, Hashable, Codable {
        /**
         The type identified on the left-hand side is equivalent to
         the type identified on the right-hand side of the generic requirement.
         */
        case sameType

        /**
          The type identified on the left-hand side conforms to
          the type identified on the right-hand side of the generic requirement.
         */
        case conformance

        /// The type on the left-hand side has the memory layout described on the right-hand side, using one of the
        /// underscored layout constraints (such as `_Trivial`, `_TrivialAtMost` or `_NativeClass`).
        ///
        /// For example:
        /// ```swift
        /// func copy<T>(_ value: T) where T: _Trivial(32) { ... }
        /// ```
        /// - `leftTypeIdentifier` is `"T"`
        /// - `rightTypeIdentifier` is `"_Trivial(32)"`
        ///
        /// **Note:** Class constraints such as `T: AnyObject` are not layout requirements; they are ``conformance``
        /// relations.
        case layout
    }

    // MARK: - Properties: DeclarationComponent

    public var node: GenericRequirementSyntax { resolver.node }

    // MARK: - Properties

    /// The relation between the two identified types.
    public var relation: Relation { resolver.resolveRelation() }

    /// The left-hand side of the requirement: the type being constrained.
    ///
    /// For example:
    /// - `where T: Equatable` // `"T"`
    /// - `where C.Element == Int` // `"C.Element"`
    /// - `where Self: AnyObject` // `"Self"`
    /// - `where T: _Trivial(32)` // `"T"`
    public var leftTypeIdentifier: String { resolver.resolveLeftType() }

    /// The right-hand side of the requirement: the type or layout constraint the left-hand side must satisfy.
    ///
    /// For example:
    /// - `where T: Equatable` // `"Equatable"`
    /// - `where C.Element == Int` // `"Int"`
    /// - `where Self: AnyObject` // `"AnyObject"`
    /// - `where T: _Trivial(32)` // `"_Trivial(32)"` (a layout constraint, not a type)
    public var rightTypeIdentifier: String { resolver.resolveRightType() }

    /// The ``SyntaxSparrow/EntityType`` of the left-hand side: the type being constrained.
    ///
    /// For example:
    /// - `where T: Equatable` // `.simple("T")`
    /// - `where C.Element == Int` // `.member(base: .simple("C"), name: "Element", arguments: [])`
    /// - `where Self: AnyObject` // `.simple("Self")`
    /// - `where T: _Trivial(32)` // `.simple("T")`
    ///
    /// - See: ``SyntaxSparrow/GenericRequirement/leftTypeIdentifier`` for the left-hand side as written.
    public var leftType: EntityType { resolver.resolveLeftEntityType() }

    /// The ``SyntaxSparrow/EntityType`` of the right-hand side: the type the left-hand side must satisfy.
    ///
    /// For example:
    /// - `where T: Equatable` // `.simple("Equatable")`
    /// - `where T: Equatable & Sendable` // `.composition([.simple("Equatable"), .simple("Sendable")])`
    /// - `where C.Element == Int` // `.simple("Int")`
    /// - `where T: _Trivial(32)` // `nil`, as a layout constraint is not a type (see
    ///   ``SyntaxSparrow/GenericRequirement/rightTypeIdentifier`` for `"_Trivial(32)"`)
    ///
    /// **Note:** A value in a same-type requirement (`where N == 3`) resolves as `.simple("3")`.
    public var rightType: EntityType? { resolver.resolveRightEntityType() }

    // MARK: - Properties: SyntaxChildCollecting

    private(set) var resolver: GenericRequirementSemanticsResolver

    // MARK: - Lifecycle

    /// Creates a new ``SyntaxSparrow/GenericRequirement`` instance from an `GenericRequirementSyntax` node.
    public init(node: GenericRequirementSyntax) {
        resolver = GenericRequirementSemanticsResolver(node: node)
    }

    /**
     Creates and returns generic requirements initialized from a
     generic requirement list syntax node.

     - Parameter from: The generic requirement list syntax node, or `nil`.
     - Returns: An array of generic requirements, or `nil` if the node is `nil`.
     */
    public static func fromRequirementList(from node: GenericRequirementListSyntax?) -> [GenericRequirement] {
        guard let node = node else { return [] }
        return node.compactMap { GenericRequirement(node: $0) }
    }
}
