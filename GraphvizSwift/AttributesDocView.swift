//
//  AttributesDocView.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 11/14/25.
//

import SwiftUI
import WebKit

/// AttributesDocView displays documentation of DOT language attributes and types.
struct AttributesDocView: View {
    @Environment(AttributesDocPage.self) private var attributesDocPage

    var body: some View {
        VStack(spacing: 0.0) {
            HStack {
                Group {
                    Button("Overview", systemImage: "house") {
                        attributesDocPage.overview()
                    }
                    Button("Attributes") {
                        attributesDocPage.attributes()
                    }
                    Button("Attribute Types") {
                        attributesDocPage.types()
                    }
                }
                .glassEffect(.regular.tint(Color.accentColor.opacity(0.3)))
            }
            .padding(
                EdgeInsets(top: 5, leading: 10, bottom: 5, trailing: 0)
            )
            WebView(attributesDocPage.page)
                .padding(
                    EdgeInsets(top: 5, leading: 0, bottom: 0, trailing: 0)
                )
        }
        .toolbarBackground(Color.accentColor.opacity(0.3))
    }
}

/// Decider directs navigation to open Graphviz web page links in the browser.
class Decider: WebPage.NavigationDeciding {
    func decidePolicy(for action: WebPage.NavigationAction, preferences: inout WebPage.NavigationPreferences) async -> WKNavigationActionPolicy {
        if let url = action.request.url {
            if url.absoluteString.hasPrefix("about:blank") {
                return .allow  // allow local navigation
            } else {
                Task {
                    let configuration = NSWorkspace.OpenConfiguration()
                    configuration.activates = false
                    NSWorkspace.shared
                        .open(
                            url,
                            configuration: configuration
                        )
                }
            }
        }
        return .cancel
    }
}

/// AttributesDocPage loads the Attributes Documentation parsed from attributes.xml.
@Observable @MainActor
final class AttributesDocPage {
    let page = WebPage(navigationDecider: Decider())

    init() {
        page.load(html: parsedAttributes.documentation) // default baseURL is "about:blank"
    }

    func overview() {
        Task {
            do {
                try await page.callJavaScript(
                    "window.location.hash='#overview'"
                )
            } catch { print(error) }
        }
    }
    
    func attributes() {
        Task {
            do {
                try await page.callJavaScript(
                    "window.location.hash='#attributes'"
                )
            } catch { print(error) }
        }
    }
    
    func types() {
        Task {
            do {
                try await page.callJavaScript(
                    "window.location.hash='#attributetypes'"
                )
            } catch { print(error) }
        }
    }
}
