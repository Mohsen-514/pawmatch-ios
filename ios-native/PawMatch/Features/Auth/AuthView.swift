import SwiftUI

struct AuthView: View {
    @StateObject private var vm = AuthViewModel()
    @EnvironmentObject private var lang: L10n

    var body: some View {
        switch vm.mode {
        case .welcome: welcome
        case .choose: choose
        case .signIn, .signUp, .signUpProvider: form
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "pawprint.circle.fill").font(.system(size: 30))
                Text("PawMatch").font(.system(size: 22, weight: .heavy))
            }
            .padding(.top, 20)
            Spacer()
            Image(systemName: "pawprint.fill").font(.system(size: 120)).foregroundStyle(Theme.ink.opacity(0.85))
                .frame(maxWidth: .infinity).padding(.vertical, 30)
            Spacer()
            Text(t("Find your pet's people.")).font(.system(size: 40, weight: .heavy))
            Text(t("Playdates, friends and perfect matches, plus trusted care nearby."))
                .font(.system(size: 17)).padding(.top, 10).padding(.bottom, 24)
            Button(t("Create account")) { vm.open(.choose) }.buttonStyle(.pm()).accessibilityIdentifier("create-account")
            Button(t("I already have an account")) { vm.open(.signIn) }.buttonStyle(.pm(.ghost)).padding(.top, 4)
            LanguagePicker().frame(maxWidth: .infinity).padding(.top, 8)
        }
        .padding(24)
        .background(Theme.honey.ignoresSafeArea())
    }

    /// 1.6.2: pet owners and service providers take different paths.
    private var choose: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Button { vm.open(.welcome) } label: { Image(systemName: "chevron.backward").font(.system(size: 20, weight: .semibold)) }
                        .frame(width: 44, height: 44)
                    Spacer()
                    Image(systemName: "pawprint.circle.fill").font(.system(size: 26))
                    Text("PawMatch").font(.system(size: 20, weight: .heavy))
                }
                Text(t("Welcome! What brings you here?")).font(.system(size: 30, weight: .heavy)).padding(.top, 24)
                Text(t("Pick what fits you. You can add the other later.")).font(.system(size: 16)).foregroundStyle(Theme.muted).padding(.top, 6)
                choice(icon: "heart", title: t("I have a pet"), text: t("Find friends and playdates for my pet, and book services."), strong: false) { vm.open(.signUp) }
                    .accessibilityIdentifier("choose-owner")
                choice(icon: "storefront", title: t("I have a business or service"), text: t("Vet clinic, grooming, shop, walking, training or boarding."), strong: true) { vm.open(.signUpProvider) }
                    .accessibilityIdentifier("choose-provider")
                Label(t("Service providers do not need to add a pet."), systemImage: "checkmark")
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(Color(hex: 0x1D6B45))
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(Color(hex: 0xEEF7EF)).clipShape(RoundedRectangle(cornerRadius: 14))
                    .padding(.top, 18)
                Button { vm.open(.signIn) } label: {
                    (Text(t("Have an account?") + " ").foregroundColor(Theme.muted) + Text(t("Sign in")).bold().underline())
                }
                .buttonStyle(.plain).frame(maxWidth: .infinity).padding(.top, 30)
            }
            .padding(22)
        }
    }

    private func choice(icon: String, title: String, text: String, strong: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 26)).frame(width: 56, height: 56)
                    .background(strong ? Theme.honey : Theme.honeySoft).clipShape(RoundedRectangle(cornerRadius: 18))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 18, weight: .heavy))
                    Text(text).font(.system(size: 14)).foregroundStyle(Theme.muted).multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.forward").foregroundStyle(strong ? Theme.ink : Theme.muted)
            }
            .padding(18).background(strong ? Theme.honeySoft : Color.white)
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(strong ? Theme.ink : Theme.line, lineWidth: 2))
            .clipShape(RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain).padding(.top, 14)
    }

    private var form: some View {
        let provider = vm.mode == .signUpProvider
        return ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Button { vm.open(vm.mode == .signIn ? .welcome : .choose) } label: { Image(systemName: "chevron.backward").font(.system(size: 20, weight: .semibold)) }
                        .frame(width: 44, height: 44)
                    Spacer()
                    if provider { Text(t("Step {n} of {total}", ["n": "1", "total": "2"])).font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.muted) }
                }
                if provider {
                    HStack(spacing: 6) {
                        Capsule().fill(Theme.honey).frame(height: 6)
                        Capsule().fill(Theme.line).frame(height: 6)
                    }
                }
                Text(provider ? t("Create an account for your business") : vm.mode == .signIn ? t("Welcome back") : t("Create account"))
                    .font(.system(size: 30, weight: .heavy))
                Text(provider ? t("Just email and password. No pet and no card.") : vm.mode == .signIn ? t("Sign in to see your matches.") : t("It takes a minute. Then add your pet."))
                    .foregroundStyle(Theme.muted).padding(.bottom, 14)
                if provider {
                    Text(t("Your name")).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.muted)
                    PMField(placeholder: t("e.g. Ahmed Mahmoud"), text: $vm.name).accessibilityIdentifier("provider-name")
                    FieldError(text: vm.nameError)
                }
                Text(t("Email")).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.muted)
                PMField(placeholder: "you@email.com", text: $vm.email, keyboard: .emailAddress).accessibilityIdentifier("email")
                FieldError(text: vm.emailError)
                Text(t("Password")).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.muted).padding(.top, 8)
                PMField(placeholder: t("Your password"), text: $vm.password, secure: true).accessibilityIdentifier("password")
                FieldError(text: vm.passwordError)
                if let e = vm.error { Text(e).foregroundStyle(Theme.no).font(.system(size: 14, weight: .semibold)).padding(.top, 6) }
                if provider {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(["Your listing in Explore is free for 2 months.", "Change your hours and prices any time.", "A \"Verified\" badge after we check your papers."], id: \.self) { x in
                            Label(t(x), systemImage: "checkmark").font(.system(size: 14))
                        }
                    }
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Theme.honeySoft).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.top, 8)
                }
                BusyButton(title: provider ? t("Continue to business details") : vm.mode == .signIn ? t("Sign in") : t("Create account"),
                           kind: provider ? .honey : .ink, busy: vm.busy) { Task { await vm.submit() } }
                    .padding(.top, 18).accessibilityIdentifier("auth-submit")
                Text(provider ? t("By signing up you agree to the rules for service providers: no selling or breeding animals.") : t("By continuing you agree to be kind to every pet and human you meet."))
                    .font(.system(size: 13)).foregroundStyle(Theme.muted).multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.top, 10)
            }
            .padding(24)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

/// English / العربية switch, used on the welcome page and in Profile.
struct LanguagePicker: View {
    @EnvironmentObject private var lang: L10n
    var body: some View {
        HStack(spacing: 6) {
            ForEach(L10n.Language.allCases) { l in
                Chip(title: l.title, on: lang.language == l) { lang.language = l }
            }
        }
    }
}
