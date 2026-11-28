import SwiftUI

struct CatCardView: View {
    let cat: Cat
    @ScaledMetric(relativeTo: .largeTitle) private var imageSize = 140

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: cat.imageName)
                .resizable()
                .scaledToFit()
                .frame(width: min(imageSize, 200), height: min(imageSize, 200))
                .foregroundStyle(.tint)
                .accessibilityLabel("\(cat.breedName) cat")
                .accessibilityIdentifier(AccessibilityID.image)

            Text(cat.displayName)
                .font(.largeTitle.bold())
                .accessibilityIdentifier(AccessibilityID.name)
                .accessibilityValue(cat.id)

            Text(cat.breedName)
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .padding(32)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

#Preview {
    CatCardView(cat: FixtureCatService.cats[0])
        .padding()
        .tint(.orange)
}
