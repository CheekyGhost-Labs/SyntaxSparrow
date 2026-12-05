//
//  SpecifierToken.swift
//
//
//  Copyright (c) CheekyGhost Labs 2025. All Rights Reserved.
//

import SwiftSyntax

/// Represents a type specifier that precedes a parameter type.
///
/// In Swift, type specifiers describe how a value is passed to a function rather than what type it is.
/// They control ownership (`borrowing`, `consuming`), mutability (`inout`), and concurrency behaviour
/// (`sending`, `isolated`) of the argument.
///
/// For example, in the declaration `func process(_ form: inout Form, _ other: consuming Other)`,
/// the first parameter has the `.inout` specifier and the second has the `.consuming` specifier.
///
/// Each case of ``SyntaxSparrow/SpecifierToken`` corresponds to the keyword of a `SimpleTypeSpecifierSyntax` node within a
/// `TypeSpecifierListSyntax`, or a direct specifier `TokenSyntax` (such as the `inoutKeyword` on a tuple type element).
///
/// **Note:** The experimental `LifetimeTypeSpecifierSyntax` is not currently supported.
public enum SpecifierToken: String, Hashable, Codable, CaseIterable, Sendable {
    /// The parameter is passed in-out: changes made within the function are written back to the caller.
    /// For example:
    /// ```swift
    /// func increment(_ value: inout Int)
    /// ```
    case `inout`

    /// The parameter is borrowed: the function receives read-only access without taking ownership.
    /// For example:
    /// ```swift
    /// func inspect(_ buffer: borrowing Buffer)
    /// ```
    case borrowing

    /// The parameter is consumed: the function takes ownership and the caller can no longer use the value.
    /// For example:
    /// ```swift
    /// func store(_ buffer: consuming Buffer)
    /// ```
    case consuming

    /// The parameter is sent: the value is transferred to a different isolation domain and the caller relinquishes access.
    /// For example:
    /// ```swift
    /// func enqueue(_ job: sending Job)
    /// ```
    case sending

    /// The parameter is an isolated actor: the function runs isolated to the given actor instance.
    /// For example:
    /// ```swift
    /// func update(_ store: isolated Store)
    /// ```
    case isolated

    // MARK: - Lifecycle

    /// Initializer that accepts a token kind and returns the matching specifier, if any.
    init?(tokenKind: TokenKind) {
        guard case let .keyword(keyword) = tokenKind else { return nil }
        switch keyword {
        case .inout:
            self = .inout
        case .borrowing:
            self = .borrowing
        case .consuming:
            self = .consuming
        case .sending:
            self = .sending
        case .isolated:
            self = .isolated
        default:
            return nil
        }
    }
}
