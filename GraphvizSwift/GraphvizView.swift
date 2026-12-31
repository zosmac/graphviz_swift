//
//  GraphvizView.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 5/10/25.
//

import SwiftUI
import UniformTypeIdentifiers

/// GraphvizView displays the rendered graph and the attributes and file contents inspectors.
struct GraphvizView: View {
    @AppStorage("textSize") private var textSize = defaultTextSize

    @Binding var text: String
    @State var viewType: String
    @State var settings: [[String: String]]
    @Binding var graph: Graph

    @State private var zoomText: CGFloat = 1.0
    @State private var viewText: CGFloat = 0.0
    @State private var zoomScale: CGFloat = 1.0
    @State private var viewScale: CGFloat = 0.0
    @State private var viewSize: CGFloat = 0.0

    @State private var sizeToFit = true
    @State private var saveViewPresented = false
    @State private var inspectorPresented = false
    @State private var messagePresented = false
    @State private var isEditing = true

    @State private var kind = AGRAPH
    @State private var row: Attribute.ID?

    var body: some View {
//        Self._printChanges()
//        return HSplitView {
        HSplitView {
            if isEditing {
                TextEditor(text: $text)
                    .autocorrectionDisabled()
                    .font(
                        .system(
                            size: textSize * (zoomText + viewText),
                            design: .monospaced
                        )
                    )
                    .padding(10)
                    .frame(minWidth: 200)
                    .gesture(
                        MagnifyGesture()
                            .onChanged {
                                if zoomText + $0.magnification - 1.0 > 0 {
                                    viewText = $0.magnification - 1.0
                                }
                            }
                            .onEnded { _ in
                                zoomText += viewText
                                viewText = 0.0
                            }
                    )
            }

            ViewByType(
                graph: graph,
                viewType: viewType,
                zoomScale: $zoomScale,
                viewScale: $viewScale,
                viewSize: $viewSize
            )
            .frame(
                idealWidth: 400,
                maxWidth: .infinity,
                maxHeight: .infinity,
                alignment: .topLeading
            )
            .gesture(
                MagnifyGesture()
                    .onChanged {
                        if zoomScale + $0.magnification - 1.0 > 0 {
                            viewScale = $0.magnification - 1.0
                        }
                    }
                    .onEnded { _ in
                        zoomScale += viewScale
                        viewScale = 0.0
                    }
            )
        }
        .inspector(isPresented: $inspectorPresented) {
            AttributesView(
                attributes: graph.attributes.kinds[kind], //Binding(
//                    get: {
//                        graph.attributes.kinds[kind] // ?? [Attribute]()
//                    },
//                    set: {
//                        graph.attributes.kinds[kind] = $0
//                    }
//                ),
                settings: $settings,
                kind: $kind,
                row: $row
            )
            .inspectorColumnWidth(min: 200, ideal: 300, max: 400)
        }
        .onChange(of: text) {
            print("text changed")
            let g = Graph(text: $1, viewType: viewType, settings: settings)
            for (kind, settings) in graph.settings.enumerated() {
                for (key, value) in g.settings[kind] {
                    if settings[key] != value {
                        print("update: \(key): \(String(describing: settings[key])) -> \(value)")
                    }
                }
            }
            graph.text = g.text
            graph.settings = g.settings
            graph.attributes = g.attributes
            graph.rendering = g.rendering
            graph.logMessages = g.logMessages
        }
        .onChange(of: viewType) {
            print("view type changed")
            let g = Graph(text: graph.text, viewType: $1, settings: settings)
            graph.text = g.text
            graph.settings = g.settings
            graph.attributes = g.attributes
            graph.rendering = g.rendering
            graph.logMessages = g.logMessages
        }
        .onChange(of: settings) {
            print("settings changed")
            let g = Graph(text: graph.text, viewType: viewType, settings: $1)
            graph.text = g.text
            graph.settings = g.settings
            graph.attributes = g.attributes
            graph.rendering = g.rendering
            graph.logMessages = g.logMessages
        }
        .focusedSceneValue(\.saveViewPresented, $saveViewPresented)
        .focusedSceneValue(\.saveViewType, $viewType)
        .sheet(isPresented: $saveViewPresented) {
            SaveViewSheet(viewType: viewType, rendering: graph.rendering)
        }
        .toolbarBackground(Color.accentColor.opacity(0.3))
        .toolbar(id: "GraphvizViewToolbar") {
            ToolbarItem(id: "Edit", placement: .navigation) {
                Button(
                    "Edit",
                    systemImage: "sidebar.leading"
                ) {
                    isEditing.toggle()
                }
            }
            ToolbarItem(id: "View Type") {
                ControlGroup("View Type") {
                    ViewTypePicker(
                        viewType: $viewType
                    )
                    SaveViewButton(viewType: viewType)
                }
            }
            ToolbarItem(id: "Size To Fit") {
                Button(
                    "Size To Fit",
                    systemImage: sizeToFit
                    ? "arrow.down.backward.and.arrow.up.forward.rectangle"
                    : "1.magnifyingglass"
                ) {
                    zoomScale = sizeToFit ? viewSize : 1.0
                    sizeToFit.toggle()
                }
                // "arrow.uturn.left"
                // "arrow.up.left.and.down.right.magnifyingglass"
                // "square.arrowtriangle.4.outward"
            }
            ToolbarItem(id: "Messages") {
                ControlGroup("Messages") {
                    Button(
                        "Messages",
                        systemImage: "exclamationmark.message"
                    ) {
                        messagePresented =
                        graph.logMessages.block.isEmpty
                        ? false : !messagePresented
                    }
                    .foregroundStyle(
                        graph.logMessages.block.isEmpty ? .secondary : Color.red
                    )
                    .popover(
                        isPresented: $messagePresented,
                        arrowEdge: .leading
                    ) {
                        ScrollView {
                            Text(graph.logMessages.block)
                                .foregroundStyle(Color.accentColor)
                        }
                        .frame(minWidth: 200)
                        .defaultScrollAnchor(.topLeading)
                    }
                }
            }
            ToolbarItem(id: "Attributes") {
                ControlGroup("Attributes") {
                    Button(
                        "Attributes",
                        systemImage: "sidebar.trailing"
                    ) {
                        inspectorPresented.toggle()
                    }
                }
            }
        }
    }
}
