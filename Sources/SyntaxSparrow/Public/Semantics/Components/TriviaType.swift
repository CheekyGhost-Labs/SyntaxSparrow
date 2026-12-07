//
//  TriviaType.swift
//
//
//  Copyright (c) CheekyGhost Labs 2026. All Rights Reserved.
//

import Foundation
import SwiftSyntax

/// Struct representing the trivia surrounding a syntax element, such as the comments and line breaks before or after a
/// declaration.
///
/// Trivia is everything that is not code: whitespace, line breaks and comments. ``SyntaxSparrow/TriviaType`` exposes
/// the parts that carry meaning as ``SyntaxSparrow/TriviaType/Piece`` values, in source order. Spaces and tabs are
/// dropped.
///
/// For example, the leading trivia of the following function:
/// ```swift
/// /// Loads the item.
/// // TODO: Add caching
/// func load() {}
/// ```
/// has the pieces:
/// - `.comment(Comment(kind: .docLine, text: "Loads the item.", raw: "/// Loads the item."))`
/// - `.newlines(1)`
/// - `.comment(Comment(kind: .line, text: "TODO: Add caching", raw: "// TODO: Add caching"))`
/// - `.newlines(1)`
///
/// - Note: Named with a `Type` suffix to avoid conflicting with `SwiftSyntax.Trivia`. Does not conform to
/// ``SyntaxSparrow/DeclarationComponent`` as `Trivia` is not a `SyntaxProtocol` node.
public struct TriviaType: Hashable, Equatable, CustomStringConvertible {
    // MARK: - Supplementary

    /// A meaningful part of the trivia.
    public enum Piece: Hashable, Equatable {
        /// A comment.
        case comment(Comment)
        /// One or more consecutive line breaks. Spaces and tabs between them do not split the count, so a blank line is
        /// `.newlines(2)`.
        case newlines(Int)
    }

    /// A comment within trivia.
    public struct Comment: Hashable, Equatable, CustomStringConvertible {
        /// The kinds of comment.
        public enum Kind: Hashable, Equatable {
            /// A line comment: `// comment`
            case line
            /// A block comment: `/* comment */`
            case block
            /// A documentation line comment: `/// comment`
            case docLine
            /// A documentation block comment: `/** comment */`
            case docBlock
        }

        /// The kind of comment.
        public let kind: Kind

        /// The comment's content without its markers, trimmed of surrounding whitespace.
        ///
        /// For example:
        /// - `// note` // `"note"`
        /// - `/* note */` // `"note"`
        public let text: String

        /// The comment as written, including its markers. i.e `"// note"`
        public let raw: String

        public var description: String {
            raw
        }

        public init(kind: Kind, text: String, raw: String) {
            self.kind = kind
            self.text = text
            self.raw = raw
        }
    }

    // MARK: - Properties

    /// The trivia being represented.
    public let node: Trivia

    /// The comments and line breaks within the trivia, in source order.
    public var pieces: [Piece] { resolver.resolvePieces() }

    /// The comments within the trivia, in source order.
    public var comments: [Comment] { resolver.resolveComments() }

    public var description: String {
        node.description
    }

    // MARK: - Properties: Resolving

    private(set) var resolver: TriviaSemanticsResolver

    // MARK: - Lifecycle

    /// Creates a new ``SyntaxSparrow/TriviaType`` instance from `Trivia`.
    public init(node: Trivia) {
        self.node = node
        resolver = TriviaSemanticsResolver(node: node)
    }

    // MARK: - Equatable/Hashable

    public static func == (lhs: TriviaType, rhs: TriviaType) -> Bool {
        lhs.description == rhs.description
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(description)
    }
}
