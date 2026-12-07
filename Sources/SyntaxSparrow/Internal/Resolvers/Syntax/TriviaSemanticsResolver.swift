//
//  TriviaSemanticsResolver.swift
//
//
//  Copyright (c) CheekyGhost Labs 2026. All Rights Reserved.
//

import Foundation
import SwiftSyntax

/// Struct that is responsible for resolving the properties of a ``SyntaxSparrow/TriviaType`` from `Trivia`.
///
/// - Note: Does not conform to `SemanticsResolving` as `Trivia` is not a `SyntaxProtocol` node.
struct TriviaSemanticsResolver {
    // MARK: - Properties

    let node: Trivia

    // MARK: - Lifecycle

    init(node: Trivia) {
        self.node = node
    }

    // MARK: - Resolvers

    func resolvePieces() -> [TriviaType.Piece] {
        var pieces: [TriviaType.Piece] = []
        for piece in node.pieces {
            if let comment = comment(from: piece) {
                pieces.append(.comment(comment))
            } else if let count = newlineCount(of: piece) {
                // Merge line breaks only separated by spaces and tabs, so a blank line is a single `.newlines(2)`
                if case let .newlines(existing) = pieces.last {
                    pieces[pieces.count - 1] = .newlines(existing + count)
                } else {
                    pieces.append(.newlines(count))
                }
            }
        }
        return pieces
    }

    func resolveComments() -> [TriviaType.Comment] {
        node.pieces.compactMap(comment(from:))
    }

    // MARK: - Helpers

    func comment(from piece: TriviaPiece) -> TriviaType.Comment? {
        switch piece {
        case let .lineComment(raw):
            TriviaType.Comment(kind: .line, text: content(of: raw, prefix: "//"), raw: raw)
        case let .docLineComment(raw):
            TriviaType.Comment(kind: .docLine, text: content(of: raw, prefix: "///"), raw: raw)
        case let .blockComment(raw):
            TriviaType.Comment(kind: .block, text: content(of: raw, prefix: "/*", suffix: "*/"), raw: raw)
        case let .docBlockComment(raw):
            TriviaType.Comment(kind: .docBlock, text: content(of: raw, prefix: "/**", suffix: "*/"), raw: raw)
        default:
            nil
        }
    }

    func newlineCount(of piece: TriviaPiece) -> Int? {
        switch piece {
        case let .newlines(count), let .carriageReturns(count), let .carriageReturnLineFeeds(count):
            count
        default:
            nil
        }
    }

    func content(of raw: String, prefix: String, suffix: String = "") -> String {
        var content = Substring(raw)
        if content.hasPrefix(prefix) {
            content = content.dropFirst(prefix.count)
        }
        if !suffix.isEmpty, content.hasSuffix(suffix) {
            content = content.dropLast(suffix.count)
        }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
