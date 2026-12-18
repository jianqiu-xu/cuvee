import SwiftUI

struct LabelSuggestions: View {
    let data: Data
    let apply: (IdentityBlock) -> Void
    @State private var checking = true
    @State private var error: LocalizedStringKey?
    @State private var attempt = 0
    @State private var lwin: String?
    @State private var showCredits = false
    @State private var requestOnline = false
    @State private var onlineAttempt = 0
    @State private var finishedAttempt: Int?
    @State private var sentAttempt = 0
    private let online: (any BottleIdentifying)?

    init(data: Data, online: (any BottleIdentifying)? = nil, apply: @escaping (IdentityBlock) -> Void) {
        self.data = data
        self.apply = apply
        self.online = online
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if checking {
                HStack {
                    ProgressView().controlSize(.small)
                    Text("Reading the label…")
                }
            } else if let error {
                Text(error)
                Button("Read again") { attempt += 1 }
            } else {
                Label("Review wine details before saving.", systemImage: "checkmark.circle")
                    .foregroundStyle(Color.sage)
                if let lwin {
                    Button { showCredits = true } label: {
                        Label("LWIN \(lwin) · Liv-ex", systemImage: "info.circle")
                    }
                }
            }
            if online != nil && !checking {
                Button("Try online lookup") { requestOnline = true }
            }
        }
        .font(.footnote)
        .foregroundStyle(Color.cuveeMuted)
        .alert("LWIN · Liv-ex", isPresented: $showCredits) {
            Link("CC BY 4.0", destination: URL(string: "https://creativecommons.org/licenses/by/4.0/")!)
            Link("Liv-ex", destination: URL(string: "https://www.liv-ex.com/lwin/")!)
            Button("Close", role: .cancel) {}
        } message: {
            Text("LWIN by Liv-ex via Open Wine Atlas. Cuvee indexed wine names and regions for offline search.")
        }
        .task(id: attempt) {
            guard attempt != finishedAttempt else { return }
            defer { if !Task.isCancelled { finishedAttempt = attempt } }
            checking = true
            error = nil
            defer { if !Task.isCancelled { checking = false } }
            do {
                let result = try await LabelReader.read(data)
                try Task.checkCancellation()
                guard !result.isEmpty else {
                    error = "No clear label text. You can enter the details yourself."
                    return
                }
                var fields = IdentityBlock()
                result.apply(to: &fields, name: result.names.first)
                lwin = result.lwin
                apply(fields)
            } catch {
                if !Task.isCancelled { self.error = "Couldn’t read the label. You can still save your memory." }
            }
        }
        .confirmationDialog(online is OpenAIWineLookup ? Text("Send this photo to OpenAI?") :
                            Text("Send this photo for online recognition?"), isPresented: $requestOnline, titleVisibility: .visible) {
            Button("Send photo") { onlineAttempt += 1 }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("A resized copy of this photo will be sent for label recognition. Your notes stay on this device.")
        }
        .task(id: onlineAttempt) {
            guard onlineAttempt > sentAttempt, let online else { return }
            sentAttempt = onlineAttempt
            checking = true
            error = nil
            defer { checking = false }
            do {
                let suggestion = try await online.identify(originalPhoto: data)
                try Task.checkCancellation()
                var fields = IdentityBlock()
                fields.apply(suggestion)
                apply(fields)
            } catch {
                if !Task.isCancelled { self.error = "Online lookup failed. You can still enter the details." }
            }
        }
    }
}
