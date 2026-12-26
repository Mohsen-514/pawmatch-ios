import Foundation

@MainActor
final class AuthViewModel: ObservableObject {
    enum Mode { case welcome, signIn, signUp }

    @Published var mode: Mode = .welcome
    @Published var email = ""
    @Published var password = ""
    @Published private(set) var busy = false
    @Published private(set) var error: String?
    @Published var tried = false

    var emailError: String? { tried ? Validation.email(email) : nil }
    var passwordError: String? { tried && mode == .signUp ? Validation.password(password) : nil }

    private let auth: AuthRepository
    init(auth: AuthRepository = AppEnvironment.shared.auth) { self.auth = auth }

    func open(_ m: Mode) { mode = m; error = nil; tried = false }

    /// Signs in or creates the account. The session store notices and moves on.
    func submit() async {
        tried = true
        guard Validation.email(email) == nil, mode == .signIn || Validation.password(password) == nil, !password.isEmpty else { return }
        busy = true
        defer { busy = false }
        do {
            if mode == .signUp { try await auth.signUp(email: email, password: password) }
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
