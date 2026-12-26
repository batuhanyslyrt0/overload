import PhotosUI
import SwiftUI
import UIKit

/// Lets the user attach a photo (for example of the machine at their gym).
struct PhotoField: View {
    @Binding var data: Data?
    @State private var item: PhotosPickerItem?
    @State private var showCamera = false

    var body: some View {
        let pickLabel = data == nil ? "Galeriden seç" : "Değiştir"
        VStack(alignment: .leading, spacing: 10) {
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            HStack(spacing: 16) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("Fotoğraf çek", systemImage: "camera") { showCamera = true }
                }
                PhotosPicker(selection: $item, matching: .images) {
                    Label(pickLabel, systemImage: "photo")
                }
                if data != nil {
                    Spacer()
                    Button("Kaldır", role: .destructive) { data = nil }
                }
            }
            .buttonStyle(.borderless)
            .font(.subheadline)
            .foregroundStyle(Ink.action)
        }
        .onChange(of: item) { _, newItem in
            guard let newItem else { return }
            Task {
                if let raw = try? await newItem.loadTransferable(type: Data.self) {
                    data = Self.shrink(raw)
                }
                item = nil
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { raw in data = Self.shrink(raw) }
                .ignoresSafeArea()
        }
    }

    /// Keeps photos small: longest side 1200 px, JPEG.
    static func shrink(_ raw: Data) -> Data? {
        guard let image = UIImage(data: raw) else { return nil }
        let scale = min(1, 1200 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: 0.8)
    }
}

private struct CameraPicker: UIViewControllerRepresentable {
    let onCapture: (Data) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage, let data = image.jpegData(compressionQuality: 0.9) {
                parent.onCapture(data)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
