import SwiftUI
import AppKit

// Bring your own art. Block Planner ships with original drawn art and
// bundles no game assets. If Scott drops his own image files into
// Pictures/BlockPlanner, the app picks them up at launch and on Reload:
//   header.png or header.jpg   scene header background
//   logo.png                   sidebar logo
//   grass.png dirt.png stone.png wood.png cherry.png
//                              subtle texture accents on panels
// Missing files simply keep the built in stylized look.

struct AssetSlot: Identifiable {
    var id: String { name }
    var name: String          // slot key, for example "header"
    var label: String         // friendly name for Settings
    var fileNames: [String]   // accepted file names, first match wins
    var purpose: String
}

final class UserAssetStore: ObservableObject {
    static let slots: [AssetSlot] = [
        AssetSlot(name: "header", label: "Scene header",
                  fileNames: ["header.png", "header.jpg", "header.jpeg"],
                  purpose: "Background art for the dashboard scene"),
        AssetSlot(name: "logo", label: "Sidebar logo",
                  fileNames: ["logo.png", "logo.jpg", "logo.jpeg"],
                  purpose: "Logo shown at the top of the sidebar"),
        AssetSlot(name: "grass", label: "Grass texture",
                  fileNames: ["grass.png", "grass.jpg"],
                  purpose: "Accent strip on grass and leaves panels"),
        AssetSlot(name: "dirt", label: "Dirt texture",
                  fileNames: ["dirt.png", "dirt.jpg"],
                  purpose: "Accent strip on dirt panels"),
        AssetSlot(name: "stone", label: "Stone texture",
                  fileNames: ["stone.png", "stone.jpg"],
                  purpose: "Accent strip on stone panels"),
        AssetSlot(name: "wood", label: "Wood texture",
                  fileNames: ["wood.png", "wood.jpg"],
                  purpose: "Accent strip on wood and planks panels"),
        AssetSlot(name: "cherry", label: "Cherry texture",
                  fileNames: ["cherry.png", "cherry.jpg"],
                  purpose: "Accent strip on cherry panels")
    ]

    @Published private(set) var images: [String: NSImage] = [:]
    @Published private(set) var foundFiles: [String: String] = [:]

    var folderURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Pictures", isDirectory: true)
            .appendingPathComponent("BlockPlanner", isDirectory: true)
    }

    var folderPathDisplay: String {
        "~/Pictures/BlockPlanner"
    }

    init() {
        reload()
    }

    func image(named name: String) -> NSImage? {
        images[name]
    }

    func reload() {
        var loadedImages: [String: NSImage] = [:]
        var loadedFiles: [String: String] = [:]
        for slot in Self.slots {
            for fileName in slot.fileNames {
                let url = folderURL.appendingPathComponent(fileName)
                if FileManager.default.fileExists(atPath: url.path),
                   let image = NSImage(contentsOf: url) {
                    loadedImages[slot.name] = image
                    loadedFiles[slot.name] = fileName
                    break
                }
            }
        }
        images = loadedImages
        foundFiles = loadedFiles
    }

    func openFolderInFinder() {
        try? FileManager.default.createDirectory(at: folderURL,
                                                 withIntermediateDirectories: true)
        NSWorkspace.shared.open(folderURL)
        reload()
    }
}

// Bundled header scenes shipped with the app. The build script copies
// Resources into the app bundle, so the files land in
// Contents/Resources/Headers and Bundle.main finds them. Bundle.module
// covers running through Swift Package Manager during development.
enum BundledHeaderArt {
    private static var cache: [String: NSImage] = [:]

    static func image(named name: String) -> NSImage? {
        if let cached = cache[name] { return cached }
        var url = Bundle.main.url(forResource: name, withExtension: "jpg",
                                  subdirectory: "Headers")
        if url == nil {
            url = Bundle.main.url(forResource: name, withExtension: "jpg")
        }
        #if SWIFT_PACKAGE
        if url == nil {
            url = Bundle.module.url(forResource: name, withExtension: "jpg",
                                    subdirectory: "Headers")
        }
        if url == nil {
            url = Bundle.module.url(forResource: name, withExtension: "jpg")
        }
        #endif
        guard let found = url, let image = NSImage(contentsOf: found) else {
            return nil
        }
        cache[name] = image
        return image
    }
}
