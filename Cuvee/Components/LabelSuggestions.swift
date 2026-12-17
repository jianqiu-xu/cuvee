import SwiftUI

struct LabelSuggestions: View {
    let data: Data
    @Binding var identity: IdentityBlock
    let onApply: () -> Void
    @State private var reading: LabelReading?
    @State private var checking = false
    @State private var error: LocalizedStringKey?
    @State private var attempt = 0
    @State private var accepted = false
    @State private var requestOnline = false
    @State private var onlineAttempt = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if checking {
                HStack {
                    ProgressView()
                    Text("Reading the label…")
                }
            } else if accepted {
                Label("Review wine details before saving.", systemImage: "checkmark.circle")
            } else if let reading, !reading.isEmpty {
                SectionMark("From the label", color: .sage)
                let values = [reading.vintage, reading.grape].filter { !$0.isEmpty }.joined(separator: "  ·  ")
                if !values.isEmpty { Text(values).font(.subheadline.weight(.medium)) }
                if !reading.names.isEmpty && identity.wineName.trimmed.isEmpty {
                    Text("Choose a name to fill in the blank fields.")
                    WrappingHStack(spacing: 8, lineSpacing: 6) {
                        ForEach(reading.names, id: \.self) { name in
                            Button { apply(reading, name: name) } label: {
                                Text(name).font(.subheadline).lineLimit(2).frame(maxWidth: 215)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                if (!reading.grape.isEmpty && identity.grape.trimmed.isEmpty)
                    || (!reading.vintage.isEmpty && identity.vintage.trimmed.isEmpty) {
                    Button("Use label details") { apply(reading, name: nil) }
                }
            }
            if let error {
                Text(error)
                Button("Read again") { attempt += 1 }
            }
            #if DEBUG
            if OpenAICredential.value() != nil, !checking {
                Button("Try online lookup") { requestOnline = true }
            }
            #endif
        }
        .font(.footnote)
        .foregroundStyle(Color.cuveeMuted)
        .task(id: attempt) {
            error = nil
            checking = true
            do {
                let result = try await LabelReader.read(data)
                guard !Task.isCancelled else { return }
                reading = result
                if result.isEmpty { error = "No clear label text. You can enter the details yourself." }
            } catch {
                if !Task.isCancelled { self.error = "Couldn’t read the label. You can still save your memory." }
            }
            if !Task.isCancelled { checking = false }
        }
        #if DEBUG
        .confirmationDialog("Send this photo to OpenAI?", isPresented: $requestOnline, titleVisibility: .visible) {
            Button("Send photo") { onlineAttempt += 1 }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("A resized copy of this photo will be sent for label recognition. Your notes stay on this device.")
        }
        .task(id: onlineAttempt) {
            guard onlineAttempt > 0 else { return }
            checking = true
            error = nil
            defer { checking = false }
            do {
                let suggestion = try await OpenAIWineLookup().identify(originalPhoto: data)
                guard !Task.isCancelled else { return }
                identity.apply(suggestion)
                accepted = true
                onApply()
            } catch {
                if !Task.isCancelled { self.error = "Online lookup failed. You can still enter the details." }
            }
        }
        #endif
    }

    private func apply(_ reading: LabelReading, name: String?) {
        reading.apply(to: &identity, name: name)
        accepted = true
        onApply()
    }
}
