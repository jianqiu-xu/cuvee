import SwiftUI

struct ChoiceChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Group {
            if #available(iOS 26, *) {
                if isSelected {
                    Button(action: action) {
                        Text(title)
                            .font(.subheadline)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Color.cuveeWine)
                } else {
                    Button(action: action) {
                        Text(title)
                            .font(.subheadline)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.glass)
                }
            } else {
                Button(action: action) {
                    Text(title)
                        .font(.subheadline)
                        .foregroundStyle(isSelected ? Color.cuveePaper : Color.cuveeInk)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background {
                            Capsule().fill(.ultraThinMaterial)
                                .overlay {
                                    if isSelected {
                                        Capsule().fill(Color.cuveeWine.opacity(0.88))
                                    }
                                }
                        }
                }
                .buttonStyle(.plain)
            }
        }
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
                Group {
                    if #available(iOS 26, *) {
                        if selected {
                            Button {
                                score = selected ? nil : number
                            } label: {
                                Text("\(number)")
                                    .font(.cuveeSerif(.body))
                                    .frame(minWidth: 44, minHeight: 44)
                            }
                            .buttonStyle(.glassProminent)
                            .tint(Color.cuveeWine)
                        } else {
                            Button {
                                score = selected ? nil : number
                            } label: {
                                Text("\(number)")
                                    .font(.cuveeSerif(.body))
                                    .frame(minWidth: 44, minHeight: 44)
                            }
                            .buttonStyle(.glass)
                        }
                    } else {
                        Button {
                            score = selected ? nil : number
                        } label: {
                            Text("\(number)")
                                .font(.cuveeSerif(.body))
                                .foregroundStyle(selected ? Color.cuveePaper : Color.cuveeInk)
                                .frame(minWidth: 44, minHeight: 44)
                                .background {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(.ultraThinMaterial)
                                        .overlay {
                                            if selected {
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .fill(Color.cuveeWine.opacity(0.88))
                                            }
                                        }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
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
        finiteSize(arrange(maxWidth: containerWidth(proposal.width), subviews: subviews).size)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxWidth = containerWidth(bounds.width) ?? containerWidth(proposal.width)
        let frames = arrange(maxWidth: maxWidth, subviews: subviews).frames
        let originX = finite(bounds.minX, fallback: 0)
        let originY = finite(bounds.minY, fallback: 0)
        for (subview, frame) in zip(subviews, frames) {
            let width = finite(frame.width, fallback: 44)
            let height = finite(frame.height, fallback: 44)
            subview.place(
                at: CGPoint(
                    x: finite(originX + frame.minX, fallback: originX),
                    y: finite(originY + frame.minY, fallback: originY)
                ),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: max(width, 0), height: max(height, 0))
            )
        }
    }

    /// The width the row can wrap against. Zero, nil, and non-finite proposals are not a measured width.
    private func containerWidth(_ proposed: CGFloat?) -> CGFloat? {
        guard let proposed, proposed.isFinite, proposed > 1 else { return nil }
        return proposed
    }

    private func measuredSize(of subview: LayoutSubview) -> CGSize {
        let size = subview.sizeThatFits(.unspecified)
        return CGSize(
            width: size.width.isFinite ? max(size.width, 0) : 44,
            height: size.height.isFinite ? max(size.height, 0) : 44
        )
    }

    private func arrange(maxWidth: CGFloat?, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var usedWidth: CGFloat = 0

        for subview in subviews {
            let size = measuredSize(of: subview)
            if let maxWidth, x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + lineSpacing
                rowHeight = 0
            }
            frames.append(CGRect(x: x, y: y, width: size.width, height: size.height))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            usedWidth = max(usedWidth, x - spacing)
        }

        let contentWidth = frames.isEmpty ? 0 : usedWidth
        let contentHeight = frames.isEmpty ? 0 : y + rowHeight
        let width = maxWidth ?? contentWidth
        return (
            CGSize(
                width: finite(width, fallback: contentWidth),
                height: finite(contentHeight, fallback: 0)
            ),
            frames
        )
    }

    private func finite(_ value: CGFloat, fallback: CGFloat) -> CGFloat {
        value.isFinite ? value : fallback
    }

    private func finiteSize(_ size: CGSize) -> CGSize {
        CGSize(
            width: max(0, finite(size.width, fallback: 0)),
            height: max(0, finite(size.height, fallback: 0))
        )
    }
}
