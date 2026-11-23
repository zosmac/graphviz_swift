//
//  AttributesDocPage.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 11/14/25.
//

import SwiftUI
import WebKit

@Observable final class AttributesDocPage {
    let page = WebPage()

    init() {
        page.load(html: parsedAttributes.documentation)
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
