//
//  AttributesDocPage.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 11/14/25.
//

import SwiftUI
import WebKit

class Decider: WebPage.NavigationDeciding {
    func decidePolicy(for action: WebPage.NavigationAction, preferences: inout WebPage.NavigationPreferences) async -> WKNavigationActionPolicy {
        if let url = action.request.url {
            if url.absoluteString.hasPrefix("about:blank") {
                return .allow  // allow local navigation
            } else {
                NSWorkspace.shared.open(url) // open link in browser
            }
        }
        return .cancel
    }
}

@Observable final class AttributesDocPage {
    let page = WebPage(navigationDecider: Decider())

    init() {
        page.load(html: parsedAttributes.documentation) // baseURL default is "about:blank"
    }

    func overview() {
        Task { @MainActor in
            do {
                try await page.callJavaScript(
                    "window.location.hash='#overview'"
                )
            } catch { print(error) }
        }
    }
    
    func types() {
        Task { @MainActor in
            do {
                try await page.callJavaScript(
                    "window.location.hash='#attributetypes'"
                )
            } catch { print(error) }
        }
    }
    
    func attributes() {
        Task { @MainActor in
            do {
                try await page.callJavaScript(
                    "window.location.hash='#attributes'"
                )
            } catch { print(error) }
        }
    }
}
