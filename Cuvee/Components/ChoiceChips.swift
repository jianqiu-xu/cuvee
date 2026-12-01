import SwiftUI

struct ChoiceChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(isSelected ? Color.cuveePaper : Color.cuveeInk)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Color.cuveeWine : Color.cuveeChip)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityAddTraits(isSelected ? .isSelected : AccessibilityTraits())
    }
}

struct ChipRow: View {
    let choices: [String]
    let selection: Set<String>
    let onToggle: (String) -> Void

    var body: some View {
        WrappingHStack(spacing: 8, lineSpacing: 8) {
            ForEach(choices, id: \.self) { choice in
                ChoiceChip(title: choice, isSelected: selection.contains(choice)) {
                    onToggle(choice)
                }
            }
        }
    }
}

struct ScorePicker: View {
    @Binding var score: Int?

    var body: some View {
        WrappingHStack(spacing: 8, lineSpacing: 8) {
            ForEach(1...10, id: \.self) { number in
                let selected = score == number
                Button {
                    score = selected ? nil : number
                } label: {
                    Text("\(number)")
                        .font(.cuveeSerif(.body))
                        .foregroundStyle(selected ? Color.cuveePaper : Color.cuveeInk)
                        .frame(minWidth: 36, minHeight: 36)
                        .background(selected ? Color.cuveeWine : Color.cuveeChip)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Score \(number)")
                .accessibilityAddTraits(selected ? .isSelected : AccessibilityTraits())
            }
        }
    }
}

struct WrappingHStack: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(maxWidth: usableWidth(proposal.width), subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let frames = arrange(maxWidth: bounds.width, subviews: subviews).frames
        for (subview, frame) in zip(subviews, frames) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(width: frame.width, height: frame.height)
            )
        }
    }

    private func usableWidth(_ proposed: CGFloat?) -> CGFloat {
        guard let proposed, proposed > 1 else { return .greatestFiniteMagnitude }
        return proposed
    }

    private func arrange(maxWidth: CGFloat, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var usedWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + lineSpacing
                rowHeight = 0
            }
            frames.append(CGRect(x: x, y: y, width: size.width, height: size.height))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            usedWidth = max(usedWidth, x - spacing)
        }

        let height = frames.isEmpty ? 0 : y + rowHeight
        let width = maxWidth.isFinite ? maxWidth : usedWidth
        return (CGSize(width: width, height: height), frames)
    }
}
