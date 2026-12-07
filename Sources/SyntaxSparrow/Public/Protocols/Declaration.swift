//
//  Declaration.swift
//
//
//  Copyright (c) CheekyGhost Labs 2023. All Rights Reserved.
//

import Foundation
import SwiftSyntax

/// Public protocol that any public semantic declarations will conform to. A declaration is considered a semantic element that represents items such as struct, protocol, class, enum, etc
public protocol Declaration: SyntaxRepresenting {
    /// The trivia before the declaration, including any comments above it (and above its attributes).
    ///
    /// For example, the leading trivia of the following class contains the `// Handles networking` comment:
    /// ```swift
    /// // Handles networking
    /// @MainActor
    /// class Service {}
    /// ```
    /// - See: ``SyntaxSparrow/TriviaType``
    var leadingTrivia: TriviaType { get }

    /// The trivia after the declaration on its final line, such as a trailing comment.
    ///
    /// For example, the trailing trivia of the following variable contains the `// in seconds` comment:
    /// ```swift
    /// var timeout: Int = 30 // in seconds
    /// ```
    /// - See: ``SyntaxSparrow/TriviaType``
    var trailingTrivia: TriviaType { get }
}

// MARK: - Default Implementation

public extension Declaration {
    var leadingTrivia: TriviaType {
        TriviaType(node: node.leadingTrivia)
    }

    var trailingTrivia: TriviaType {
        TriviaType(node: node.trailingTrivia)
    }
}
