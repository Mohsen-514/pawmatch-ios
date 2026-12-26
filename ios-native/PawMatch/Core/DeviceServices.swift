import CoreLocation
import Foundation
import UIKit
import UserNotifications

/// Asks for the phone's location once (for this visit only, never saved for Explore).
@MainActor
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = LocationService()
    private let manager = CLLocationManager()
    private var waiting: CheckedContinuation<CLLocationCoordinate2D?, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    /// nil when location is off or refused.
    func current() async -> CLLocationCoordinate2D? {
        if waiting != nil { return nil }
        return await withCheckedContinuation { c in
            waiting = c
            switch manager.authorizationStatus {
            case .notDetermined: manager.requestWhenInUseAuthorization()
            case .authorizedAlways, .authorizedWhenInUse: manager.requestLocation()
            default: finish(nil)
            }
        }
    }

    private func finish(_ value: CLLocationCoordinate2D?) {
        waiting?.resume(returning: value)
        waiting = nil
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            guard self.waiting != nil else { return }
            switch manager.authorizationStatus {
            case .authorizedAlways, .authorizedWhenInUse: manager.requestLocation()
            case .notDetermined: break
            default: self.finish(nil)
            }
        }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let c = locations.last?.coordinate
        Task { @MainActor in self.finish(c) }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.finish(nil) }
    }

    /// PawMatch works in Egypt for now.
    static func inEgypt(_ c: CLLocationCoordinate2D) -> Bool {
        c.latitude >= 22 && c.latitude <= 31.8 && c.longitude >= 24.6 && c.longitude <= 36.95
    }
}

/// Appointment reminders, scheduled on the phone (free, no server): the evening before at 8 pm and 2 hours before.
enum Reminders {
    static func schedule(bookingId: String, providerName: String, petName: String, time: String, startsAt: Double) async -> Int {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return 0 }
        let start = Date(timeIntervalSince1970: startsAt / 1000)
        var evening = Calendar.current.date(byAdding: .day, value: -1, to: start) ?? start
        evening = Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: evening) ?? evening
        let items: [(Date, String)] = [
            (evening, t("Tomorrow at {time}: {pet} at {place}.", ["time": time, "pet": petName, "place": providerName])),
            (start.addingTimeInterval(-2 * 3600), t("In 2 hours: {pet} at {place} ({time}).", ["time": time, "pet": petName, "place": providerName])),
        ].filter { $0.0 > Date().addingTimeInterval(60) }
        var n = 0
        for (i, item) in items.enumerated() {
            let content = UNMutableNotificationContent()
            content.title = t("Appointment reminder")
            content.body = item.1
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.0)
            let request = UNNotificationRequest(identifier: "booking-\(bookingId)-\(i)", content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
            if (try? await center.add(request)) != nil { n += 1 }
        }
        return n
    }

    static func cancel(bookingId: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: (0..<2).map { "booking-\(bookingId)-\($0)" })
    }
}

/// Calls, WhatsApp, maps and web links.
enum Links {
    static func open(_ s: String) {
        guard let url = URL(string: s) else { return }
        UIApplication.shared.open(url)
    }
    static func call(_ phone: String?) { if let phone { open("tel:\(phone)") } }
    /// Egyptian mobile numbers (01…) open WhatsApp with a short hello.
    static func whatsApp(_ phone: String) {
        let intl = "20" + String(phone.drop(while: { $0 == "0" }))
        let text = t("Hello, I found you on PawMatch").addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        open("https://wa.me/\(intl)?text=\(text)")
    }
    static func maps(query: String) {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        open("https://www.google.com/maps/search/?api=1&query=\(q)")
    }
    static func share(_ text: String) {
        let vc = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        scene?.windows.first { $0.isKeyWindow }?.rootViewController?.present(vc, animated: true)
    }
}

extension Format {
    /// Short time like the other app: today → clock, this week → weekday, else day and month.
    static func short(_ ms: Double) -> String {
        let d = Date(timeIntervalSince1970: ms / 1000)
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.shared.isRTL ? "ar_EG" : "en_GB")
        if Calendar.current.isDateInToday(d) { f.dateFormat = "h:mm a" }
        else if Date().timeIntervalSince(d) < 7 * 86400 { f.dateFormat = "EEE" }
        else { f.dateFormat = "d MMM" }
        return f.string(from: d)
    }

    static func km(_ origin: (Double?, Double?)?, _ lat: Double?, _ lng: Double?) -> Double? {
        guard let origin else { return nil }
        return km(from: origin, to: (lat, lng))
    }
}
