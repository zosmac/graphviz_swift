//
//  ViewByType.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 8/23/25.
//

import SwiftUI
import UniformTypeIdentifiers
import WebKit

struct ViewByType: View {
    @AppStorage("textSize") private var textSize = defaultTextSize

    @Bindable var graph: Graph
    var viewType: String
    @Binding var zoomScale: CGFloat
    @Binding var viewScale: CGFloat
    @Binding var viewSize: CGFloat

    @State private var page = WebPage()

    var body: some View {
        // wrap in seemingly superfluous GeometryReader to maintain view size in HSplitView?!
        GeometryReader { _ in
            Group {
                switch UTType(filenameExtension: viewType)! {
                    case .canon, .gv, .json:
                        ScrollView {
                            Text(String(decoding: graph.rendering, as: UTF8.self))
                                .multilineTextAlignment(.leading)
                                .font(.system(size: textSize * (zoomScale + viewScale)))
                        }
                    case .svg:  // large SVG files do not display successfully with NSImage
                        if let mimeType = UTType(filenameExtension: viewType)?
                            .preferredMIMEType
                        {
                            WebView(page)
                                .onChange(of: graph.rendering, initial: true) {
                                    page.load(
                                        graph.rendering,
                                        mimeType: mimeType,
                                        characterEncoding: .utf8,
                                        baseURL: URL(string: "about:blank")!
                                    )
                                }
                        }
                    default:
                        if let image = NSImage(data: graph.rendering) {
                            GeometryReader { _ in
                                ScrollView([.vertical, .horizontal]) {
                                    Image(nsImage: image)
                                        .resizable()
                                        .frame(
                                            width: image.size.width
                                            * (zoomScale + viewScale),
                                            height: image.size.height
                                            * (zoomScale + viewScale)
                                        )
                                }
                            }
                            .background(.gray.opacity(0.1))
                            .onGeometryChange(for: CGSize.self) {
                                $0.size
                            } action: {
                                viewSize = min(
                                    $0.width / image.size.width,
                                    $0.height / image.size.height
                                )
                            }
                        } else {
                            ErrorMessageView(
                                message: graph.logMessages.block
                                //                                "Render failed: select Messages Button to view error."
                            )
                        }
                }
            }
        }
        .background(.gray.opacity(0.1))
        .onGeometryChange(for: CGSize.self) {
            $0.size
        } action: {
            print($0.width, $0.height)
        }
    }
}

struct ErrorMessageView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(
                .system(
                    size: 18,
                    weight: .semibold
                )
            )
            .foregroundStyle(.red)
            .padding(10)
    }
}
