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
//@Observable @MainActor
//final class GraphvizDocument: @MainActor Document {
@Observable
final class GraphvizDocument: Document {
    static let readableContentTypes: [UTType] = [.gv, .canon]
    static let writableContentTypes: [UTType] = [.gv, .canon]

    let configuration: URLDocumentConfiguration
    var text: String
    var viewType: String
    var settings: [[String: String]]
    var graph: Graph?

    @MainActor
    init(configuration: URLDocumentConfiguration) {
        self.configuration = configuration
        print("init document")
        var text = ""
        if let url = configuration.fileURL {
            do {
                print("get text from url")
                text = try String(contentsOf: url, encoding: .utf8)
            } catch { print(error) }
        }
        self.text = text
        self.viewType = UserDefaults.standard.string(
            forKey: "viewType"
        ) ?? defaultViewType
        self.settings = Array(
            repeating: [String: String](),
            count: kindMax
        )
    }

//    @MainActor
//    nonisolated
    func reader(configuration: sending ReadConfiguration) -> sending //GraphvizDocumentReader {
//        GraphvizDocumentReader()
        FileWrapperDocumentReader<String> {
            FileWrapperDocumentReader(configuration) { fileWrapper in
            guard let data = fileWrapper.regularFileContents
                    else {
                throw CocoaError(.fileReadCorruptFile)
            }
            print("read document")
            let text = String(decoding: data, as: UTF8.self)
            return text
        }
    }

    @MainActor
    func apply(snapshot: sending String, previous: sending String?) async throws {
        print("snapshot applied")
        text = snapshot
    }

//    nonisolated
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

//struct GraphvizDocumentReader: DocumentReader {
//    init() {}
//    func read(from source: sending URL, progress: consuming Subprogress) async throws -> sending String {
//        let progressManager = progress.start(totalCount: 1)
//        let text = try String(contentsOf: source, encoding: .utf8)
//        if text == "" {
//            print("NO TEXT!!!")
//        }
//        if text != "" {
//            progressManager.complete(count: 1)
//        }
////        self.graph = await Graph(text: text)
//        print("finished? \(progressManager.isFinished)")
//        return text
//    }
//
//    typealias Snapshot = String
//}
