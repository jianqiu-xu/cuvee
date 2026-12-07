import SwiftUI

/// Sample identity for the profile tab. It is not a bottle and is not stored in the journal.
struct SampleProfile {
    var name: String
    var subtitle: String
    var sampleMark: String

    static let preview = SampleProfile(
        name: "Alex",
        subtitle: "Wine journal enthusiast",
        sampleMark: "Sample profile"
    )
}

struct ProfileView: View {
    @AppStorage(ReduceAnimations.storageKey) private var reduceAnimations = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let profile = SampleProfile.preview

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                JournalSection(title: "Settings") {
                    Toggle(isOn: $reduceAnimations) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Reduce animations")
                                .font(.body)
                                .foregroundStyle(Color.cuveeInk)
                            Text("Also on when the system Reduce Motion setting is on.")
                                .font(.caption)
                                .foregroundStyle(Color.cuveeMuted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .tint(Color.cuveeWine)
                    .frame(minHeight: 44)
                }
                JournalSection(title: "About Cuvee") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Cuvee")
                            .font(.cuveeSerif(.title3))
                            .foregroundStyle(Color.cuveeInk)
                        Text("A journal of the bottles you keep.")
                            .font(.body)
                            .foregroundStyle(Color.cuveeInk)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("The cabinet, photos, and notes stay on this phone. There is no account and no cloud copy. When a lookup key is set, a label photo is sent to read the producer, vintage, and region.")
                            .font(.subheadline)
                            .foregroundStyle(Color.cuveeMuted)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(versionLine)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Color.cuveeInk)
                            .accessibilityLabel(versionLine)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 28)
            .padding(.bottom, TabBarMetrics.clearance(accessibility: dynamicTypeSize.isAccessibilitySize) + 8)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .journalScreen()
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            Text(String(profile.name.prefix(1)))
                .font(.cuveeSerif(.title))
                .foregroundStyle(Color.cuveeWine)
                .frame(width: 64, height: 64)
                .background(TabChrome.rose, in: Circle())
                .accessibilityLabel("Sample avatar")
            VStack(alignment: .leading, spacing: 4) {
                Text("Your profile")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.cuveeMuted)
                Text(profile.name)
                    .font(.cuveeSerif(.title2))
                    .foregroundStyle(Color.cuveeInk)
                Text(profile.subtitle)
                    .font(.body)
                    .foregroundStyle(Color.cuveeMuted)
                    .fixedSize(horizontal: false, vertical: true)
                Text(profile.sampleMark)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.cuveeMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .contain)
    }

    private var versionLine: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "Version \(version) (\(build))"
    }
}
