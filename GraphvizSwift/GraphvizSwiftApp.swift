//
//  GraphvizSwiftApp.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 5/10/25.
//

import SwiftUI
import UniformTypeIdentifiers
import WebKit

let GraphvizErrorDomain = "GraphvizErrorDomain"
enum GraphvizError: Int {
    case OK
    case FileParse
}

extension FocusedValues {
    @Entry var attributesKind: Binding<Int>?  // by kind: AGRAPH, AGNODE, AGEDGE
    @Entry var saveViewPresented: Binding<Bool>?
    @Entry var saveViewType: Binding<String>?
}

/// GraphvizSwiftApp creates the graphviz document views and attributes documentation window.
@main struct GraphvizSwiftApp: App {
    @AppStorage("viewType") private var viewType = defaultViewType
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    @FocusedBinding(\.saveViewType) private var saveViewType

    private let attributesDocPage = AttributesDocPage()
    @State private var firstTime = true
    @State private var attributesDocLaunched = false

    var body: some Scene {
        DocumentGroup { document in
            //            GraphvizView(document: document)
            GraphvizView(text: Binding(
                get: { print("4"); return document.text },
                set: { print("5"); document.text = $0 }
            ))
            .environment(attributesDocPage)
            .onAppear {
                if firstTime && !attributesDocLaunched {
                    attributesDocLaunched = true
                    firstTime = false
                    openWindow(id: "AttributesDocView")
                }
            }
        } makeDocument: { configuration, _ in
            GraphvizDocument(configuration: configuration)
        }
        .commands {
            ToolbarCommands()
            CommandGroup(replacing: .newItem) {}
            CommandGroup(replacing: .importExport) {
                SaveViewButton(viewType: (saveViewType ?? viewType))
            }
            CommandGroup(replacing: .singleWindowList) {
                Button {
                    attributesDocLaunched.toggle()
                    if attributesDocLaunched {
                        openWindow(id: "AttributesDocView")
                    } else {
                        dismissWindow(id: "AttributesDocView")
                    }
                } label: {
                    Toggle(
                        "Attributes Documentation",
                        systemImage: "checkmark",
                        isOn: $attributesDocLaunched
                    )
                }
                .keyboardShortcut("A", modifiers: [.option, .command])
            }
            CommandGroup(replacing: .help) {
                Button("GraphvizSwift Help") {
                    if let url = Bundle.main.url(
                        forResource: "README",
                        withExtension: "html"
                    )
                        ?? URL(
                            string:
                                "https://github.com/zosmac/graphviz_swift/#welcome-to-graphvizswift"
                        )
                    {
                        NSWorkspace.shared.open(url)
                    }
                }
                Button("Graphviz Help") {
                    if let url = Bundle.main.url(
                        forResource: "Help",
                        withExtension: "html"
                    ) {
                        NSWorkspace.shared.open(url)
                    }
                }
            }
        }
        .defaultSize(width: 800, height: 600)
        .defaultPosition(UnitPoint(x: 0.4, y: 0.1))

        UtilityWindow("Attributes Documentation", id: "AttributesDocView") {
            AttributesDocView()
                .environment(attributesDocPage)
                .onDisappear {
                    attributesDocLaunched = false
                }
        }
        .defaultSize(width: 350, height: 500)
        .defaultPosition(.topTrailing)

        Settings {
            SettingsView()
        }
        .defaultSize(width: 300, height: 200)
        .defaultPosition(.topLeading)
    }
}
