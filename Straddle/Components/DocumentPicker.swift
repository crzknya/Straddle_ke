import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Выбор и сохранение файлов через системный UIDocumentPickerViewController.
/// SwiftUI-шные .fileImporter / .fileExporter на некоторых версиях iOS молча
/// не срабатывают (нажатие на файл ничего не делает), поэтому используем UIKit напрямую.
@MainActor
enum DocumentPicker {
    private static var active: DocumentPickerCoordinator?

    /// Открыть «Файлы» и выбрать один файл. Файл копируется в песочницу приложения,
    /// так что его можно спокойно читать (в т.ч. из iCloud Drive и «Загрузок»).
    static func pickFile(types: [UTType], completion: @escaping (URL) -> Void) {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.allowsMultipleSelection = false
        present(picker) { urls in
            if let url = urls.first { completion(url) }
        }
    }

    /// Сохранить копию файла туда, куда укажет пользователь. completion — только если сохранил.
    static func export(_ url: URL, completion: @escaping () -> Void) {
        let picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
        present(picker) { urls in
            if !urls.isEmpty { completion() }
        }
    }

    private static func present(_ picker: UIDocumentPickerViewController, onFinish: @escaping ([URL]) -> Void) {
        guard let host = topViewController() else { return }
        let coordinator = DocumentPickerCoordinator { urls in
            active = nil
            // Даём пикеру закрыться, иначе следующее окно (алерт, превью) может не показаться.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { onFinish(urls) }
        }
        active = coordinator
        picker.delegate = coordinator
        host.present(picker, animated: true)
    }

    static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap { $0.windows }
        var top = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController
        while let next = top?.presentedViewController, !next.isBeingDismissed {
            top = next
        }
        return top
    }
}

@MainActor
final class DocumentPickerCoordinator: NSObject, UIDocumentPickerDelegate {
    private var finish: (([URL]) -> Void)?

    init(finish: @escaping ([URL]) -> Void) {
        self.finish = finish
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        complete(urls)
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        complete([])
    }

    private func complete(_ urls: [URL]) {
        let callback = finish
        finish = nil
        callback?(urls)
    }
}
