import SwiftUI

/// The pet profile used on the Discover card and the full profile page.
struct PetCardContent: View {
    let pet: Pet
    var distance = ""
    var onOpen: (() -> Void)?
    @State private var photoIndex = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            gallery
            VStack(alignment: .leading, spacing: 10) {
                FlowLayout {
                    Pill(icon: "gift", text: Format.age(pet.age))
                    Pill(icon: pet.gender == "Female" ? "circle" : "circle.fill", text: t(pet.gender))
                    if pet.vaccinated { Pill(icon: "checkmark.shield", text: t("Vaccinated")) }
                    if let kg = pet.weightKg { Pill(icon: "scalemass", text: kg < 1 ? "\(Int(kg * 1000)) g" : "\(String(format: "%.1f", kg)) kg") }
                    Pill(icon: "heart", text: t(pet.lookingFor))
                }
                if !pet.about.isEmpty {
                    SectionTitle(text: t("About {name}", ["name": pet.name]))
                    Text(pet.about).font(.system(size: 16))
                }
                if !pet.tags.isEmpty {
                    SectionTitle(text: t("Personality"))
                    FlowLayout { ForEach(pet.tags, id: \.self) { Chip(title: t($0)) } }
                }
                if pet.favActivity != nil || pet.favFood != nil {
                    SectionTitle(text: t("Favourites"))
                    FlowLayout {
                        if let a = pet.favActivity { Chip(title: t(a)) }
                        if let f = pet.favFood { Chip(title: t(f)) }
                    }
                }
                ForEach(pet.prompts, id: \.self) { p in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(t(p.q)).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color(hex: 0x8A5A00))
                        Text(p.a).font(.system(size: 18, weight: .bold))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16).background(Theme.cream).clipShape(RoundedRectangle(cornerRadius: 16))
                }
                SectionTitle(text: t("Meet the human"))
                HStack(spacing: 12) {
                    InitialAvatar(name: pet.ownerName, size: 44)
                    VStack(alignment: .leading) {
                        Text(pet.ownerName).font(.system(size: 16, weight: .bold))
                        Text([t("Pet owner"), pet.city].filter { !$0.isEmpty }.joined(separator: " · ")).font(.system(size: 13)).foregroundStyle(Theme.muted)
                    }
                }
                if let onOpen {
                    Button(t("View {name}", ["name": pet.name]), action: onOpen).buttonStyle(.pm(.outline)).padding(.top, 12)
                }
            }
            .padding(16)
        }
    }

    private var gallery: some View {
        let photos = pet.allPhotos
        return ZStack(alignment: .bottomLeading) {
            PetPhoto(url: photos.isEmpty ? nil : photos[min(photoIndex, photos.count - 1)])
                .frame(height: 420).frame(maxWidth: .infinity)
            LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
                .allowsHitTesting(false)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(pet.name), \(pet.age)").font(.system(size: 30, weight: .heavy))
                Text([pet.breed.isEmpty ? pet.speciesText : pet.breed, distance].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.system(size: 15, weight: .medium))
            }
            .foregroundStyle(.white).padding(18).allowsHitTesting(false)
            if photos.count > 1 {
                HStack(spacing: 4) {
                    ForEach(0..<photos.count, id: \.self) { i in
                        Capsule().fill(i == photoIndex ? Color.white : Color.white.opacity(0.45)).frame(height: 3)
                    }
                }
                .padding(.horizontal, 12).frame(maxHeight: .infinity, alignment: .top).padding(.top, 10)
            }
        }
        .frame(height: 420)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .padding(10)
        .contentShape(Rectangle())
        // Tap the right half for the next photo, the left half for the one before.
        .gesture(SpatialTapGesture().onEnded { tap in
            guard photos.count > 1 else { return }
            let next = tap.location.x > 180
            photoIndex = next ? min(photos.count - 1, photoIndex + 1) : max(0, photoIndex - 1)
        })
    }
}
