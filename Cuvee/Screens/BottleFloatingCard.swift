import SwiftUI

/// A card over the cabinet. Tap the dimmed page, or swipe the card down, to close it.
struct BottleFloatingCard: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.cuveeReduceAnimations) private var reduceAnimations

    private var motionsReduced: Bool {
        reduceMotion || reduceAnimations
    }

    let bottleID: UUID
    var onDismiss: () -> Void

    @State private var drag: CGFloat = 0
    @State private var editingImpression = false
    @State private var editingWine = false
    @State private var confirmingRemove = false

    private var bottle: Bottle? {
        store.bottle(id: bottleID)
    }

    var body: some View {
        ZStack {
            Button(action: onDismiss) {
                Color.black.opacity(0.34)
                    .ignoresSafeArea()
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss bottle card")

            if let bottle {
                card(bottle)
                    .offset(y: motionsReduced ? 0 : max(drag, 0))
                    .gesture(dismissDrag)
                    .padding(.horizontal, 20)
            }
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onDismiss)
        .sheet(isPresented: $editingImpression) {
            NavigationStack {
                ImpressionSheet(bottleID: bottleID)
            }
            .environment(store)
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $editingWine) {
            NavigationStack {
                WineView(bottleID: bottleID)
            }
            .environment(store)
            .presentationDragIndicator(.visible)
        }
        .confirmationDialog(
            "Remove this bottle?",
            isPresented: $confirmingRemove,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                store.delete(bottleID)
                onDismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The photo and the card are deleted from this phone.")
        }
    }

    private func card(_ bottle: Bottle) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                Text(bottle.cabinetProducer)
                    .font(.cuveeSerif(.title2))
                    .foregroundStyle(Color.cuveeInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.cuveeInk)
                        .frame(width: 44, height: 44)
                        .liquidGlassCircle()
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }

            HStack(alignment: .center, spacing: 16) {
                MasterBottleView(
                    visual: .from(
                        bottle,
                        labelImage: store.labelImage(for: bottle),
                        capsuleImage: store.capsuleImage(for: bottle)
                    ),
                    alignment: .center
                )
                .frame(width: 72, height: 168)

                VStack(alignment: .leading, spacing: 4) {
                    detailLine(bottle)
                    if let score = bottle.cabinetScore {
                        Text("Score \(score) out of 10")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.cuveeInk)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !bottle.cardMemory.isEmpty {
                Text(bottle.cardMemory)
                    .font(.cuveeSerif(.body))
                    .foregroundStyle(Color.cuveeInk)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !bottle.identity.lessonSentence.isEmpty {
                LessonRow(chips: bottle.impression.chipWords, sentence: bottle.identity.lessonSentence)
            }

            cardActions
        }
        .padding(20)
        .frame(maxWidth: 440)
        .background(Color.cuveePaper, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(bottle.cabinetAccessibilityLabel)
    }

    private var cardActions: some View {
        Group {
            if #available(iOS 26, *) {
                GlassEffectContainer(spacing: 8) {
                    actionButtons
                }
            } else {
                actionButtons
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 8) {
            Button {
                editingWine = true
            } label: {
                SecondaryLabel(title: "Edit the wine")
            }
            .buttonStyle(.plain)

            Button {
                editingImpression = true
            } label: {
                SecondaryLabel(title: "Edit impression")
            }
            .buttonStyle(.plain)

            Button {
                confirmingRemove = true
            } label: {
                Text("Remove from Memories")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.cuveeWine)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .liquidGlassSurface()
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove from Memories")
        }
    }

    @ViewBuilder
    private func detailLine(_ bottle: Bottle) -> some View {
        let parts = [
            bottle.identity.vintage.trimmed,
            bottle.identity.region.trimmed,
            bottle.identity.appellation.trimmed,
            bottle.identity.grape.trimmed
        ].filter { !$0.isEmpty }
        if !parts.isEmpty {
            Text(parts.joined(separator: " · "))
                .font(.subheadline)
                .foregroundStyle(Color.cuveeMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var dismissDrag: some Gesture {
        DragGesture(minimumDistance: 16)
            .onChanged { value in
                guard !motionsReduced else { return }
                drag = max(0, value.translation.height)
            }
            .onEnded { value in
                if value.translation.height > 72 {
                    onDismiss()
                } else if motionsReduced {
                    drag = 0
                } else {
                    withAnimation(.easeOut(duration: 0.2)) {
                        drag = 0
                    }
                }
            }
    }
}
