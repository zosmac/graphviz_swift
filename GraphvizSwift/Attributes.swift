//
//  Attributes.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 5/20/25.
//

import Foundation

/// parsedAttributes contains the decoded attributes.xml
@MainActor
let parsedAttributes = ParsedAttributes()

/// kindMax specifies the size for arrays of attributes by kind
let kindMax = max(AGRAPH, AGNODE, AGEDGE) + 1

/// samenames identifies attributes and types with the same names, in order to distinguish the anchor id for each
let samenames = ["color", "pagedir", "rankdir", "shape", "style"]

/// Attribute reflects a graph, node, or edge property after the graph's setting applied.
struct Attribute: Identifiable, Equatable, Hashable {
    let id: UUID
    let name: String
    let value: String
    let defaultValue: String?
    let simpleType: String
    let enumeration: [String]?

    init(attribute: ParsedAttribute, value: String) {
        self.id = attribute.id
        self.name = attribute.name
        self.value = value
        self.defaultValue = attribute.defaultValue
        self.simpleType = attribute.simpleType
        self.enumeration = attribute.enumeration
    }

    func hash(into hasher: inout Hasher) {  // Hashable
        hasher.combine(id)
    }
}

/// ParsedAttribute defines a graph, node, or edge property parsed from attributes.xml.
final class ParsedAttribute: Comparable {
    static func < (lhs: ParsedAttribute, rhs: ParsedAttribute) -> Bool {  // Comparable
        lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
    }
    static func == (lhs: ParsedAttribute, rhs: ParsedAttribute) -> Bool {  // Equatable
        lhs.name == rhs.name
    }

    let id = UUID()
    let name: String
    var value: String!  // value if set in document, and changed by user in UI
    var defaultValue: String?  // from attributes.xml
    var simpleType = ""
    var enumeration: [String]?  // option values of enumerated type, true/false for boolean
    var doc = ""

    // Identify attribute's complexType membership, and whether it has a default value.
    // These values are only used during parsing.
    var graph: String?
    var subgraph: String?
    var cluster: String?
    var node: String?
    var edge: String?

    init(name: String) {
        self.name = name
        self.value = ""
    }

    // An attribute may apply to a graph, node or edge, so each attribute must be copied to be distinct by kind.
    init(copy: ParsedAttribute, kind: Int, _ defaultValue: String? = nil) {  // Copyable
        self.name = copy.name
        self.simpleType = copy.simpleType
        self.enumeration = copy.enumeration
        self.doc = copy.doc

        // for TextField, use defaultValue for field label
        self.defaultValue = copy.defaultValue
        if defaultValue != "" {
            self.defaultValue = defaultValue  // graph/node/edge default, if defined, overrides
        }
        // for Picker, set value to identify selection, seeding with defaultValue if defined
        var value = ""
        if self.enumeration != nil {
            if let defaultValue = self.defaultValue {
                value = defaultValue
            } else {
                self.enumeration?.insert("", at: 0)
            }
        }
        self.value = value
    }
}

/// Attributes holds the attribute settings for a graph.
struct Attributes {
    let kinds: [[Attribute]]  // by kind: AGRAPH, AGNODE, AGEDGE

    @MainActor
    init(applying settings: [[AnyHashable: Any]]) {
        var kinds = Array(repeating: [Attribute](), count: kindMax)
        // merge document's attribute settings into its attributes
        for (kind, attributes) in parsedAttributes.kinds.enumerated() {
            for attribute in attributes {
                kinds[kind].append(
                    Attribute(
                        attribute: attribute,
                        value: settings[kind][attribute.name] as? String ?? attribute.value
                    )
                )
            }
        }
        self.kinds = kinds
    }
}

/// ParsedAttributes contains Graphviz attributes, by kind of graph, node, or edge, and documentation of the attributes.
@MainActor
final class ParsedAttributes: Sendable {
    let kinds: [[ParsedAttribute]]  // by kind: AGRAPH, AGNODE, AGEDGE
    let documentation: String

    init() {
        let url = Bundle.main.url(
            forResource: "attributes",
            withExtension: "xml"
        )
        let data = try! Data(contentsOf: url!)
        let parser = XMLParser(data: data)
        let delegate = AttributesParser()  // strong here, parser.delegate is unowned(unsafe)
        parser.delegate = delegate
        if !parser.parse() {
            print(
                "parse failed \(parser.parserError?.localizedDescription ?? "")"
            )
        }
        var documentation = """
            <!DOCTYPE html>
            <html lang="en">
            <head>
            <meta charset="utf-8">
            <title>Graphviz Attributes Documentation</title>
            <style>
                :root {
                    color-scheme: light dark; /* Enables support for light-dark() */
                    --background-color: light-dark(#fff, #333);
                    --text-color: light-dark(#000, #fff);
                    --link-color: light-dark(#00f, #aaf);
                    --code-background-color: light-dark(#eee, #666);
                }
                table {
                    border-collapse: collapse; /* Collapse borders for a clean grid */
                }
                th, td {
                    border: 2px solid #888;
                    padding: 4px; /* Add some padding inside cells */
                }
                * {
                    background-color: var(--background-color);
                    color: var(--text-color);
                    font-family: sans-serif;
                    font-size: 10pt;
                }
                h1 > a[href] {
                    font-size: 14pt;
                    font-weight: bold;
                    color: var(--link-color);
                }
                h1 {
                    font-size: 14pt;
                }
                h2 > a[href] {
                    font-size: 12pt;
                    font-weight: bold;
                    color: var(--link-color);
                }
                h2 {
                    font-size: 12pt;
                }
                a[href^="#"] {
                    font-family: Menlo,monospace;
                    font-size: 9pt;
                    color: var(--link-color);
                }
                a[href] {
                    color: var(--link-color);
                }
                code {
                    font-family: Menlo,monospace;
                    font-size: 9pt;
                    background-color: var(--code-background-color);
                    color: var(--text-color);
                }
            </style>
            </head>
            <body id="home">
                <h1 id="overview">Overview</h1>
                    \(delegate.overviewDoc)
            """

        documentation += "\n<h1 id=\"attributes\"><a href=\"https://graphviz.org/doc/info/attrs.html\">Attributes</a></h1>\n"
        var kinds = Array(repeating: [ParsedAttribute](), count: kindMax)
        for attribute in delegate.attributes.sorted() {
            attribute.enumeration = delegate.enumeration[attribute.simpleType]
            documentation += "\n" + attribute.doc

            if let dflt = attribute.graph {
                kinds[AGRAPH].append(ParsedAttribute(copy: attribute, kind: AGRAPH, dflt))
            }
            if let dflt = attribute.node {
                kinds[AGNODE].append(ParsedAttribute(copy: attribute, kind: AGNODE, dflt))
            }
            if let dflt = attribute.edge {
                kinds[AGEDGE].append(ParsedAttribute(copy: attribute, kind: AGEDGE, dflt))
            }
        }
        
        documentation += "\n<h1 id=\"attributetypes\"><a href=\"https://graphviz.org/docs/attr-types/\">Attribute Types</a></h1>\n"
        for key in delegate.simpleTypeDoc.keys.sorted() {
            // print(key)
            if delegate.memberTypes[key] != nil {
                continue // skip documenting type that is a union of existing types
            }
            if let simpleTypeDoc = delegate.simpleTypeDoc[key],
               !simpleTypeDoc.isEmpty
            {
                documentation += simpleTypeDoc
            }
            for attribute in delegate.enumeration.filter({ $0.0 == key }) {
                documentation += "Valid values for <code>\(key)</code> are\n<ul>\n"
                for type in attribute.value {
                    documentation += "<li><code>\(type)</code></li>\n"
                }
                documentation += "</ul>\n"
            }
            documentation += "<code>\(key)</code> is a valid type for\n<ul>\n"
            for attribute in delegate.attributes.filter({
                if let memberTypes = delegate.memberTypes[$0.simpleType],
                   memberTypes.contains(key)
                {
                    return true
                }
                return $0.simpleType == key
            }) {
                // print("\t\(attribute.name)")
                documentation += "<li><a href=\"#\(attribute.name)\">\(attribute.name)</a></li>\n"
            }
            documentation += "</ul>\n"
        }

        self.documentation = documentation + "</body></html>"
        self.kinds = kinds
        let docData = documentation.data(using: .utf8)
        let doc = URL.documentsDirectory.appendingPathComponent("attributesdoc.html")
        do {
            try docData?.write(to: doc)
        } catch {
            print("save failed \(error)")
        }
    }
}

/// AttributesParser reads attributes.xml and parses out the Graphviz attributes.
final class AttributesParser: NSObject, XMLParserDelegate {
    var overviewDoc = ""
    var attributes = [ParsedAttribute]()
    var indices = [String: Int]()
    var enumeration = [String: [String]]()
    var memberTypes = [String: [String]]()
    var simpleTypeDoc = [String: String]()

    // track which XML element within as parsing proceeds
    var inAttribute: String?
    var inSimpleType: String?
    var inComplexType: String?
    var inAnnotation: String?
    var inDocumentation = false

    func addHTML(stringer: () -> String) {
        let string = stringer()
        if inAnnotation != nil {
            overviewDoc += string
        } else if let name = inAttribute {
            if attributes[indices[name]!].doc.isEmpty {
                attributes[indices[name]!].doc = "<h2 id=\"\(name)\"><a href=\"https://graphviz.org/docs/attrs/\(name)/\">\(name)</a> "
                let type = attributes[indices[name]!].simpleType
                if simpleTypeDoc[type] == nil {
                    attributes[indices[name]!].doc += "<i>\(type)</i>"
                } else {
                    if let memberTypes = memberTypes[type] {
                        attributes[indices[name]!].doc += memberTypes.map { type in
                            let id = samenames.contains(type) ? type + "_t" : type
                            return "<a href=\"#\(id)\"><i>\(type)</i></a>"
                        }.joined(separator: " ")
                    } else {
                        let id = samenames.contains(type) ? type + "_t" : type
                        attributes[indices[name]!].doc += "<a href=\"#\(id)\"><i>\(type)</i></a>"
                    }
                }
                attributes[indices[name]!].doc += "</h2>"
            }
            attributes[indices[name]!].doc += string
        } else if let type = inSimpleType {
            if simpleTypeDoc[type] == nil {
                let id = samenames.contains(type) ? type + "_t" : type
                simpleTypeDoc[type] = "\n<h2 id=\"\(id)\"><a href=\"https://graphviz.org/docs/attr-types/\(type)/\">\(type)</a></h2>"
            }
            simpleTypeDoc[type]! += string
        }
    }

    // complete processing of document
    func parserDidEndDocument(
        _ parser: XMLParser
    ) {
        // layout engine enumeration is not set in attributes.xml, instead retrieved at runtime with gvPluginList("layout")
        enumeration["layoutEngine"] = layoutEngines
    }

    // begin handling for element
    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        // print("startelement", elementName, attributeDict)
        if !elementName.hasPrefix("xsd:") && !inDocumentation {
            print("=== non xsd found! === \(elementName)")
            return
        }
        switch elementName {
        case "xsd:attribute":
            if let name = attributeDict["name"] {
                inAttribute = name  // started attribute name= section
                if indices[name] == nil {
                    indices[name] = attributes.count
                    attributes.append(ParsedAttribute(name: name))
                }
                let index = indices[name]!
                attributes[index].simpleType =
                attributeDict["type"] ?? attributes[index].simpleType
                attributes[index].defaultValue = attributeDict["default"]
            } else if let name = attributeDict["ref"],
                      let index = indices[name]
            {
                // defaultValue meanings:
                // - if nil, this attribute is not for this KIND
                // - if among a complexType(i.e. a KIND), set default to non-nil
                // - if not blank, the defaultValue FOR THIS KIND overrides any default set by <attribute name=> tag
                let defaultValue = attributeDict["default"] ?? ""
                switch inComplexType! {
                case "graph":
                    attributes[index].graph = defaultValue
                case "subgraph":
                    attributes[index].subgraph = defaultValue
                case "cluster":
                    attributes[index].cluster = defaultValue
                case "node":
                    attributes[index].node = defaultValue
                case "edge":
                    attributes[index].edge = defaultValue
                default:
                    break
                }
            }
        case "xsd:enumeration":
            if let value = attributeDict["value"] {
                if enumeration[inSimpleType!] == nil {
                    enumeration[inSimpleType!] = [value]
                } else {
                    enumeration[inSimpleType!]! += [value]
                }
            }
        case "xsd:union":
            if let value = attributeDict["memberTypes"] {
                memberTypes[inSimpleType!] = value.split(separator: " ").map {
                    String($0)
                }
            }
        case "xsd:simpleType":
            if let name = attributeDict["name"] {
                inSimpleType = name  // started simpleType section
            }
        case "xsd:complexType":
            if let name = attributeDict["name"] {
                inComplexType = name  // started complexType section
            }
        case "xsd:documentation":
            inDocumentation = true
        case "xsd:annotation":
            if let id = attributeDict["id"] {
                // only top level annotations in the "overview" (special annotation section) have id, to create an anchor target.
                inAnnotation = id  // started special annotation section
                overviewDoc += "<h1 id=\"\(id)\">\(id)</h1>"
            }
            // case "xsd:list":
            // case "xsd:restriction":
            // case "xsd:schema":
        default:
            break
        }
    }

    // conclude handling for element
    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        // print("endelement", elementName)
        switch elementName {
        case "xsd:attribute":
            inAttribute = nil  // ended attribute name= element
        case "xsd:simpleType":
            inSimpleType = nil  // ended simpleType element
        case "xsd:complexType":
            inComplexType = nil  // ended complexType element
        case "xsd:documentation":
            inDocumentation = false
        case "xsd:annotation":
            inAnnotation = nil
        default:
            break
        }
    }

    // CDATA are blocks of html documentation
    func parser(
        _ parser: XMLParser,
        foundCDATA CDATABlock: Data
    ) {
        addHTML { String(decoding: CDATABlock, as: UTF8.self) }
    }

    // foundCharacters are betwen tags, and probably a mistake.
    func parser(
        _ parser: XMLParser,
        foundCharacters string: String
    ) {
        if string.trimmingCharacters(in: .whitespacesAndNewlines).count > 0 {
            // print("Found Unexpected Characters: |\(string)|")
        }
    }
}
