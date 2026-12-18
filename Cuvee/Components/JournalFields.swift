import SwiftUI
import UIKit

struct JournalSection<Content: View>: View {
    let title: String
    var caption: String?
    private let content: Content

    init(title: String, caption: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.caption = caption
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(LocalizedStringKey(title))
                .font(.fieldLabel)
                .foregroundStyle(Color.cuveeMuted)
            if let caption {
                Text(caption)
                    .font(.supportingText)
                    .foregroundStyle(Color.cuveeMuted)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct JournalField: View {
    let title: String
    @Binding var text: String
    var capitalization: TextInputAutocapitalization = .words
    var keyboard: UIKeyboardType = .default
    var valueFont: Font = .wineInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(LocalizedStringKey(title))
                .font(.fieldLabel)
                .foregroundStyle(Color.cuveeMuted)
            TextField("", text: $text)
                .accessibilityLabel(Text(LocalizedStringKey(title)))
                .font(valueFont)
                .textInputAutocapitalization(capitalization)
                .autocorrectionDisabled()
                .keyboardType(keyboard)
                .padding(12)
                .background(Color.cuveeCard)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.cuveeInk.opacity(0.08), lineWidth: 1)
                )
        }
    }
}
