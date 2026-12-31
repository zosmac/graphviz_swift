//
//  AttributesDocPage.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 12/31/26.
//

import Foundation
import WebKit

/// AttributesDocPage loads the Attributes Documentation parsed from attributes.xml.
@Observable @MainActor
final class AttributesDocPage {
    let page = WebPage(navigationDecider: Decider())
    
    init() {
        page.load(html: parsedAttributes.documentation) // default baseURL is "about:blank"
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
