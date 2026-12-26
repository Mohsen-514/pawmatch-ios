import SwiftUI

struct AuthView: View {
    @StateObject private var vm = AuthViewModel()
    @EnvironmentObject private var lang: L10n

    var body: some View {
        switch vm.mode {
        case .welcome: welcome
        case .signIn, .signUp: form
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
            Button(t("Create account")) { vm.open(.signUp) }.buttonStyle(.pm()).accessibilityIdentifier("create-account")
            Button(t("I already have an account")) { vm.open(.signIn) }.buttonStyle(.pm(.ghost)).padding(.top, 4)
            LanguagePicker().frame(maxWidth: .infinity).padding(.top, 8)
        }
        .padding(24)
        .background(Theme.honey.ignoresSafeArea())
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Button { vm.open(.welcome) } label: { Image(systemName: "chevron.backward").font(.system(size: 20, weight: .semibold)) }
                    .frame(width: 44, height: 44)
                Text(vm.mode == .signIn ? t("Welcome back") : t("Create account")).font(.system(size: 32, weight: .heavy))
                Text(vm.mode == .signIn ? t("Sign in to see your matches.") : t("It takes a minute. Then add your pet."))
                    .foregroundStyle(Theme.muted).padding(.bottom, 14)
                Text(t("Email")).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.muted)
                PMField(placeholder: "you@email.com", text: $vm.email, keyboard: .emailAddress).accessibilityIdentifier("email")
                FieldError(text: vm.emailError)
                Text(t("Password")).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.muted).padding(.top, 8)
                PMField(placeholder: t("Your password"), text: $vm.password, secure: true).accessibilityIdentifier("password")
                FieldError(text: vm.passwordError)
                if let e = vm.error { Text(e).foregroundStyle(Theme.no).font(.system(size: 14, weight: .semibold)).padding(.top, 6) }
                BusyButton(title: vm.mode == .signIn ? t("Sign in") : t("Create account"), busy: vm.busy) { Task { await vm.submit() } }
                    .padding(.top, 18).accessibilityIdentifier("auth-submit")
                Text(t("By continuing you agree to be kind to every pet and human you meet."))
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
