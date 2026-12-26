import Foundation

/// Public settings that ship inside the app. They are public by design:
/// the data is protected by the row level security rules in the database (supabase/*.sql).
/// NEVER put the service_role key here.
enum Config {
    static let supabaseURL = URL(string: "https://qhwozjdlsumlfzdscxyr.supabase.co")!
    /// Publishable (public) key.
    static let supabaseKey = "sb_publishable_YTWJtTLWTv1uxgq-udTd9g_0DzvkDGf"

    /// Cloudinary free plan: unsigned preset limited to images in the "pawmatch" folder.
    static let cloudinaryCloud = "xdzhbz0f"
    static let cloudinaryPreset = "pawmatch_unsigned"

    static var appVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "2.0.0"
    }
}
