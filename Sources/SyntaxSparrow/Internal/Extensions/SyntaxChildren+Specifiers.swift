//
//  SyntaxChildren+Specifiers.swift
//  
//
//  Created by Michael O'Brien on 20/10/2024.
//

import SwiftSyntax

extension SyntaxChildren {
    
    /// Will assess the children in the current collection and collect supported specifier tokens with a shallow strategy.
    /// Shallow referring to the child being a direct `TokenSyntax` type or a `TypeSpecifierListSyntax` containing
    /// `SimpleTypeSpecifierSyntax` children whose token kind is a supported ``SyntaxSparrow/SpecifierToken``.
    /// - Returns: `[SpecifierToken]`
    func resolveSpecifiers() -> [SpecifierToken] {
        flatMap { child -> [SpecifierToken] in
            // Ignoring experimental `LifetimeTypeSpecifierSyntax` type for now.
            if let specifierListType = child.as(TypeSpecifierListSyntax.self) {
                return specifierListType
                    .compactMap { $0.as(SimpleTypeSpecifierSyntax.self) }
                    .compactMap { SpecifierToken(tokenKind: $0.specifier.tokenKind) }
            }
            // returning expected syntax type (if valid)
            guard let token = child.as(TokenSyntax.self), let specifier = SpecifierToken(tokenKind: token.tokenKind) else {
                return []
            }
            return [specifier]
        }
    }
}
