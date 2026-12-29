import SwiftUI
import UIKit

/// A photo that fills its proposed frame without widening the parent layout.
/// `Color.clear` takes the parent's width; the image is only an overlay.
///
/// A named photo is resolved through `ContentStore`: the cached/bundled image
/// shows immediately, then the current remote version replaces it when it
/// arrives. User photos (`uiImage:`) are shown directly.
struct FillPhoto: View {
    private enum Source {
        case name(String)
        case uiImage(UIImage)
    }

    private let source: Source
    @EnvironmentObject private var content: ContentStore
    @State private var loaded: UIImage?

    init(_ name: String) {
        self.source = .name(name)
    }

    init(uiImage: UIImage) {
        self.source = .uiImage(uiImage)
    }

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Palette.paperDeep.opacity(0.35)
                }
            }
            .clipped()
            .task(id: taskID) {
                guard case .name(let name) = source else { return }
                loaded = nil
                let image = await content.loadImage(named: name)
                guard !Task.isCancelled else { return }
                loaded = image
            }
    }

    private var image: UIImage? {
        switch source {
        case .uiImage(let image):
            return image
        case .name(let name):
            return loaded ?? content.cachedImage(named: name)
        }
    }

    private var taskID: String {
        switch source {
        case .uiImage:
            return "uiImage"
        case .name(let name):
            return "\(name)|\(content.imageVersion)"
        }
    }
}
