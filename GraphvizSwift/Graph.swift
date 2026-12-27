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
    var attributes: Attributes
    var settings: [[String: String]]
    
    init(text: Binding<String>) {
        print("6")
        var settings = Array(repeating: [String: String](), count: kindMax)
        if let graph = agmemread(text.wrappedValue + "\n") {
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
            var engine = settings[AGRAPH]["layout"]
            if engine == nil {
                engine = UserDefaults.standard.string(forKey: "layoutEngine")
                settings[AGRAPH]["layout"] = engine
            }
        }

        self.text = text.wrappedValue
        self.settings = settings
        self.attributes = Attributes(applying: settings)
    }

    func render(viewType: String, settings: [[String: String]]) -> (Data, LogMessages) {
        let logMessages = LogMessages()
        let logHandler = LogHandler(logMessages: logMessages)
        let data = logHandler.capture {
            print(
                "RENDER for \(viewType) \(UTType(filenameExtension: viewType)!)"
            )
            guard let graph = agmemread(self.text + "\n") else { return Data() }
            defer { agclose(graph) }
            print("GRAPH is \(graph)")

            for (kind, settings) in settings.enumerated() {
                for (name, value) in settings {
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
                }
            }

            var engine = settings[AGRAPH]["layout"]
            if engine == nil {
                engine = self.settings[AGRAPH]["layout"]
            }
            attributes = Attributes(applying: settings)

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
        return (data, logMessages)
    }
}
