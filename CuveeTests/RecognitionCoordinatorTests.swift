import Foundation
import Testing
@testable import Cuvee

private actor MockCloud: CloudLabelExtracting {
    enum Behavior: Sendable {
        case fields(LabelFields)
        case offline
        case pending
    }

    let availability: CloudLabelStatus
    let behavior: Behavior
    private(set) var checks = 0
    private(set) var prompts: [String] = []
    private(set) var cancelled = false

    init(_ behavior: Behavior = .fields(LabelFields()), status: CloudLabelStatus = .available) {
        self.behavior = behavior
        availability = status
    }

    var status: CloudLabelStatus {
        checks += 1
        return availability
    }

    func extract(_ request: WineExtraction) async throws -> LabelFields {
        prompts.append(request.prompt)
        switch behavior {
        case .fields(let fields): return fields
        case .offline: throw URLError(.notConnectedToInternet)
        case .pending:
            do { try await Task.sleep(for: .seconds(15)) } catch {
                cancelled = true
                throw error
            }
            return LabelFields(name: "Late")
        }
    }
}

struct RecognitionCoordinatorTests {
    private let lines = ["HILLTOP SAMPLE", "Autumn Song", "2021", "Vin Blanc", "Bottled by XYZ"]

    private func coordinator(_ cloud: MockCloud? = nil, timeout: Duration = .seconds(2)) -> RecognitionCoordinator {
        RecognitionCoordinator(cloud: cloud, timeout: timeout, onDevice: { _ in LabelFields() })
    }

    @Test func productionDefaultsAndConsentPreventCloudAccess() async throws {
        #if !CUVEE_ENABLE_PCC
        #expect(RecognitionCoordinator.configured.cloud == nil)
        #endif
        let provider = MockCloud(.offline)
        let result = try await coordinator(provider).recognize(lines: lines, prominent: lines)
        let offline = try await coordinator().recognize(lines: lines, prominent: lines, allowPCC: true)
        #expect(result == offline)
        #expect(result.vintage == "2021")
        #expect(result.wineType == .white)
        #expect(await provider.checks == 0)
        #expect(await provider.prompts.isEmpty)
    }

    @Test func clearOrUnusableEvidenceSkipsEvenAvailabilityChecks() async throws {
        let provider = MockCloud()
        let reader = coordinator(provider)
        for label in [["Penfolds", "Grange"], ["Champagne", "750ml"], ["2022", "Pinot Noir"], []] {
            _ = try await reader.recognize(lines: label, prominent: label, allowPCC: true)
        }
        #expect(await provider.checks == 0)
        let known = LabelReading(names: ["Autumn Song"], producer: "Hilltop Sample")
        #expect(RecognitionQuality.evaluate(known, lines: lines) == .sufficient)
        #expect(RecognitionQuality.evaluate(LabelReading(names: ["Hilltop Sample"]), lines: lines) == .needsHelp)
    }

    @Test func unavailableOrOverQuotaSkipsGeneration() async throws {
        let expected = try await coordinator().recognize(lines: lines, prominent: lines)
        for status in [CloudLabelStatus.unavailable, .quotaReached] {
            let provider = MockCloud(status: status)
            let result = try await coordinator(provider).recognize(lines: lines, prominent: lines, allowPCC: true)
            #expect(result == expected)
            #expect(await provider.checks == 1)
            #expect(await provider.prompts.isEmpty)
        }
    }

    @Test func supplementalFieldsRequirePrintedEvidenceAndRespectManualEdits() async throws {
        let provider = MockCloud(.fields(LabelFields(name: "Autumn Song", producer: "Hilltop Sample",
                                                     region: "Bordeaux", grape: "Chardonnay")))
        let result = try await coordinator(provider).recognize(lines: lines, prominent: lines, allowPCC: true)
        #expect(await provider.prompts == ["HILLTOP SAMPLE\nAutumn Song\n2021\nVin Blanc"])
        #expect(result.names.first == "Autumn Song")
        #expect(result.producer == "Hilltop Sample")
        #expect(result.grape.isEmpty && result.region.isEmpty)
        #expect(result.lwin == nil)
        #expect(result.wineType == .white)
        #expect(result.vintage == "2021")
        var manual = IdentityBlock(wineName: "Our trip", vintage: "2019")
        result.apply(to: &manual, name: result.names.first)
        #expect(manual.wineName == "Our trip")
        #expect(manual.vintage == "2019")
        #expect(manual.producer == "Hilltop Sample")
    }

    @Test func cloudCannotReplaceLocallyIdentifiedProducerOrRegion() async throws {
        let input = ["Domaine Cuvee Test", "Autumn Song", "Loire", "Nantes"]
        let cloud = MockCloud(.fields(LabelFields(name: "Autumn Song", producer: "Nantes", region: "Nantes")))
        let reader = RecognitionCoordinator(cloud: cloud, onDevice: { _ in LabelFields(region: "Loire") })
        let result = try await reader.recognize(lines: input, prominent: input, allowPCC: true)
        #expect(await cloud.prompts.count == 1)
        #expect(result.names.first == "Autumn Song")
        #expect(result.producer == "Domaine Cuvee Test")
        #expect(result.region == "Loire")
    }

    @Test func boundsPromptAndRejectsUnseenOrBoilerplateText() async throws {
        let input = lines + [String(repeating: "X", count: 1700), "Somewhere"]
        let provider = MockCloud(.fields(LabelFields(name: "Vin Blanc", producer: "XYZ", region: "Somewhere")))
        let result = try await coordinator(provider).recognize(lines: input, prominent: input, allowPCC: true)
        #expect(await provider.prompts.first?.count == 1600)
        #expect(result.names.first == "HILLTOP SAMPLE")
        #expect(result.producer.isEmpty && result.region.isEmpty)
    }

    @Test func networkFailureAndTimeoutReturnSameLocalResult() async throws {
        let expected = try await coordinator().recognize(lines: lines, prominent: lines)
        for provider in [MockCloud(.offline), MockCloud(.pending)] {
            let result = try await coordinator(provider, timeout: .milliseconds(150))
                .recognize(lines: lines, prominent: lines, allowPCC: true)
            #expect(await provider.prompts.count == 1)
            #expect(result == expected)
        }
    }

    @Test func replacementPhotoCancelsPendingRequestInsteadOfDeliveringOldFields() async throws {
        let provider = MockCloud(.pending)
        let task = Task {
            try await coordinator(provider).recognize(lines: lines, prominent: lines, allowPCC: true)
        }
        for _ in 0..<100 {
            if await !provider.prompts.isEmpty { break }
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(await provider.prompts.count == 1)
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        for _ in 0..<100 {
            if await provider.cancelled { break }
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(await provider.cancelled)
    }
}
