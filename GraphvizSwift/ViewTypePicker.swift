//
//  ViewTypePicker.swift
//  GraphvizSwift
//
//  Created by Keefe Hayes on 8/21/25.
//

import SwiftUI
import UniformTypeIdentifiers

struct ViewTypePicker: View {
    @Environment(\.documentConfiguration) private var configuration:
    DocumentConfiguration?

    @Binding var viewType: String
    var excluding: [UTType] = []

    var body: some View {
        Picker(selection: $viewType) {
            ForEach(viewableContentTypes, id: \.self) {
                if $0 != configuration?.fileURL?.pathExtension,
                   !excluding.map({$0.preferredFilenameExtension}).contains($0) {
                    Text($0.uppercased()).tag($0)
                        .frame(width: 60, alignment: .leading)
                }
            }
        } label: {
            Text("View Type")
                .frame(width: 110, alignment: .leading)
        }
    }
}

let viewableContentTypes: [String] = {
    var count: Int32 = 0
    let context = gvContext()
    defer { gvFreeContext(context) }

    guard let list = gvPluginList(context, "device", &count) else { return [] }
    var set = Set<String>()
    for i in 0..<Int(count) {
        if let device = list[i] {
            if let utType = UTType(filenameExtension: String(cString: device)),
               let fileExtension = utType.preferredFilenameExtension,
               !utType.isDynamic
            {
                set.insert(fileExtension)
            }
            free(device)
        }
    }
    free(list)
    // Remove dot as it is problematic because it collides with a Microsoft reserved format. Also, image types from the plugin list device formats that quartz does not support.
    set = set.subtracting(["dot", "eps", "icns", "ico", "pict", "ps", "sgi"])
    // If the Dynamic UTTypes filtering removed, then several types work with text rendering. Add them to the UTType extension in GraphvizDocument and the switch case for text view types in ViewByType: .json0, .plain, .plain-ext, .svg_inline, .xdot
    //    set = set.subtracting(["cgimage", "cmap", "cmapx", "cmapx_np", "dot_json", "fig", "imap", "ismap", "pov", "ps2", "tk", "xdot_json"])
    return Array(set).sorted()
}()
