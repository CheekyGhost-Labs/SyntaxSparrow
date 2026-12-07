//
//  EntityType.swift
//
//
//  Copyright (c) CheekyGhost Labs 2023. All Rights Reserved.
//

import Foundation
import SwiftSyntax

/// An ``EntityType`` represents a type being referenced by a property or parameter. It is encapsulated in the ``EntityType``
/// enumeration to provide a more simple entry point when working with sets of parameter inputs and properties.
/// By default a ``SyntaxSparrow/EntityType/simple(_:)`` type will be used with a string representation of the declared type.
/// Initial support for some complex types, such as closures, tuples, and results is provided.
/// As support for more complex types are added they will be added as a dedicated enumeration case to the `EntityType`
public indirect enum EntityType: Equatable, Hashable, CustomStringConvertible {
    // MARK: - Supplementary

    /// The kinds of metatype.
    public enum MetatypeKind: String, Equatable, Hashable, Sendable {
        /// The metatype of a concrete type. i.e `String.Type`
        case type = "Type"
        /// The metatype of a protocol itself. i.e `Codable.Protocol`
        case `protocol` = "Protocol"
    }

    // MARK: - Cases

    /// A `simple` type refers to a named type without any nested or related syntax. i.e `String`, `T`
    ///
    /// **Note:** This is also used for any unsupported syntax types, holding the type as written.
    case simple(_ type: String)

    /// A `array` type is used when a parameter's type is a valid ``SyntaxSparrow/ArrayDecl`` type.
    ///
    /// The `Array` supports `isOptional` to derive if the type has the optional/`?` suffix.
    ///
    /// For example,
    /// ```swift
    /// func example(names: [String])
    /// func example(names: Array<String>)
    /// ```
    /// would have a type of `.array(Array)` where the ``SyntaxSparrow/ArrayDecl`` has the `elementType` of `.simple("String")`.
    case array(_ array: ArrayDecl)

    /// A `array` type is used when a parameter's type is a valid ``SyntaxSparrow/SetDecl`` type.
    ///
    /// The `Set` supports `isOptional` to derive if the type has the optional/`?` suffix.
    ///
    /// For example,
    /// ```swift
    /// func example(names: Set<String>)
    /// ```
    /// would have a type of `.set(Set)` where the ``SyntaxSparrow/SetDecl`` has the `elementType` of `.simple("String")`.
    case set(_ set: SetDecl)

    /// A `array` type is used when a parameter's type is a valid ``SyntaxSparrow/DictionaryDecl`` type.
    ///
    /// The `Set` supports `isOptional` to derive if the type has the optional/`?` suffix.
    ///
    /// For example,
    /// ```swift
    /// func example(names: [String: Int])
    /// func example(names: Dictionary<String, Int>)
    /// ```
    /// would have a type of `.dictionary(DictionaryDecl)` where the ``SyntaxSparrow/DictionaryDecl`` has
    /// the `keyType` of `.simple("String")` and the `.elementType` of `.simple("Int")`.
    case dictionary(_ dictionary: DictionaryDecl)

    /// A `tuple` type is used when a parameter's type is a valid ``SyntaxSparrow/Tuple`` type.
    ///
    /// The `Tuple` type supports `isOptional` to derive if the type has the optional/`?` suffix.
    ///
    /// For example,
    /// ```swift
    /// func example(withPerson person: (name: String, age: Int)) { ... }
    /// ```
    /// would have a type of `.tuple(Tuple)` where the ``SyntaxSparrow/Tuple`` has `Parameter`arguments with types `.simple("String"), .simple("Int")`
    case tuple(_ tuple: Tuple)

    /// A `closure` type is used when a parameter's type resolves to a valid `Closure`.
    ///
    /// The `Closure` type supports `isOptional` to derive if the type has the optional/`?` suffix.
    ///
    /// For example,
    /// ```swift
    /// func example(_ handler: (name: String, age: Int) -> Void) { ... }
    /// ```
    /// would have a type of `.closure(Closure)` where the `Closure` has input arguments with types `.simple("String"), .simple("Int")`
    case closure(_ closure: Closure)

    /// A `result` type is used when a parameter's type resolves to a valid `Result`.
    ///
    /// The `Result` type supports `isOptional` to derive if the type has the optional/`?` suffix.
    ///
    /// For example,
    /// ```swift
    /// func processResult(_ result: Result<String, Error>) { ... }
    /// ```
    /// would have a type of `.result(Result)` where the `Result` type represents a computation that can either result in a value of type `String`
    /// (the success case) or an `Error` (the failure case).
    case result(_ result: Result)

    /// A `void` type is used when a parameter's type resolves to `Void`. It includes the raw declaration (`"Void"` or `"()"`) includes if the type is optional.
    ///
    /// For example,
    /// ```swift
    /// func example(_ handler: ()) { ... }
    /// func example(_ handler: Void) { ... }
    /// func example(_ handler: () -> Void) { ... }
    /// ```
    /// - The first function would have a parameter with the type `.void`
    /// - The second function would have a parameter with the type `.void`
    /// - The third function would have a parameter with the type `.closure(Closure)` where the closure input and output are both `.void`
    case void(_ raw: String, _ isOptional: Bool)

    /// An `existential` type is used when a parameter's type uses the `any` keyword to represent an existential type.
    ///
    /// Existential types allow for runtime polymorphism by erasing the concrete type behind a protocol constraint.
    ///
    /// For example,
    /// ```swift
    /// func example(handler: any Sendable) { ... }
    /// func example(items: [any Codable]) { ... }
    /// ```
    /// would have types of `.existential(.simple("Sendable"))` and `.array(ArrayDecl)` where the array's `elementType`
    /// is `.existential(.simple("Codable"))` respectively.
    ///
    /// **Note:** The `any` keyword was introduced in Swift 5.7 to explicitly denote existential types, making the distinction
    /// between existential and opaque types clear in the type system.
    case existential(_ type: EntityType)

    /// An `opaque` type is used when a parameter's type uses the `some` keyword to represent an opaque type.
    ///
    /// Opaque types provide compile-time polymorphism by hiding the concrete type behind a protocol constraint while
    /// preserving type identity. Unlike existential types, opaque types guarantee the same underlying concrete type
    /// is used consistently.
    ///
    /// For example,
    /// ```swift
    /// func example() -> some View { ... }
    /// func example(handler: some Sendable) { ... }
    /// ```
    /// would have return/parameter types of `.opaque(.simple("View"))` and `.opaque(.simple("Sendable"))` respectively.
    ///
    /// **Note:** Opaque types are commonly used with SwiftUI's `View` protocol and were introduced in Swift 5.1,
    /// with the `some` keyword extended to parameter position in Swift 5.7.
    case opaque(_ type: EntityType)

    /// A `variadic` type is used when a parameter accepts a variadic argument.
    ///
    /// For example,
    /// ```swift
    /// func example(names: String...) { ... }
    /// ```
    /// would have a parameter type of `.variadic(.simple("String"))`
    case variadic(_ type: EntityType)

    /// An `optional` type wraps a type declared as optional.
    ///
    /// For example,
    /// ```swift
    /// func example(name: String?, names: [String]?) { ... }
    /// ```
    /// would have parameter types of `.optional(.simple("String"))` and `.optional(.array(ArrayDecl))` respectively.
    ///
    /// **Note:** Existing `isOptional` properties (such as ``SyntaxSparrow/Parameter/isOptional``) remain available.
    case optional(_ type: EntityType)

    /// An `implicitlyUnwrapped` type wraps a type declared as an implicitly unwrapped optional.
    ///
    /// For example,
    /// ```swift
    /// var name: String!
    /// ```
    /// would have a type of `.implicitlyUnwrapped(.simple("String"))`
    case implicitlyUnwrapped(_ type: EntityType)

    /// A `generic` type is a named type with generic arguments, other than those with a dedicated case (such as arrays,
    /// sets, dictionaries and results).
    ///
    /// For example,
    /// ```swift
    /// func example(box: Box<String>, pair: Pair<Int, String>) { ... }
    /// ```
    /// would have parameter types of `.generic(name: "Box", arguments: [.simple("String")])` and
    /// `.generic(name: "Pair", arguments: [.simple("Int"), .simple("String")])` respectively.
    case generic(name: String, arguments: [EntityType])

    /// A `member` type is a type nested within another type.
    ///
    /// For example,
    /// ```swift
    /// func example<T: Collection>(element: T.Element, value: Factory.Value, item: Outer.Inner<Int>) { ... }
    /// ```
    /// would have parameter types of:
    /// - `.member(base: .simple("T"), name: "Element", arguments: [])`
    /// - `.member(base: .simple("Factory"), name: "Value", arguments: [])`
    /// - `.member(base: .simple("Outer"), name: "Inner", arguments: [.simple("Int")])`
    case member(base: EntityType, name: String, arguments: [EntityType])

    /// A `metatype` type refers to the type of a type.
    ///
    /// For example,
    /// ```swift
    /// func example(type: String.Type, kind: Codable.Protocol) { ... }
    /// ```
    /// would have parameter types of `.metatype(.simple("String"), kind: .type)` and
    /// `.metatype(.simple("Codable"), kind: .protocol)` respectively.
    case metatype(_ type: EntityType, kind: MetatypeKind)

    /// A `composition` type combines several types with `&`.
    ///
    /// For example,
    /// ```swift
    /// func example(value: any Equatable & Sendable) { ... }
    /// ```
    /// would have a parameter type of `.existential(.composition([.simple("Equatable"), .simple("Sendable")]))`
    case composition(_ types: [EntityType])

    /// A `packElement` type refers to an element of a parameter pack using the `each` keyword.
    ///
    /// For example, `each T` would be `.packElement(.simple("T"))`
    case packElement(_ type: EntityType)

    /// A `packExpansion` type expands a parameter pack using the `repeat` keyword.
    ///
    /// For example,
    /// ```swift
    /// func example<each T>(values: repeat each T) { ... }
    /// ```
    /// would have a parameter type of `.packExpansion(.packElement(.simple("T")))`
    case packExpansion(_ type: EntityType)

    /// An `empty` type refers to a when a parameter or property is partially declared and does not have a type defined.
    ///
    /// **Note:** This is not best practice, but as the parser can iterate over these declarations, it avoids having an optional type to work with.
    case empty

    // MARK: - Conformance: CustomStringConvertible

    public var description: String {
        switch self {
        case let .simple(type):
            return type
        case let .array(array):
            return array.description
        case let .set(set):
            return set.description
        case let .dictionary(dictionary):
            return dictionary.description
        case let .tuple(tuple):
            return tuple.description
        case let .closure(closure):
            return closure.description
        case let .result(result):
            return result.description
        case let .void(rawType, _):
            return rawType
        case let .existential(wrapped):
            return "any \(wrapped.description)"
        case let .opaque(wrapped):
            return "some \(wrapped.description)"
        case let .variadic(wrapped):
            return "\(wrapped.description)..."
        case let .optional(wrapped):
            return "\(wrapped.descriptionForSuffix)?"
        case let .implicitlyUnwrapped(wrapped):
            return "\(wrapped.descriptionForSuffix)!"
        case let .generic(name, arguments):
            return name + Self.argumentsDescription(arguments)
        case let .member(base, name, arguments):
            return "\(base.descriptionForSuffix).\(name)" + Self.argumentsDescription(arguments)
        case let .metatype(wrapped, kind):
            return "\(wrapped.descriptionForSuffix).\(kind.rawValue)"
        case let .composition(types):
            return types.map(\.description).joined(separator: " & ")
        case let .packElement(wrapped):
            return "each \(wrapped.description)"
        case let .packExpansion(wrapped):
            return "repeat \(wrapped.description)"
        case .empty:
            return ""
        }
    }

    /// The description to use when a suffix (such as `?`, `!`, `.Type` or `.Element`) follows the type. Types that would
    /// otherwise read differently are wrapped in parentheses. i.e `((Int) -> Void)?` and `(any Codable)?`
    var descriptionForSuffix: String {
        switch self {
        case .closure, .existential, .opaque, .composition, .packElement, .packExpansion:
            return "(\(description))"
        default:
            return description
        }
    }

    static func argumentsDescription(_ arguments: [EntityType]) -> String {
        guard !arguments.isEmpty else { return "" }
        let joined = arguments.map(\.description).joined(separator: ", ")
        return "<\(joined)>"
    }

    // MARK: - Lifecycle

    /// Creates a new ``SyntaxSparrow/EntityType`` instance from a `TypeSyntax` node.
    public init(_ typeSyntax: TypeSyntax) {
        self = EntityType.parseType(typeSyntax)
    }

    #if swift(>=6.1)
    /// Creates a new ``SyntaxSparrow/EntityType`` instance from a `GenericArgumentSyntax.Argument` node.
    public init(_ argument: GenericArgumentSyntax.Argument) {
        switch argument {
        case .type(let typeSyntax):
            self = EntityType.parseType(typeSyntax)
        default:
            self = .empty
        }
    }
    #endif
}
