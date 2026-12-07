//
//  GenericRequirementSemanticsResolver.swift
//
//
//  Copyright (c) CheekyGhost Labs 2023. All Rights Reserved.
//

import Foundation
import SwiftSyntax

/// `DeclarationSemanticsResolving` conforming struct that is responsible for exploring, retrieving properties, and collecting children of a
/// `GenericRequirementSyntax` node.
/// It exposes the expected properties of a `GenericRequirement` via resolving methods
struct GenericRequirementSemanticsResolver: SemanticsResolving {
    // MARK: - Properties: SemanticsResolving

    typealias Node = GenericRequirementSyntax

    let node: Node

    // MARK: - Lifecycle

    init(node: GenericRequirementSyntax) {
        self.node = node
    }

    // MARK: - Resolvers

    func resolveLeftType() -> String {
        switch node.requirement {
        case let .sameTypeRequirement(syntax):
            return syntax.leftType.description.trimmed
        case let .conformanceRequirement(syntax):
            return syntax.leftType.description.trimmed
        case let .layoutRequirement(syntax):
            return syntax.type.description.trimmed
        }
    }

    func resolveRightType() -> String {
        switch node.requirement {
        case let .sameTypeRequirement(syntax):
            return syntax.rightType.description.trimmed
        case let .conformanceRequirement(syntax):
            return syntax.rightType.description.trimmed
        case let .layoutRequirement(syntax):
            return resolveLayoutConstraint(syntax)
        }
    }

    func resolveLeftEntityType() -> EntityType {
        switch node.requirement {
        case let .sameTypeRequirement(syntax):
            return entityType(fromSameTypeSide: syntax.leftType)
        case let .conformanceRequirement(syntax):
            return EntityType(syntax.leftType)
        case let .layoutRequirement(syntax):
            return EntityType(syntax.type)
        }
    }

    func resolveRightEntityType() -> EntityType? {
        switch node.requirement {
        case let .sameTypeRequirement(syntax):
            return entityType(fromSameTypeSide: syntax.rightType)
        case let .conformanceRequirement(syntax):
            return EntityType(syntax.rightType)
        case .layoutRequirement:
            return nil
        }
    }

    #if swift(>=6.1)
    // swift-syntax 601 (Swift 6.1+) allows value expressions in same-type requirements (`where N == 3`)
    func entityType(fromSameTypeSide side: SameTypeRequirementSyntax.LeftType) -> EntityType {
        switch side {
        case let .type(typeSyntax):
            return EntityType(typeSyntax)
        case let .expr(exprSyntax):
            return .simple(exprSyntax.description.trimmed)
        }
    }

    func entityType(fromSameTypeSide side: SameTypeRequirementSyntax.RightType) -> EntityType {
        switch side {
        case let .type(typeSyntax):
            return EntityType(typeSyntax)
        case let .expr(exprSyntax):
            return .simple(exprSyntax.description.trimmed)
        }
    }
    #else
    func entityType(fromSameTypeSide side: TypeSyntax) -> EntityType {
        EntityType(side)
    }
    #endif

    /// Resolves the layout constraint as written, including any size and alignment. i.e `_Trivial(32, 8)`
    func resolveLayoutConstraint(_ syntax: LayoutRequirementSyntax) -> String {
        var constraint = syntax.layoutSpecifier.text.trimmed
        guard let size = syntax.size else { return constraint }
        constraint += "(\(size.text.trimmed)"
        if let alignment = syntax.alignment {
            constraint += ", \(alignment.text.trimmed)"
        }
        constraint += ")"
        return constraint
    }

    func resolveRelation() -> GenericRequirement.Relation {
        switch node.requirement {
        case .sameTypeRequirement:
            return .sameType
        case .conformanceRequirement:
            return .conformance
        case .layoutRequirement:
            return .layout
        }
    }
}
