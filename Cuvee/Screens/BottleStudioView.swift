import SwiftUI
import UIKit

#if DEBUG
/// Development inspection of the shared Bordeaux. It does not read or write the journal.
struct BottleStudioView: View {
    var page: Int = BottleStudioView.pageFromLaunch()

    var body: some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.cuveeSerif(.title3))
                .foregroundStyle(Color.cuveeInk)
                .frame(maxWidth: .infinity, alignment: .leading)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.cuveeRecess.ignoresSafeArea())
    }

    private var title: String {
        switch page {
        case 1: "Same bottle, four labels"
        case 2: "Same bottle, four capsules"
        case 3: "Cabinet cell size"
        case 4: "Previous drawing and this one"
        case 5: "Reclining master and the approved artwork"
        case 6: "Reclining glass, capsule and label"
        default: "Master bottle"
        }
    }

    @ViewBuilder
    private var content: some View {
        switch page {
        case 1:
            variantGrid(visuals: Self.labelVariants)
        case 2:
            variantGrid(visuals: Self.capsuleVariants)
        case 3:
            cellRow
        case 4:
            comparison
        case 5:
            recliningMasterCompare
        case 6:
            recliningVariants
        default:
            MasterBottleView(visual: Self.master, alignment: .center)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 36)
        }
    }

    /// Left is the composited asset. Right is bottle_master.png, unchanged.
    private var recliningMasterCompare: some View {
        HStack(alignment: .bottom, spacing: 8) {
            RecliningBottleView(visual: Self.recliningMaster, showsMasterArtwork: true)
            Image("RecliningBottleMaster")
                .resizable()
                .interpolation(.high)
                .aspectRatio(RecliningBottleCanvas.aspect, contentMode: .fit)
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CabinetWood.back)
    }

    private var recliningVariants: some View {
        let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(Array(Self.recliningVariantsList.enumerated()), id: \.offset) { _, visual in
                RecliningBottleView(visual: visual)
                    .frame(height: 280)
                    .background(CabinetWood.back)
            }
        }
    }

    private func variantGrid(visuals: [BottleVisual]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 18) {
            ForEach(visuals.indices, id: \.self) { index in
                MasterBottleView(visual: visuals[index], alignment: .center)
                    .frame(height: 280)
            }
        }
    }

    private var cellRow: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Four columns, the height of a cabinet row.")
                .font(.subheadline)
                .foregroundStyle(Color.cuveeMuted)
            HStack(spacing: 0) {
                ForEach(Self.labelVariants.indices, id: \.self) { index in
                    MasterBottleView(visual: Self.labelVariants[index], alignment: .bottom)
                        .padding(.horizontal, 4)
                        .padding(.bottom, 3)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .overlay(alignment: .leading) { CabinetGridLine(axis: .vertical) }
                }
            }
            .overlay(alignment: .trailing) { CabinetGridLine(axis: .vertical) }
            .overlay(alignment: .top) { CabinetGridLine(axis: .horizontal) }
            .overlay(alignment: .bottom) { CabinetGridLine(axis: .horizontal) }
            .frame(height: WineCabinetView.rowHeight(for: 750))
        }
    }

    private var comparison: some View {
        HStack(alignment: .bottom, spacing: 16) {
            VStack(spacing: 8) {
                BordeauxBottleView(
                    label: CabinetBottleLabel(
                        producer: Self.master.producer,
                        vintage: Self.master.vintage,
                        region: Self.master.region
                    ),
                    showsFullBottle: true
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text("Previous")
                    .font(.caption)
                    .foregroundStyle(Color.cuveeMuted)
            }
            VStack(spacing: 8) {
                MasterBottleView(visual: Self.master, alignment: .bottom)
                Text("Current")
                    .font(.caption)
                    .foregroundStyle(Color.cuveeMuted)
            }
        }
        .frame(maxHeight: .infinity)
    }

    static func pageFromLaunch() -> Int {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-studioPage"),
              arguments.indices.contains(index + 1),
              let page = Int(arguments[index + 1]) else { return 0 }
        return page
    }

    static let recliningMaster = BottleVisual(
        glassHex: RecliningBottleCanvas.glassHex,
        capsuleHex: RecliningBottleCanvas.capsuleHex,
        producer: "Domaine Sample",
        vintage: "2019",
        region: "Burgundy",
        appellation: "Volnay"
    )

    static let recliningVariantsList: [BottleVisual] = [
        BottleVisual(
            glassHex: RecliningBottleCanvas.glassHex,
            capsuleHex: "973D3D",
            producer: "Domaine Sample",
            vintage: "2019",
            region: "Burgundy",
            appellation: "Volnay"
        ),
        BottleVisual(
            glassHex: "3E5340",
            capsuleHex: "5C3A55",
            producer: "Quiet Farm",
            vintage: "2018",
            region: "Loire",
            appellation: "Sancerre"
        ),
        BottleVisual(
            glassHex: "2C2628",
            capsuleHex: "8C6A3E",
            producer: "Hill House",
            region: "Piedmont",
            appellation: "Barolo"
        ),
        BottleVisual(
            glassHex: RecliningBottleCanvas.glassHex,
            capsuleHex: "A33B38",
            producer: "North Slope",
            vintage: "2017",
            region: "Napa",
            labelImage: sampleLabelPhoto(),
            labelToken: "geometric-sample"
        )
    ]

    static let master = BottleVisual(
        producer: "Domaine Sample",
        vintage: "2019",
        region: "Burgundy",
        appellation: "Volnay"
    )

    static let labelVariants: [BottleVisual] = [
        master,
        BottleVisual(producer: "Quiet Farm", vintage: "2018", region: "Loire", appellation: "Sancerre"),
        BottleVisual(producer: "Hill House", vintage: "", region: "Piedmont", appellation: "Barolo"),
        BottleVisual(
            producer: "North Slope",
            vintage: "2017",
            region: "Napa",
            labelImage: sampleLabelPhoto(),
            labelToken: "geometric-sample"
        )
    ]

    static let capsuleVariants: [BottleVisual] = [
        master,
        recolored(master, capsule: "2C2628"),
        recolored(master, capsule: "3C4A3A"),
        recolored(master, capsule: "8C6A3E")
    ]

    private static func recolored(_ visual: BottleVisual, capsule: String) -> BottleVisual {
        var copy = visual
        copy.capsuleHex = capsule
        return copy
    }

    /// A stand-in for a saved label photo. It is not winery artwork.
    static func sampleLabelPhoto() -> UIImage {
        let size = CGSize(width: 240, height: 320)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            UIColor(red: 0.93, green: 0.89, blue: 0.78, alpha: 1).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            UIColor(red: 0.45, green: 0.38, blue: 0.32, alpha: 1).setFill()
            ctx.cgContext.fillEllipse(in: CGRect(x: 70, y: 40, width: 100, height: 100))
            UIColor(red: 0.55, green: 0.32, blue: 0.28, alpha: 1).setFill()
            ctx.fill(CGRect(x: 36, y: 180, width: 168, height: 18))
            ctx.fill(CGRect(x: 56, y: 214, width: 128, height: 10))
        }
    }
}

#if DEBUG
#Preview("Large") {
    BottleStudioView(page: 0)
}

#Preview("Labels") {
    BottleStudioView(page: 1)
}

#Preview("Capsules") {
    BottleStudioView(page: 2)
}

#Preview("Cell") {
    BottleStudioView(page: 3)
}

#Preview("Compare") {
    BottleStudioView(page: 4)
}
#endif
#endif
