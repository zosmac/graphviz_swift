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
