#if canImport(UIKit)
import PhotosUI
import SwiftUI
import SeamCore
import UniformTypeIdentifiers

private struct PhotoTransfer: Transferable {
    let photo: ImportedPhoto

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .image) { received in
            PhotoTransfer(photo: try await ImportedPhoto.load(copying: received.file))
        }
    }
}

struct PhotoPickerButton: View {
    @State private var selection: PhotosPickerItem?
    let onPick: (PhotosPickerItem) -> Void

    var body: some View {
        PhotosPicker(selection: $selection, matching: .images, preferredItemEncoding: .current) {
            Label("Choose photo", systemImage: "photo.on.rectangle")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(minHeight: 44)
        }
        .accessibilityIdentifier("photo.choose")
        .onChange(of: selection) { item in
            guard let item else { return }
            selection = nil
            onPick(item)
        }
    }

    static func load(_ item: PhotosPickerItem) async throws -> ImportedPhoto {
        guard let transfer = try await item.loadTransferable(type: PhotoTransfer.self)
        else { throw ImportedPhoto.Failure.unreadableImage }
        return transfer.photo
    }
}
#endif
