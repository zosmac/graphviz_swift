//
//  LayoutPicker.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 12/12/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct LayoutPicker: View {
    @Binding var layoutEngine: String

    var body: some View {
        Picker(selection: $layoutEngine) {
            ForEach(layoutEngines, id: \.self) {
                Text($0)
                    .frame(width: 60, alignment: .leading)
            }
        } label: {
            Text("Layout Engine")
                .frame(width: 110, alignment: .leading)
        }
    }
}

let layoutEngines: [String] = {
    var count: Int32 = 0
    let context = gvContext()
    defer { gvFreeContext(context) }

    guard let list = gvPluginList(context, "layout", &count) else { return [] }
    var set = Set<String>()
    for i in 0..<Int(count) {
        if let layoutEngine = list[i] {
            set.insert(String(cString: layoutEngine))
            free(layoutEngine)
        }
    }
    free(list)
    print(set)
    return Array(set).sorted()
}()
