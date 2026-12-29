import SwiftUI
import UIKit

struct ImagePicker: UIViewControllerRepresentable {
    let sourceType: UIImagePickerController.SourceType
    var ghostImage: UIImage? = nil
    let onImage: (UIImage) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        picker.allowsEditing = false

        if sourceType == .camera, let ghostImage {
            let host = UIHostingController(rootView: GhostCameraOverlay(image: ghostImage))
            host.view.backgroundColor = .clear
            host.view.frame = UIScreen.main.bounds
            host.view.isUserInteractionEnabled = false
            picker.cameraOverlayView = host.view
            context.coordinator.overlayHost = host
        }

        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker
        var overlayHost: UIHostingController<GhostCameraOverlay>?

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImage(image)
            } else {
                parent.onCancel()
            }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.onCancel()
        }
    }
}

/// A translucent reference frame over the live camera view.
struct GhostCameraOverlay: View {
    let image: UIImage

    var body: some View {
        ZStack {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .opacity(0.34)
                .clipped()

            LinearGradient(
                colors: [.black.opacity(0.34), .clear, .black.opacity(0.5)],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack {
                HStack(spacing: 6) {
                    Image(systemName: "viewfinder")
                    Text("LINE UP THE POSTCARD")
                }
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(1.4)
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(.black.opacity(0.44)))
                .padding(.top, 26)

                Spacer()

                Text("Match the view, then take your shot.")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(.black.opacity(0.44)))
                    .padding(.bottom, 132)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
