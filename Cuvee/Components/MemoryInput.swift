import SwiftUI
import UIKit

/// UIKit exposes the marked range while a Chinese/Japanese IME is composing.
/// Limit committed text by extended grapheme clusters, never by UTF-16 offsets.
struct MemoryInput: UIViewRepresentable {
    @Binding var text: String
    let original: String

    func makeCoordinator() -> Coordinator { Coordinator(text: $text, original: original) }

    func makeUIView(context: Context) -> UITextView {
        let field = UITextView()
        field.delegate = context.coordinator
        field.backgroundColor = .clear
        field.adjustsFontForContentSizeCategory = true
        field.font = Font.memoryInputFont
        field.textColor = UIColor(Color.cuveeInk)
        field.tintColor = UIColor(Color.cuveeWine)
        field.textContainerInset = .zero
        field.textContainer.lineFragmentPadding = 0
        field.accessibilityIdentifier = "noteInput"
        field.accessibilityLabel = String(localized: "Memory")
        field.keyboardDismissMode = .interactive
        return field
    }

    func updateUIView(_ view: UITextView, context: Context) {
        if view.markedTextRange == nil && view.text != text { view.text = text }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var text: Binding<String>
        let original: String
        init(text: Binding<String>, original: String) {
            self.text = text
            self.original = original
        }

        func textViewDidChange(_ view: UITextView) {
            guard view.markedTextRange == nil else { return }
            let input = view.text ?? ""
            let limited = MemoryDraft.limitInput(input, original: original)
            if limited != input {
                let caret = view.selectedRange.location
                view.text = limited
                view.selectedRange = NSRange(location: min(caret, limited.utf16.count), length: 0)
            }
            text.wrappedValue = limited
        }
    }
}

/// A swipe has the same semantics as Cancel. Reattach when a presented picker closes.
struct DismissGuard: UIViewControllerRepresentable {
    var needsConfirmation: Bool
    var requestDiscard: () -> Void

    func makeUIViewController(context: Context) -> Observer { Observer() }
    func updateUIViewController(_ observer: Observer, context: Context) {
        observer.dirty = needsConfirmation
        observer.request = requestDiscard
        observer.install()
    }

    static func dismantleUIViewController(_ observer: Observer, coordinator: ()) {
        observer.uninstall()
    }

    final class Observer: UIViewController, UIAdaptivePresentationControllerDelegate {
        private weak var installedOn: UIPresentationController?
        func uninstall() {
            if installedOn?.delegate === self { installedOn?.delegate = previous }
            installedOn = nil
            previous = nil
        }
        var dirty = false
        var request: (() -> Void)?
        private weak var previous: UIAdaptivePresentationControllerDelegate?
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            install()
        }
        func install() {
            guard isViewLoaded, view.window != nil else { return }
            var owner: UIViewController = self
            while let parent = owner.parent { owner = parent }
            guard let presentation = owner.presentationController else { return }
            if dirty, presentation.delegate !== self {
                uninstall()
                installedOn = presentation
                previous = presentation.delegate
                presentation.delegate = self
            } else if !dirty {
                uninstall()
            }
        }
        func presentationControllerShouldDismiss(_ controller: UIPresentationController) -> Bool { !dirty }
        func presentationControllerDidAttemptToDismiss(_ controller: UIPresentationController) { request?() }
    }
}
