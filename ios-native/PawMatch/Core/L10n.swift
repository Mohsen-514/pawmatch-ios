import Foundation
import SwiftUI

/// English / Arabic. Keys are the English text; Arabic comes from Resources/ar.json
/// (the same texts as the other PawMatch app). A text missing in Arabic shows in English.
/// Switching the language changes the app at once (layout turns right-to-left), no restart.
final class L10n: ObservableObject {
    static let shared = L10n()

    enum Language: String, CaseIterable, Identifiable {
        case english = "en", arabic = "ar"
        var id: String { rawValue }
        var title: String { self == .english ? "English" : "العربية" }
    }

    @Published var language: Language {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: Self.key) }
    }
    var isRTL: Bool { language == .arabic }
    var code: String { language.rawValue }

    private static let key = "pawmatch.lang"
    private let arabic: [String: String]

    init(bundle: Bundle = .main, defaults: UserDefaults = .standard) {
        if let url = bundle.url(forResource: "ar", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let dict = try? JSONDecoder().decode([String: String].self, from: data) {
            arabic = dict.merging(L10n.extraArabic) { a, _ in a }
        } else {
            arabic = L10n.extraArabic
        }
        let saved = defaults.string(forKey: Self.key) ?? Locale.preferredLanguages.first.map { $0.hasPrefix("ar") ? "ar" : "en" } ?? "en"
        language = Language(rawValue: saved) ?? .english
    }

    /// Text for the current language. `{name}` style holes are filled from `vars`.
    func t(_ english: String, _ vars: [String: String] = [:]) -> String {
        var s = language == .arabic ? (arabic[english] ?? english) : english
        for (k, v) in vars { s = s.replacingOccurrences(of: "{\(k)}", with: v) }
        return s
    }

    /// Texts used only by the Swift app.
    static let extraArabic: [String: String] = [
        "Email": "الإيميل",
        "Password": "الباسورد",
        "At least 8 characters": "٨ حروف على الأقل",
        "Enter a valid email": "اكتب إيميل صحيح",
        "Create your pet's profile": "اعمل بروفايل حيوانك",
        "Pet name": "اسم الحيوان",
        "Weight (kg)": "الوزن (كجم)",
        "Age (years)": "السن (سنين)",
        "Your name": "اسمك",
        "Tap to add a photo": "دوس عشان تضيف صورة",
        "Photo uploading…": "الصورة بتترفع…",
        "Something went wrong. Please try again.": "حصلت مشكلة. جرّب تاني.",
        "No more pets for now": "مفيش حيوانات تانية دلوقتي",
        "Show pets I passed again": "رجّع الحيوانات اللي عديتها",
        "Write a message…": "اكتب رسالة…",
        "Gold shows who liked you": "Gold بيوريك مين عمل لايك",
        "About": "عن",
        "Golden Retriever": "جولدن ريتريفر",
        "Guinea pig": "خنزير غينيا",
        "It takes a minute. Then add your pet.": "هياخد دقيقة. وبعدين ضيف حيوانك.",
        "Loves long walks and playing ball": "بيحب المشي الطويل ولعب الكورة",
        "Not sent. This chat may be closed or your internet is off.": "متبعتتش. ممكن المحادثة اتقفلت أو النت فاصل.",
        "OK": "تمام",
        "Photo not uploaded. Check your internet and try again.": "الصورة مترفعتش. اتأكد من النت وجرّب تاني.",
        "Say hi!": "قول أهلًا!",
        "This email already has an account. Sign in instead.": "الإيميل ده عليه حساب. ادخل بيه بدل كده.",
        "Too short": "قصير زيادة",
        "Use letters": "استخدم حروف",
        "What kind of pet?": "نوع الحيوان إيه؟",
        "Wrong email or password.": "الإيميل أو الباسورد غلط.",
        "You can chat now in Chats.": "تقدر تتكلم دلوقتي من المحادثات.",
        "{a} and {b} like each other.": "{a} و{b} معجبين ببعض.",
        "{n} pets like you": "{n} حيوانات معجبين بيك",
        "Be the first to share.": "خليك أول واحد ينشر.",
        "Book": "احجز",
        "Book a groomer, walker or trainer from Explore.": "احجز جرومر أو حد يمشّي حيوانك أو مدرب من استكشف.",
        "Booked": "تم الحجز",
        "Cancel booking": "إلغاء الحجز",
        "Cancel this booking?": "تلغي الحجز ده؟",
        "Close": "إغلاق",
        "Dates, area and budget": "المواعيد والمنطقة والميزانية",
        "Day": "اليوم",
        "Demo booking. No payment taken.": "حجز تجريبي. مفيش دفع.",
        "Details": "التفاصيل",
        "Filter by breed": "فلتر بالسلالة",
        "Free adoption only. No price.": "تبني مجاني بس. من غير سعر.",
        "I'm going": "أنا رايح",
        "Lost near you": "تايه قريب منك",
        "Mark as open": "رجّعه مفتوح",
        "My bookings": "حجوزاتي",
        "No bookings yet": "مفيش حجوزات لسه",
        "No comments yet.": "مفيش تعليقات لسه.",
        "No one has said they're going yet.": "محدش قال إنه رايح لسه.",
        "No posts yet": "مفيش بوستات لسه",
        "Not found": "مش موجود",
        "Only counts are shown. No names.": "بيظهر العدد بس. من غير أسماء.",
        "Past": "اللي فات",
        "Pet": "الحيوان",
        "Photo added": "الصورة اتضافت",
        "Sample provider": "مقدم خدمة تجريبي",
        "Text": "النص",
        "This week's photo contest": "مسابقة صور الأسبوع ده",
        "Turn on notifications to get a reminder.": "شغّل الإشعارات علشان يوصلك تذكير.",
        "Uploading…": "بيرفع…",
        "We'll remind you before.": "هنفكرك قبلها.",
        "Website or page": "الموقع أو الصفحة",
        "What was it like?": "كانت التجربة عاملة إزاي؟",
        "Where and when you last saw them": "آخر مرة شفته فين وإمتى",
        "Who's going today": "مين رايح النهارده",
        "Write a comment": "اكتب تعليق",
        "You're going at {time}": "إنت رايح الساعة {time}",
        "edited": "متعدل",
        "{n} pets going today": "{n} حيوانات رايحين النهارده",
        "About your business": "عن نشاطك",
        "Address": "العنوان",
        "Area for \"near you\"": "منطقتك لـ \"قريب منك\"",
        "Area saved": "المنطقة اتحفظت",
        "Business name": "اسم النشاط",
        "Facebook, Instagram or website": "فيسبوك أو إنستجرام أو موقع",
        "Match queue": "ماتشات جديدة",
        "No phone numbers or links": "من غير أرقام تليفون أو لينكات",
        "Not set": "مش متحددة",
        "Only an approximate area is saved, never your address.": "بنحفظ منطقة تقريبية بس، مش عنوانك أبدًا.",
        "Opening hours": "مواعيد العمل",
        "Phone or WhatsApp": "تليفون أو واتساب",
        "Prices from (EGP)": "الأسعار تبدأ من (جنيه)",
        "Prompts": "أسئلة البروفايل",
        "Type": "النوع",
        "Choose a prompt": "اختار سؤال",
        "Your answer": "إجابتك",
    ]
}

/// Short helper used everywhere in views: `t("Save")`.
func t(_ english: String, _ vars: [String: String] = [:]) -> String { L10n.shared.t(english, vars) }
