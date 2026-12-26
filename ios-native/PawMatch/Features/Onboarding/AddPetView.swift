import PhotosUI
import SwiftUI

struct AddPetView: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss
    var closable = false

    var body: some View {
        AddPetForm(vm: AddPetViewModel(uid: session.uid, profile: session.profile), closable: closable) {
            Task { await session.reload(); if closable { dismiss() } }
        }
    }
}

private struct AddPetForm: View {
    @StateObject var vm: AddPetViewModel
    let closable: Bool
    let onDone: () -> Void
    @State private var pick: PhotosPickerItem?
    @Environment(\.dismiss) private var dismiss

    init(vm: AddPetViewModel, closable: Bool, onDone: @escaping () -> Void) {
        _vm = StateObject(wrappedValue: vm)
        self.closable = closable
        self.onDone = onDone
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text(t("Create your pet's profile")).font(.system(size: 28, weight: .heavy))

                    if vm.needsOwner {
                        SectionTitle(text: t("Your name"))
                        PMField(placeholder: t("Sara"), text: $vm.ownerName); FieldError(text: vm.err("owner"))
                        SectionTitle(text: t("Where do you live?"))
                        PMField(placeholder: t("Maadi, Cairo"), text: $vm.ownerCity); FieldError(text: vm.err("city"))
                    }

                    photo

                    SectionTitle(text: t("Pet name"))
                    PMField(placeholder: t("Luna"), text: $vm.name).accessibilityIdentifier("pet-name"); FieldError(text: vm.err("name"))

                    SectionTitle(text: t("What kind of pet?"))
                    FlowLayout { ForEach(PetOptions.species, id: \.self) { s in Chip(title: t(s), on: vm.species == s) { vm.species = s } } }
                    if vm.species == "Other" { PMField(placeholder: t("Guinea pig"), text: $vm.kind); FieldError(text: vm.err("kind")) }

                    SectionTitle(text: t("Breed"))
                    PMField(placeholder: t("Golden Retriever"), text: $vm.breed); FieldError(text: vm.err("breed"))

                    HStack(alignment: .top, spacing: 14) {
                        VStack(alignment: .leading) {
                            SectionTitle(text: t("Age (years)"))
                            Stepper(value: $vm.age, in: 0...40) { Text(Format.age(vm.age)).font(.system(size: 16, weight: .semibold)) }
                        }
                        VStack(alignment: .leading) {
                            SectionTitle(text: t("Weight (kg)"))
                            PMField(placeholder: "4.5", text: $vm.weight, keyboard: .decimalPad); FieldError(text: vm.err("weight"))
                        }
                    }

                    SectionTitle(text: t("Gender"))
                    HStack { ForEach(["Female", "Male"], id: \.self) { g in Chip(title: t(g), on: vm.gender == g) { vm.gender = g } } }

                    SectionTitle(text: t("Looking for"))
                    HStack { ForEach(["Playdates", "Friends"], id: \.self) { l in Chip(title: t(l), on: vm.lookingFor == l) { vm.lookingFor = l } } }

                    Toggle(t("Vaccinated"), isOn: $vm.vaccinated).font(.system(size: 16, weight: .semibold)).padding(.top, 12)

                    SectionTitle(text: t("Favourite activity"))
                    FlowLayout { ForEach(PetOptions.activities, id: \.self) { a in Chip(title: t(a), on: vm.favActivity == a) { vm.favActivity = a } } }
                    FieldError(text: vm.err("act"))
                    SectionTitle(text: t("Favourite food"))
                    FlowLayout { ForEach(PetOptions.foods, id: \.self) { f in Chip(title: t(f), on: vm.favFood == f) { vm.favFood = f } } }
                    FieldError(text: vm.err("food"))

                    SectionTitle(text: t("Personality"))
                    FlowLayout { ForEach(PetOptions.tags, id: \.self) { g in Chip(title: t(g), on: vm.tags.contains(g)) { vm.toggle(tag: g) } } }
                    FieldError(text: vm.err("tags"))

                    SectionTitle(text: t("About"))
                    TextField(t("Loves long walks and playing ball"), text: $vm.about, axis: .vertical)
                        .lineLimit(3...6).padding(14).background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 14))
                    FieldError(text: vm.err("about"))

                    if let e = vm.error { Text(e).foregroundStyle(Theme.no).font(.system(size: 14, weight: .semibold)) }
                    if vm.tried && !vm.errors.isEmpty { Text(t("Please fix the fields marked in red.")).foregroundStyle(Theme.no).font(.system(size: 14, weight: .semibold)) }

                    BusyButton(title: t("Start swiping"), kind: .honey, busy: vm.busy) {
                        Task { if await vm.save() { onDone() } }
                    }
                    .padding(.top, 16).accessibilityIdentifier("pet-save")
                }
                .padding(22)
            }
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                if closable { ToolbarItem(placement: .cancellationAction) { Button(t("Cancel")) { dismiss() } } }
            }
            .onChange(of: pick) { item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self) { await vm.setPhoto(data: data) }
                    pick = nil
                }
            }
        }
    }

    private var photo: some View {
        VStack(spacing: 8) {
            PhotosPicker(selection: $pick, matching: .images) {
                PetPhoto(url: vm.photoURL, placeholder: "camera.fill")
                    .frame(width: 200, height: 250)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .overlay { if vm.uploading { ProgressView().scaleEffect(1.4) } }
            }
            .accessibilityIdentifier("pet-photo")
            Text(vm.uploading ? t("Photo uploading…") : t("Tap to add a photo")).font(.system(size: 13)).foregroundStyle(Theme.muted)
            FieldError(text: vm.err("photo"))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 10)
    }
}
