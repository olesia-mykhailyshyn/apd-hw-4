import SwiftUI

struct BreedFilterBar: View {
    let selection: BreedFilter
    let onSelect: (BreedFilter) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // large text sizes stack the capsules instead of wrapping their titles
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { buttons }
                VStack(spacing: 8) { buttons }
            }

            Text("Showing: \(selection.title)")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier(AccessibilityID.breedSelection)
                .accessibilityValue(selection.rawValue)
        }
    }

    private var buttons: some View {
        ForEach(BreedFilter.allCases) { filter in
            Button {
                onSelect(filter)
            } label: {
                Text(filter.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(CapsuleSegmentStyle(isSelected: filter == selection))
            .accessibilityIdentifier(AccessibilityID.breed(filter))
            .accessibilityAddTraits(filter == selection ? .isSelected : [])
        }
    }
}

private struct CapsuleSegmentStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            .background(
                Capsule().fill(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.secondarySystemFill)))
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Capsule())
    }
}

#Preview {
    BreedFilterBar(selection: .tabby) { _ in }
        .padding()
        .tint(.orange)
}
