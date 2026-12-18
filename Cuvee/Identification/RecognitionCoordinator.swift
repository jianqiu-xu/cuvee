import Foundation

struct RecognitionCoordinator: Sendable {
    var cloud: (any CloudLabelExtracting)?
    var timeout: Duration = .seconds(5)
    var onDevice: @Sendable (WineExtraction) async -> LabelFields = { await OnDeviceLabel.extract($0) }

    static var configured: Self {
        // Intentionally absent from both build configurations until entitlement approval.
        #if CUVEE_ENABLE_PCC && canImport(FoundationModels) && compiler(>=6.4)
        if #available(iOS 27.0, *) { return Self(cloud: PCCLabel()) }
        #endif
        return Self()
    }

    func recognize(lines: [String], prominent: [String], allowPCC: Bool = false) async throws -> LabelReading {
        try Task.checkCancellation()
        let content = lines.filter { !LabelVocabulary.isBoilerplate($0) }
        let lookup = WineCatalog.lookup(content)
        try Task.checkCancellation()
        var fields = await onDevice(WineExtraction(lines: lines)).grounded(in: lines)
        try Task.checkCancellation()
        if fields.producer.isEmpty { fields.producer = lookup.producer ?? "" }
        let local = LabelReading.parse(prominent, fields: fields, match: lookup.match)

        guard allowPCC, let cloud,
              RecognitionQuality.evaluate(local, lines: content) == .needsHelp else { return local }
        let request = WineExtraction(lines: content)
        let response = await supplementalFields(from: cloud, request: request)
        // Cancelling a replaced photo must never deliver even a fallback to its editor.
        try Task.checkCancellation()
        guard let response else { return local }
        let extra = response.grounded(in: [request.prompt])
        if !LabelVocabulary.validTitle(fields.name), LabelVocabulary.validTitle(extra.name) {
            fields.name = extra.name
        }
        fields.producer = local.producer.isEmpty ? extra.producer : local.producer
        if fields.region.isEmpty { fields.region = extra.region }
        if fields.appellation.isEmpty { fields.appellation = extra.appellation }
        if fields.grape.isEmpty { fields.grape = extra.grape }
        // Reuse the local parser. Vintage, type and LWIN remain under local control.
        return LabelReading.parse(prominent, fields: fields, match: lookup.match)
    }

    private func supplementalFields(from provider: any CloudLabelExtracting,
                                    request: WineExtraction) async -> LabelFields? {
        // A cancelled task group still waits for its children. Stop waiting at
        // the deadline even when a provider is slow to acknowledge cancellation.
        let (stream, output) = AsyncStream<LabelFields>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let work = Task {
            defer { output.finish() }
            guard !Task.isCancelled, await provider.status == .available,
                  !Task.isCancelled else { return }
            // Includes network failure and quota exhaustion during generation.
            if let result = try? await provider.extract(request), !Task.isCancelled {
                output.yield(result)
            }
        }
        let deadline = Task {
            do { try await Task.sleep(for: timeout) } catch { return }
            output.finish()
        }
        defer {
            output.finish()
            work.cancel()
            deadline.cancel()
        }
        var iterator = stream.makeAsyncIterator()
        return await iterator.next()
    }
}
