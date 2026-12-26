import Foundation

@MainActor
final class AuthViewModel: ObservableObject {
    enum Mode { case welcome, choose, signIn, signUp, signUpProvider }

    @Published var mode: Mode = .welcome
    @Published var email = ""
    @Published var password = ""
    @Published var name = ""
    @Published private(set) var busy = false
    @Published private(set) var error: String?
    @Published var tried = false

    var emailError: String? { tried ? Validation.email(email) : nil }
    var isSignUp: Bool { mode == .signUp || mode == .signUpProvider }
    var passwordError: String? { tried && isSignUp ? Validation.password(password) : nil }
    var nameError: String? { tried && mode == .signUpProvider && name.trimmingCharacters(in: .whitespaces).count < 2 ? t("Enter your name") : nil }

    private let auth: AuthRepository
    init(auth: AuthRepository = AppEnvironment.shared.auth) { self.auth = auth }

    func open(_ m: Mode) { mode = m; error = nil; tried = false }

    /// Signs in or creates the account. The session store notices and moves on.
    func submit() async {
        tried = true
        guard Validation.email(email) == nil, mode == .signIn || Validation.password(password) == nil, !password.isEmpty, nameError == nil else { return }
        busy = true
        defer { busy = false }
        do {
            if mode == .signUpProvider {
                // Saved first: the account may need its email confirmed before the first sign-in.
                PendingSignup(name: String(name.trimmingCharacters(in: .whitespaces).prefix(60)), email: email.trimmingCharacters(in: .whitespaces)).save()
            }
            if isSignUp { try await auth.signUp(email: email, password: password) }
            else { try await auth.signIn(email: email, password: password) }
            error = nil
        } catch {
            let m = String(describing: error).lowercased()
            if m.contains("invalid") && mode == .signIn { self.error = t("Wrong email or password.") }
            else if m.contains("already") { self.error = t("This email already has an account. Sign in instead.") }
            else { self.error = t("Something went wrong. Please try again.") }
        }
    }
}
