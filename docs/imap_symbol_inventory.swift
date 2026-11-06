// Source-only contributor documentation inventory. Uses the selected Xcode's SwiftSyntax.
import Foundation
import SwiftParser
import SwiftSyntax

struct Entry: Codable {
    let file: String
    let line: Int
    let endLine: Int
    let name: String
    let owner: String
    let kind: String
    let access: String
    let setter: String?
    let signature: String
    let docStart: Int
    let declarationStart: Int
}
let root = URL(fileURLWithPath: CommandLine.arguments[1])
let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)!
    .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }.sorted { $0.path < $1.path }
let ranks = ["private": 0, "fileprivate": 1, "internal": 2, "package": 3, "public": 4, "open": 5]
var entries: [Entry] = []
// First collect local nominal visibility, so extensions of internal types inherit their ceiling.
var localAccess: [String: String] = [:]
for file in files {
    let tree = Parser.parse(source: try String(contentsOf: file, encoding: .utf8))
    for item in tree.statements {
        guard let d = item.item.as(DeclSyntax.self) else { continue }
        let pair: (String, DeclModifierListSyntax)?
        if let n = d.as(StructDeclSyntax.self) { pair = (n.name.text, n.modifiers) }
        else if let n = d.as(ClassDeclSyntax.self) { pair = (n.name.text, n.modifiers) }
        else if let n = d.as(EnumDeclSyntax.self) { pair = (n.name.text, n.modifiers) }
        else if let n = d.as(ProtocolDeclSyntax.self) { pair = (n.name.text, n.modifiers) }
        else { pair = nil }
        if let (name, mods) = pair {
            localAccess[name] = mods.first(where: { ranks[$0.name.text] != nil })?.name.text ?? "internal"
        }
    }
}
for file in files {
    let source = try String(contentsOf: file, encoding: .utf8)
    let tree = Parser.parse(source: source)
    guard !tree.hasError else { fatalError("Swift parse error in \(file.path)") }
    let converter = SourceLocationConverter(fileName: file.path, tree: tree)
    func walk(_ d: DeclSyntax, owner: String = "", ceiling: String = "public", defaultAccess: String = "internal", enumAccess: String? = nil) {
        var name = "", kind = "", mods = DeclModifierListSyntax([])
        var members: MemberBlockItemListSyntax? = nil
        var signature = ""
        if let n = d.as(StructDeclSyntax.self) { name = n.name.text; kind = "struct"; mods = n.modifiers; members = n.memberBlock.members }
        else if let n = d.as(ClassDeclSyntax.self) { name = n.name.text; kind = "class"; mods = n.modifiers; members = n.memberBlock.members }
        else if let n = d.as(EnumDeclSyntax.self) { name = n.name.text; kind = "enum"; mods = n.modifiers; members = n.memberBlock.members }
        else if let n = d.as(ProtocolDeclSyntax.self) { name = n.name.text; kind = "protocol"; mods = n.modifiers; members = n.memberBlock.members }
        else if let n = d.as(ExtensionDeclSyntax.self) { name = n.extendedType.trimmedDescription; kind = "extension"; mods = n.modifiers; members = n.memberBlock.members }
        else if let n = d.as(FunctionDeclSyntax.self) {
            let isOperator = n.name.text.first.map { !$0.isLetter && $0 != "_" } ?? false
            name = n.name.text + "(" + n.signature.parameterClause.parameters.map { (isOperator ? "_" : $0.firstName.text) + ":" }.joined() + ")"
            kind = "func"; mods = n.modifiers
            signature = n.with(\.body, nil).trimmedDescription
        }
        else if let n = d.as(InitializerDeclSyntax.self) {
            name = "init(" + n.signature.parameterClause.parameters.map { $0.firstName.text + ":" }.joined() + ")"
            kind = "init"; mods = n.modifiers; signature = n.with(\.body, nil).trimmedDescription
        }
        else if let n = d.as(VariableDeclSyntax.self) {
            name = n.bindings.map { $0.pattern.trimmedDescription }.joined(separator: ", ")
            kind = n.bindingSpecifier.text; mods = n.modifiers
        }
        else if let n = d.as(TypeAliasDeclSyntax.self) { name = n.name.text; kind = "typealias"; mods = n.modifiers }
        else if let n = d.as(AssociatedTypeDeclSyntax.self) { name = n.name.text; kind = "associatedtype"; mods = n.modifiers }
        else if let n = d.as(EnumCaseDeclSyntax.self) { name = n.elements.map { $0.name.text }.joined(separator: ", "); kind = "case"; mods = n.modifiers }
        else { return }
        let explicit = mods.first { ranks[$0.name.text] != nil && $0.detail == nil }?.name.text
        var access = explicit ?? (kind == "case" ? enumAccess ?? defaultAccess : defaultAccess)
        var childCeiling = ceiling
        if kind == "extension" {
            childCeiling = localAccess[name] ?? "public"
            // An unqualified extension is a container, not an internal API declaration.
            // Its actual members retain their individual access.
            access = explicit ?? childCeiling
        }
        if ranks[access]! > ranks[childCeiling]! { access = childCeiling }
        let setter = mods.first { $0.detail?.detail.text == "set" }?.name.text
        let start = d.positionAfterSkippingLeadingTrivia.utf8Offset
        let line = converter.location(for: d.positionAfterSkippingLeadingTrivia).line
        let prefix = String(decoding: source.utf8.prefix(start), as: UTF8.self)
        var docStart = line - 1
        let before = prefix.components(separatedBy: "\n")
        var i = before.count - 2
        while i >= 0 && before[i].trimmingCharacters(in: .whitespaces).isEmpty { i -= 1 }
        while i >= 0 && before[i].trimmingCharacters(in: .whitespaces).hasPrefix("///") { docStart = i; i -= 1 }
        if signature.isEmpty { signature = d.trimmedDescription.components(separatedBy: "\n").first ?? "" }
        entries.append(Entry(file: String(file.path.dropFirst(root.path.count + 1)), line: line, endLine: converter.location(for: d.endPositionBeforeTrailingTrivia).line, name: name, owner: owner, kind: kind, access: access, setter: setter, signature: signature, docStart: docStart, declarationStart: line - 1))
        if let members {
            let nextOwner = kind == "extension" ? name : (owner.isEmpty ? name : owner + "/" + name)
            // private extension members are file-scoped, per Swift access control.
            let childDefault = kind == "extension" ? (explicit == "private" ? "fileprivate" : explicit ?? "internal") : (kind == "protocol" ? access : "internal")
            let nextCeiling = kind == "extension" ? childCeiling : access
            for item in members { walk(item.decl, owner: nextOwner, ceiling: nextCeiling, defaultAccess: childDefault, enumAccess: kind == "enum" ? access : nil) }
        }
    }
    for item in tree.statements { if let d = item.item.as(DeclSyntax.self) { walk(d) } }
}
let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
FileHandle.standardOutput.write(try encoder.encode(entries))
