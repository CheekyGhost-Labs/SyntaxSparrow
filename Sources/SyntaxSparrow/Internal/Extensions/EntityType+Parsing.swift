//
//  EntityType+Parsing.swift
//
//
//  Copyright (c) CheekyGhost Labs 2023. All Rights Reserved.
//

import Foundation
import SwiftSyntax

extension EntityType {

    var isClosure: Bool {
        switch self {
        case .closure:
            return true
        default:
            return false
        }
    }

    var isTuple: Bool {
        switch self {
        case .closure:
            return true
        default:
            return false
        }
    }


    var isExistential: Bool {
        switch self {
        case .existential:
            return true
        default:
            return false
        }
    }

    var isOpaque: Bool {
        switch self {
        case .opaque:
            return true
        default:
            return false
        }
    }

    var isVoid: Bool {
        switch self {
        case .void:
            return true
        default:
            return false
        }
    }

    static func parseType(_ typeSyntax: TypeSyntaxProtocol, forceTuple: Bool = false) -> EntityType {
        // Variadic: the `...` belongs to the parameter owning the type, so it wraps everything else
        if isVariadicParameterType(typeSyntax) {
            return .variadic(parseUnownedType(typeSyntax, forceTuple: forceTuple))
        }
        return parseUnownedType(typeSyntax, forceTuple: forceTuple)
    }

    /// Parses the type without considering the parameter that owns it.
    private static func parseUnownedType(_ typeSyntax: TypeSyntaxProtocol, forceTuple: Bool) -> EntityType {
        // Identifier: plain names and generics, including those with dedicated cases (`Array<T>`, `Result<T, E>`)
        if let identifierType = typeSyntax.as(IdentifierTypeSyntax.self) {
            return parseIdentifierType(identifierType)
        }

        // Array
        if let arrayTypeSyntax = typeSyntax.as(ArrayTypeSyntax.self) {
            let array = ArrayDecl(arrayTypeSyntax)
            return .array(array)
        }

        // Dictionary
        if let dictTypeSyntax = typeSyntax.as(DictionaryTypeSyntax.self) {
            let dict = DictionaryDecl(dictTypeSyntax)
            return .dictionary(dict)
        }

        // Tuple
        if let tupleTypeSyntax = typeSyntax.as(TupleTypeSyntax.self) {
            if tupleTypeSyntax.elements.count == 1, let innerElement = tupleTypeSyntax.elements.first, !forceTuple {
                return parseType(innerElement.type)
            } else if tupleTypeSyntax.elements.isEmpty {
                let isOptional = tupleTypeSyntax.resolveIsTypeOptional()
                return .void("()", isOptional)
            }
            let tuple = Tuple(node: tupleTypeSyntax)
            return .tuple(tuple)
        }

        // Closure
        if let functionTypeSyntax = typeSyntax.as(FunctionTypeSyntax.self) {
            let closure = Closure(node: functionTypeSyntax)
            return .closure(closure)
        }

        // Optional
        if let optionalType = typeSyntax.as(OptionalTypeSyntax.self) {
            return .optional(parseUnownedType(optionalType.wrappedType, forceTuple: false))
        }

        // Implicitly unwrapped optional
        if let unwrappedType = typeSyntax.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
            return .implicitlyUnwrapped(parseUnownedType(unwrappedType.wrappedType, forceTuple: false))
        }

        // Attributes and specifiers (`@escaping`, `inout`) are exposed by the owning parameter
        if let attributedType = typeSyntax.as(AttributedTypeSyntax.self) {
            return parseUnownedType(attributedType.baseType, forceTuple: forceTuple)
        }

        // Some or Any (Opaque/Existential)
        if let someOrAny = typeSyntax.as(SomeOrAnyTypeSyntax.self) {
            let resolvedType = parseType(someOrAny.constraint)
            if someOrAny.someOrAnySpecifier.tokenKind == .keyword(.any) {
                return .existential(resolvedType)
            } else {
                return .opaque(resolvedType)
            }
        }

        // Member
        if let memberType = typeSyntax.as(MemberTypeSyntax.self) {
            return .member(
                base: parseType(memberType.baseType),
                name: memberType.name.text,
                arguments: parseGenericArguments(memberType.genericArgumentClause)
            )
        }

        // Metatype
        if let metatype = typeSyntax.as(MetatypeTypeSyntax.self) {
            let kind: MetatypeKind
            if metatype.metatypeSpecifier.tokenKind == .keyword(.Protocol) {
                kind = .protocol
            } else {
                kind = .type
            }
            return .metatype(parseType(metatype.baseType), kind: kind)
        }

        // Composition
        if let composition = typeSyntax.as(CompositionTypeSyntax.self) {
            let types = composition.elements.map { parseType($0.type) }
            return .composition(types)
        }

        // Parameter packs
        if let packElement = typeSyntax.as(PackElementTypeSyntax.self) {
            return .packElement(parseType(packElement.pack))
        }
        if let packExpansion = typeSyntax.as(PackExpansionTypeSyntax.self) {
            return .packExpansion(parseType(packExpansion.repetitionPattern))
        }

        // Fallback
        let description = typeSyntax.description.trimmed
        if !description.isEmpty {
            return .simple(description)
        }

        return .empty
    }

    private static func parseIdentifierType(_ identifierType: IdentifierTypeSyntax) -> EntityType {
        if let resultType = Result(identifierType) {
            return .result(resultType)
        }
        if let arrayType = ArrayDecl(identifierType) {
            return .array(arrayType)
        }
        if let setType = SetDecl(identifierType) {
            return .set(setType)
        }
        if let dictType = DictionaryDecl(identifierType) {
            return .dictionary(dictType)
        }
        let name = identifierType.name.text.trimmed
        if name == "Void" {
            let isOptional = identifierType.resolveIsTypeOptional()
            return .void(name, isOptional)
        }
        let arguments = parseGenericArguments(identifierType.genericArgumentClause)
        if arguments.isEmpty {
            return .simple(name)
        }
        return .generic(name: name, arguments: arguments)
    }

    private static func parseGenericArguments(_ clause: GenericArgumentClauseSyntax?) -> [EntityType] {
        guard let clause else { return [] }
        return clause.arguments.map { EntityType($0.argument) }
    }

    static func parseElementList(_ syntax: TupleTypeElementListSyntax, forceTuple: Bool = false) -> EntityType {
        let tuple = Tuple(node: syntax)
        if getEmptyTuple(tuple) != nil {
            let isOptional = syntax.resolveIsSyntaxOptional()
            return .void("()", isOptional)
        }
        // This is probably not needed?
        if let resolvedSingleElement = getSingleTupleElement(tuple), !forceTuple {
            return resolvedSingleElement
        }
        return .tuple(tuple)
    }

    // MARK: - Helpers: Private

    private static func getEmptyTuple(_ tuple: Tuple) -> Tuple? {
        // If the tuple is empty, return the tuple
        if tuple.elements.isEmpty {
            return tuple
        }
        // If the tuple has more than one element return nil
        if tuple.elements.count > 1 {
            return nil
        }

        // Check if the first (and only) element is a tuple
        if case let .tuple(nestedTuple) = tuple.elements.first?.type {
            // Recursively get the nested tuple
            return getEmptyTuple(nestedTuple)
        }

        // If the first (and only) element is not a tuple, return nil
        return nil
    }

    // This is probably not needed
    private static func getSingleTupleElement(_ tuple: Tuple) -> EntityType? {
        guard tuple.elements.count == 1 else { return nil }
        if let result = tuple.elements.first?.type {
            return result
        }
        return nil
    }

    /// `true` when the type belongs to a parameter or tuple element declared as variadic. i.e `values: Int...`
    private static func isVariadicParameterType(_ typeSyntax: TypeSyntaxProtocol) -> Bool {
        guard let owner = typeSyntax.parent else { return false }
        if let parameter = owner.as(FunctionParameterSyntax.self) {
            return parameter.ellipsis != nil
        }
        if let parameter = owner.as(ClosureParameterSyntax.self) {
            return parameter.ellipsis != nil
        }
        if let element = owner.as(TupleTypeElementSyntax.self) {
            return element.ellipsis != nil
        }
        if let parameter = owner.as(EnumCaseParameterSyntax.self) {
            return parameter.variadicEllipsis != nil
        }
        return false
    }
}
