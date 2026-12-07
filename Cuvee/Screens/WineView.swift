import SwiftUI

struct WineView: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.bottleIdentifier) private var identifier
    @Environment(\.dismiss) private var dismiss

    let bottleID: UUID
    var primaryTitle: String? = nil
    var onContinue: (() -> Void)?
    var onClose: (() -> Void)?

    @State private var ready = false
    @State private var producer = ""
    @State private var vintage = ""
    @State private var region = ""
    @State private var appellation = ""
    @State private var grape = ""
    @State private var matchConfidence: Double?
    @State private var suggestionIsSample = false
    @State private var lookupFailure: String?
    @State private var storedLesson = ""
    @State private var lessonChosen = false
    @State private var baselineRegion = ""
    @State private var baselineGrape = ""
    @State private var chips: [String] = []

    private var lesson: String {
        LessonLibrary.sentenceToKeep(
            stored: storedLesson,
            wasChosen: lessonChosen,
            baselineRegion: baselineRegion,
            baselineGrape: baselineGrape,
            region: region,
            grape: grape
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            if ready {
                form
            } else {
                VStack(spacing: 16) {
                    ProgressView()
                    Text("Reading the label…")
                        .font(.subheadline)
                        .foregroundStyle(Color.cuveeMuted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .journalScreen()
        .navigationTitle("The wine")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(onClose == nil ? "Close" : "Cancel") {
                    if let onClose {
                        onClose()
                    } else {
                        save()
                        dismiss()
                    }
                }
                .liquidGlassButton()
            }
        }
        .task { await prepare() }
        .onAppear {
            guard ready else { return }
            chips = store.bottle(id: bottleID)?.impression.chipWords ?? []
        }
        .onDisappear {
            guard ready else { return }
            save()
        }
    }

    private var form: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if let lookupFailure {
                        Text(lookupFailure)
                            .font(.subheadline)
                            .foregroundStyle(Color.cuveeWine)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityLabel(lookupFailure)
                    } else if suggestionIsSample {
                        Text(sampleLine)
                            .font(.subheadline)
                            .foregroundStyle(Color.cuveeMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    JournalField(title: "Producer", text: $producer)
                    JournalField(
                        title: "Vintage",
                        text: $vintage,
                        capitalization: .never,
                        keyboard: .numbersAndPunctuation
                    )
                    JournalField(title: "Region", text: $region)
                    JournalField(title: "Appellation", text: $appellation)
                    JournalField(title: "Grape", text: $grape)
                    if !lesson.isEmpty {
                        JournalSection(title: "From this place and grape") {
                            LessonRow(chips: chips, sentence: lesson)
                        }
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)

            PrimaryButton(title: primaryTitle ?? (onContinue == nil ? "Save" : "Continue")) {
                save()
                if let onContinue {
                    onContinue()
                } else {
                    dismiss()
                }
            }
            .padding(20)
        }
    }

    private var sampleLine: String {
        if let matchConfidence {
            let percent = Int((matchConfidence * 100).rounded())
            return "Sample suggestion · \(percent)%. Not a reading of your photo. Change any field."
        }
        return "Sample suggestion, not a reading of your photo. Change any field."
    }

    private func prepare() async {
        guard !ready else { return }
        await offerSuggestionIfNeeded()
        if Task.isCancelled { return }
        load()
        ready = true
    }

    private func offerSuggestionIfNeeded() async {
        guard let bottle = store.bottle(id: bottleID), !bottle.identity.suggestionApplied else { return }
        let photo = store.originalPhotoData(for: bottleID) ?? Data()
        let suggestion: IdentitySuggestion
        do {
            suggestion = try await identifier.identify(originalPhoto: photo)
        } catch is CancellationError {
            return
        } catch let failure as WineLookupFailure {
            guard !Task.isCancelled else { return }
            lookupFailure = failure.message
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            guard !Task.isCancelled else { return }
            lookupFailure = WineLookupFailure.couldNotRead.message
            return
        }
        guard !Task.isCancelled else { return }
        guard let latest = store.bottle(id: bottleID), !latest.identity.suggestionApplied else { return }
        var identity = latest.identity
        if identity.producer.isEmpty { identity.producer = suggestion.producer }
        if identity.vintage.isEmpty { identity.vintage = suggestion.vintage }
        if identity.region.isEmpty { identity.region = suggestion.region }
        if identity.appellation.isEmpty { identity.appellation = suggestion.appellation }
        if identity.grape.isEmpty { identity.grape = suggestion.grape }
        if identity.matchConfidence == nil { identity.matchConfidence = suggestion.matchConfidence }
        identity.suggestionApplied = true
        identity.suggestionIsSample = suggestion.isSample
        lookupFailure = nil
        store.updateIdentity(bottleID, identity)
    }

    private func load() {
        guard let bottle = store.bottle(id: bottleID) else { return }
        let identity = bottle.identity
        producer = identity.producer
        vintage = identity.vintage
        region = identity.region
        appellation = identity.appellation
        grape = identity.grape
        matchConfidence = identity.matchConfidence
        suggestionIsSample = identity.suggestionIsSample
        storedLesson = identity.lessonSentence
        lessonChosen = identity.lessonChosen
        baselineRegion = identity.region.trimmed
        baselineGrape = identity.grape.trimmed
        chips = bottle.impression.chipWords
    }

    private func save() {
        guard ready, store.bottle(id: bottleID) != nil else { return }
        let sentence = lesson
        let identity = IdentityBlock(
            producer: producer.trimmed,
            vintage: vintage.trimmed,
            region: region.trimmed,
            appellation: appellation.trimmed,
            grape: grape.trimmed,
            matchConfidence: matchConfidence,
            suggestionApplied: true,
            suggestionIsSample: suggestionIsSample,
            lessonSentence: sentence,
            lessonChosen: true
        )
        store.updateIdentity(bottleID, identity)
        storedLesson = sentence
        lessonChosen = true
        baselineRegion = identity.region
        baselineGrape = identity.grape
    }
}
