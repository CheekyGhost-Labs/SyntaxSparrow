//
//  EnumCaseParameterSyntax+Variadic.swift
//
//
//  Copyright (c) CheekyGhost Labs 2026. All Rights Reserved.
//

import Foundation
import SwiftSyntax

extension EnumCaseParameterSyntax {
    /// The ellipsis marking the parameter as variadic, if any.
    ///
    /// Variadic associated values are not valid Swift, so the parser places the `...` as an unexpected token after the final
    /// parameter in the clause. Only the final parameter can own it.
    var variadicEllipsis: TokenSyntax? {
        guard
            let clause = parent?.parent?.as(EnumCaseParameterClauseSyntax.self),
            clause.parameters.last?.id == id,
            let token = clause.unexpectedBetweenParametersAndRightParen?.children(viewMode: .fixedUp).first?.as(TokenSyntax.self),
            token.tokenKind == .postfixOperator("...")
        else {
            return nil
        }
        return token
    }
}
