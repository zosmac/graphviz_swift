//
//  GraphvizDocument.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 5/10/25.
//

import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static var gv: UTType {
        UTType(exportedAs: "com.att.graphviz.graph")
    }
    static var canon: UTType {
        UTType(exportedAs: "com.att.graphviz.graph.canon")
    }
    static var tga: UTType {
        UTType(importedAs: "com.truevision.tga-image")
    }
}

/// GraphvizDocument contains the contents of the file.
@Observable
final class GraphvizDocument: Document {
    static let readableContentTypes: [UTType] = [.gv, .canon]
    static let writableContentTypes: [UTType] = [.gv, .canon]

    let configuration: URLDocumentConfiguration
    var text = ""
    
    @MainActor
    init(configuration: URLDocumentConfiguration) {
        self.configuration = configuration
        print("3")
    }

    func reader(configuration: sending ReadConfiguration) -> sending FileWrapperDocumentReader<String> {
        FileWrapperDocumentReader(configuration) { fileWrapper in
            guard let data = fileWrapper.regularFileContents
                    else {
                throw CocoaError(.fileReadCorruptFile)
            }
            print("1")
            return String(decoding: data, as: UTF8.self)
        }
    }

    @MainActor
    func apply(snapshot: sending String, previous: sending String?) async throws {
        print("2")
        text = snapshot
    }

    func writer(configuration: sending WriteConfiguration) -> sending FileWrapperDocumentWriter<String> {
        FileWrapperDocumentWriter(configuration) { snapshot, _ in
            FileWrapper(regularFileWithContents: Data(snapshot.utf8))
        }
    }

    @MainActor
    func snapshot(contentType: UTType) async throws -> sending String {
        print("snapshot is of content type \(contentType)")
        return text
    }
}
