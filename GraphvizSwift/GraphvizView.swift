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

    @Environment(
        \.documentConfiguration
    ) private var configuration: DocumentConfiguration?

    @Binding var document: GraphvizDocument

    @State private var layoutEngine = UserDefaults.standard.string(
        forKey: "layoutEngine"
    ) ?? defaultLayoutEngine
    @State private var viewType = UserDefaults.standard.string(
        forKey: "viewType"
    ) ?? defaultViewType
    @State private var settings = Array(
        repeating: [String: String](),
        count: kindMax
    )
    @State private var zoomScale: CGFloat = 1.0
    @State private var viewScale: CGFloat = 0.0
    @State private var zoomText: CGFloat = 1.0
    @State private var viewText: CGFloat = 0.0
    @State private var viewSize: CGFloat = 0.0

    @State private var sizeToFit = true
    @State private var saveViewPresented = false
    @State private var inspectorPresented = false
    @State private var messagePresented = false
    @State private var isEditing = true

    @State private var rendering = Data()
    @State private var attributes: Attributes?
    @State private var logMessages = LogMessages()

    var body: some View {
        @Bindable var graph = Graph(text: document.text)

        HSplitView {
            if isEditing {
                TextEditor(text: $document.text)
                    .autocorrectionDisabled()
                    .font(
                        .system(
                            size: textSize * (zoomText + viewText),
                            design: .monospaced
                        )
                    )
                    .padding(10)
                    .frame(minWidth: 200)
                    .onChange(of: document.text) {
                        graph = Graph(text: document.text)
                        (rendering, logMessages, attributes) = graph.render(
                            layoutEngine: layoutEngine,
                            viewType: viewType,
                            settings: settings
                        )
                    }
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
                document: $document,
                viewType: viewType,
                rendering: $rendering,
                zoomScale: $zoomScale,
                viewScale: $viewScale,
                viewSize: $viewSize
            )
            .frame(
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
            .inspector(isPresented: $inspectorPresented) {
                AttributesView(attributes: $attributes, settings: $settings)
                    .inspectorColumnWidth(min: 200, ideal: 300, max: 400)
                    .onChange(of: settings) {
                        (rendering, logMessages, attributes) = graph.render(
                            layoutEngine: layoutEngine,
                            viewType: viewType,
                            settings: settings
                        )
                    }
            }
            .onChange(of: viewType, initial: true) {
                (rendering, logMessages, attributes) = graph.render(
                    layoutEngine: layoutEngine,
                    viewType: viewType,
                    settings: settings
                )
            }
            .onChange(of: layoutEngine) {
                graph = Graph(text: document.text)
                (rendering, logMessages, attributes) = graph.render(
                    layoutEngine: layoutEngine,
                    viewType: viewType,
                    settings: settings
                )
            }
        }
        .focusedSceneValue(\.saveViewPresented, $saveViewPresented)
        .focusedSceneValue(\.saveViewType, $viewType)
        .sheet(isPresented: $saveViewPresented) {
            SaveViewSheet(viewType: viewType, rendering: rendering)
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
            ToolbarItem(id: "Layout Engine") {
                LayoutPicker(layoutEngine: $layoutEngine)
            }
            ToolbarItem(id: "View Type") {
                ControlGroup("View Type") {
                    ViewTypePicker(
                        viewType: $viewType,
                        docType: document.docType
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
                        logMessages.block.isEmpty
                        ? false : !messagePresented
                    }
                    .foregroundStyle(
                        logMessages.block.isEmpty ? .secondary : Color.red
                    )
                    .popover(
                        isPresented: $messagePresented,
                        arrowEdge: .leading
                    ) {
                        ScrollView {
                            Text(logMessages.block)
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
