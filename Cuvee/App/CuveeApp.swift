import SwiftUI

@main
struct CuveeApp: App {
    @State private var store: BottleStore

    init() {
        let store = Self.makeStore()
        _store = State(initialValue: store)
    }

    private static func makeStore() -> BottleStore {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-previewCabinet") {
            let arguments = ProcessInfo.processInfo.arguments
            var count = 14
            if let index = arguments.firstIndex(of: "-cabinetCount"),
               arguments.indices.contains(index + 1),
               let requested = Int(arguments[index + 1]) {
                count = max(0, requested)
            }
            var bottles = CabinetPreviewData.samples(count)
            if arguments.contains("-previewStory"), !bottles.isEmpty {
                let i = bottles.count - 1
                bottles[i].memory = MemoryBlock(line: String(localized: "The last glass on the terrace. It started to rain just as we finished dinner."),
                                               tags: ["Again"], place: "Restaurant", occasion: "Dinner")
                bottles[i].impression = ImpressionBlock(color: "Ruby", aromas: ["Red berry", "Floral", "Spice", "Earth"],
                                                       body: "Medium", sweetness: "Dry", finish: "Long", score: 8)
                bottles[i].identity.lessonSentence = LessonLibrary.sentence(region: bottles[i].identity.region,
                                                                            grape: bottles[i].identity.grape) ?? ""
                bottles[i].identity.lessonChosen = true
            }
            let preview = BottleStore(previewBottles: bottles)
            if arguments.contains("-previewPhoto"), let id = preview.memories.first?.id {
                let image = UIGraphicsImageRenderer(size: CGSize(width: 420, height: 540)).image { ctx in
                    UIColor(Color.cuveePaper).setFill()
                    ctx.fill(CGRect(x: 0, y: 0, width: 420, height: 540))
                    for (i, line) in ["DOMAINE SAMPLE", "2019", "Pinot Noir"].enumerated() {
                        (line as NSString).draw(at: CGPoint(x: 42, y: 150 + i * 80), withAttributes: [
                            .font: UIFont.boldSystemFont(ofSize: 34), .foregroundColor: UIColor(Color.cuveeWine)
                        ])
                    }
                }
                if let bytes = ImageEncoding.jpeg(image) { try? preview.storeOriginalPhoto(id, jpeg: bytes) }
            }
            return preview
        }
        #endif
        return BottleStore()
    }

    var body: some Scene {
        WindowGroup {
            MemoriesView()
                .environment(store)
                .tint(Color.cuveeWine)
        }
    }
}
