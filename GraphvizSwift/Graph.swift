//
//  Graph.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 6/12/25.
//

import SwiftUI
import UniformTypeIdentifiers

/// Graph bridges a Graphviz document to its views.
@Observable @MainActor
final class Graph {
    var text: String
    var settings: [[String: String]]
    var attributes: Attributes
    var rendering: Data
    var logMessages: LogMessages

    init(
        text: String,
        viewType: String,
        settings overrides: [[String: String]]
    ) {
        print("init graph")

        var overrides = overrides
        var settings = Array(repeating: [String: String](), count: kindMax)
        let logMessages = LogMessages()
        let logHandler = LogHandler(logMessages: logMessages)

        let rendering = logHandler.capture {
            print(
                "RENDER for \(viewType) \(UTType(filenameExtension: viewType)!)"
            )
            guard let graph = agmemread(text + "\n") else { return Data() }
            defer { agclose(graph) }
            print("GRAPH is \(graph)")

            for kind in [AGRAPH, AGNODE, AGEDGE] {
                var nextSymbol: UnsafeMutablePointer<Agsym_t>? = nil
                while let symbol = agnxtattr(graph, Int32(kind), nextSymbol) {
                    let name = String(cString: symbol.pointee.name)
                    let value = String(cString: symbol.pointee.defval)
                    settings[kind][name] = value
                    nextSymbol = symbol
                }
            }
            var engine = overrides[AGRAPH]["layout"]
            if engine == nil {
                engine = settings[AGRAPH]["layout"]
            }
            if engine == nil {
                engine = UserDefaults.standard.string(forKey: "layoutEngine") ?? defaultLayoutEngine
                overrides[AGRAPH]["layout"] = engine
            }

            for (kind, override) in overrides.enumerated() {
                for (name, value) in override {
                    _ = name.withCString { name in
                        value.withCString { value in
                            // withCString sends in an UnsafePointer. Because agattr does not declare its parameters as const, must recast argument to UnsafeMutablePointer.
                            return agattr_text(
                                graph,
                                Int32(kind),
                                UnsafeMutablePointer(mutating: name),
                                UnsafeMutablePointer(mutating: value)
                            )
                        }
                    }
                    settings[kind][name] = value
                }
            }

            var renderedData: UnsafeMutablePointer<CChar>?
            var renderedLength: size_t = 0
            let context = gvContext()
            defer { gvFreeContext(context) }
            gvLayout(context, graph, engine)
            defer { gvFreeLayout(context, graph) }
            if gvRenderData(
                context,
                graph,
                viewType,
                &renderedData,
                &renderedLength
            ) == 0 {
                return Data(
                    bytesNoCopy: renderedData!,
                    count: renderedLength,
                    deallocator: .custom { ptr, _ in
                        gvFreeRenderData(ptr)
                    }
                )
            }
            return Data()
        } as! Data

        self.text = text
        self.settings = settings
        self.attributes = Attributes(applying: settings)
        self.rendering = rendering
        self.logMessages = logMessages
    }
}
