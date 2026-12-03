import SwiftUI
import UIKit

struct WineCabinetView: View {
    let bottles: [Bottle]
    var viewportHeight: CGFloat
    var onSelect: (UUID) -> Void = { _ in }

    /// A consistent cabinet rhythm; the viewport may cut through the last empty bay.
    static func rowHeight(for viewportHeight: CGFloat) -> CGFloat {
        min(max(max(viewportHeight, 0) / 3.5, 150), 260)
    }

    static func actualRowCount(for bottleCount: Int) -> Int {
        let n = max(0, bottleCount)
        return n / MemoryCabinet.slotsPerShelf + (n % MemoryCabinet.slotsPerShelf == 0 ? 0 : 1)
    }

    static func needsScrolling(bottleCount: Int, viewportHeight: CGFloat) -> Bool {
        CGFloat(actualRowCount(for: bottleCount)) * rowHeight(for: viewportHeight) > max(0, viewportHeight) + 0.5
    }

    private var shelves: [MemoryShelf] {
        let actualCount = Self.actualRowCount(for: bottles.count)
        let minimumVisible = Int(ceil(max(0, viewportHeight) / Self.rowHeight(for: viewportHeight)))
        let count = max(actualCount, minimumVisible)
        let actual = bottles.isEmpty ? [] : MemoryCabinet.shelves(from: bottles)
        return (0..<count).map { row in
            if row < actual.count { return actual[row] }
            return MemoryShelf(index: row, slots: Array(repeating: Bottle?.none, count: MemoryCabinet.slotsPerShelf))
        }
    }

    var body: some View {
        let rowHeight = Self.rowHeight(for: viewportHeight)
        let contentHeight = max(viewportHeight, CGFloat(Self.actualRowCount(for: bottles.count)) * rowHeight)
        let cabinet = LazyVStack(spacing: 0) {
            ForEach(shelves, id: \.index) { shelf in
                WineShelfRow(shelf: shelf, onSelect: onSelect)
                    .frame(height: rowHeight)
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .frame(height: max(0, contentHeight), alignment: .top)
        .clipped()
        .background(CabinetWood.back)

        if bottles.isEmpty {
            cabinet.accessibilityElement(children: .ignore).accessibilityLabel("Empty wine cabinet")
        } else {
            cabinet
        }
    }
}

/// Strict scroll boundaries for this cabinet only. No global UIScrollView appearance changes.
struct CabinetScrollBoundary: UIViewRepresentable {
    var onPull: () -> Void = {}

    func makeUIView(context: Context) -> Probe {
        let probe = Probe()
        probe.onPull = onPull
        return probe
    }

    func updateUIView(_ uiView: Probe, context: Context) {
        uiView.onPull = onPull
        uiView.apply()
    }

    final class Probe: UIView {
        var onPull: () -> Void = {}
        private weak var scroll: UIScrollView?

        deinit {
            scroll?.panGestureRecognizer.removeTarget(self, action: #selector(handlePan))
        }

        override func didMoveToSuperview() { super.didMoveToSuperview(); apply() }
        override func didMoveToWindow() { super.didMoveToWindow(); apply() }

        func apply() {
            var candidate = superview
            while let view = candidate {
                if let scroll = view as? UIScrollView {
                    scroll.bounces = false
                    scroll.alwaysBounceVertical = false
                    if self.scroll !== scroll {
                        self.scroll?.panGestureRecognizer.removeTarget(self, action: #selector(handlePan))
                        scroll.panGestureRecognizer.addTarget(self, action: #selector(handlePan))
                        self.scroll = scroll
                    }
                    return
                }
                candidate = view.superview
            }
        }

        /// Opens search from a downward drag at the top without letting the wood bounce.
        @objc func handlePan(_ pan: UIPanGestureRecognizer) {
            guard let scroll, pan.state == .ended else { return }
            guard scroll.contentOffset.y <= 1 else { return }
            let translation = pan.translation(in: scroll)
            if translation.y > 64, abs(translation.x) < 80 {
                onPull()
            }
        }
    }
}

enum CabinetGridAxis {
    case horizontal
    case vertical
}

struct CabinetGridLine: View {
    var axis: CabinetGridAxis

    var body: some View {
        Rectangle()
            .fill(Color.cuveeInk.opacity(0.78))
            .frame(
                width: axis == .vertical ? 1 : nil,
                height: axis == .horizontal ? 1 : nil
            )
            .accessibilityHidden(true)
    }
}
