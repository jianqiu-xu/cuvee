import SwiftUI

struct LessonRow: View {
    let chips: [String]
    let sentence: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            if !chips.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(chips.enumerated()), id: \.offset) { _, chip in
                        Text(chip)
                            .font(.subheadline)
                            .foregroundStyle(Color.cuveeInk)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.cuveeChip)
                            .clipShape(Capsule())
                    }
                }
                .frame(maxWidth: 150, alignment: .leading)
            }
            Text(sentence)
                .font(.cuveeSerif(.body))
                .foregroundStyle(Color.cuveeInk)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
