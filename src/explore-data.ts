// Real places, clinics and guides for Explore (1.5.1).
// Collected from public sources (clinic websites, Facebook pages, city guides) on 19 Dec 2026.
// Map points are approximate (area level, about 1 km) and only used to sort by distance;
// "Directions" searches Google Maps by name and address, so it finds the exact place.
// Hours and rules change: the app tells people to call before they go.

export type Directory = {
  id: string; name: string; kind: 'clinic' | 'park' | 'cafe' | 'beach';
  area: string; address: string; phone?: string; hours: string; is24?: boolean;
  lat: number; lng: number; note?: string; noteAr?: string; homeVisits?: boolean;
  /** Sample photo for testing (free Unsplash licence), NOT a photo of this place. Replace with the place's own photo before launch. */
  photo?: string;
};

export const CHECKED = '19 Dec 2026';

export const CLINICS: Directory[] = [
  { id: 'venn', kind: 'clinic', name: 'VENN Animal Hospital', area: 'Fifth Settlement', address: '1st District, Life Medical Mall, behind the court, New Cairo',
    phone: '01080000657', hours: 'Open 24 hours', is24: true, lat: 30.014, lng: 31.437,
    note: 'Emergency hospital, surgery, grooming and home visits.', noteAr: 'مستشفى طوارئ، عمليات، جرومينج وزيارات منزلية.' },
  { id: 'drpaws-hydepark', kind: 'clinic', name: 'Dr. Paws Animal Hospital (Hyde Park)', area: 'Fifth Settlement', address: 'Hyde Park, near Gate 3, New Cairo',
    phone: '01117873666', hours: 'Open 24 hours', is24: true, lat: 29.994, lng: 31.43,
    note: 'Emergency, X-ray, ultrasound, lab, boarding. WhatsApp on the same number.', noteAr: 'طوارئ، أشعة، سونار، معمل وفندقة. واتساب على نفس الرقم.' },
  { id: 'intl-vet', kind: 'clinic', name: 'International Vet Hospital & Pet Motel', area: 'Katameya', address: 'Ring Road, El Katameya (between Maadi and Qattameya)',
    phone: '01118211181', hours: '24-hour emergency', is24: true, lat: 29.985, lng: 31.315,
    note: 'Surgery, X-ray, ultrasound, endoscopy, lab, pharmacy, rabies tests, boarding.', noteAr: 'عمليات، أشعة، سونار، مناظير، معمل، صيدلية، تحليل سعار، وفندقة.' },
  { id: 'avc-sheraton', kind: 'clinic', name: 'American Vet Center (Sheraton)', area: 'Heliopolis', address: 'Building 2, Mahmoud Esmat St., Masaken Sheraton',
    phone: '01060300853', hours: 'Open 24 hours', is24: true, lat: 30.101, lng: 31.374,
    note: 'Emergency, pet travel papers, microchips, surgery.', noteAr: 'طوارئ، أوراق سفر الحيوانات، شرائح تعريف، عمليات.' },
  { id: 'avc-zamalek', kind: 'clinic', name: 'American Vet Center (Zamalek)', area: 'Zamalek', address: '30 El Gezira El Wosta St., Zamalek',
    phone: '01110801801', hours: 'Open daily', lat: 30.063, lng: 31.218 },
  { id: 'avc-maadi', kind: 'clinic', name: 'American Vet Center (Maadi)', area: 'Maadi', address: '11C Street 199, Degla, Maadi',
    phone: '01110803803', hours: 'Open daily', lat: 29.958, lng: 31.273 },
  { id: 'avc-zayed', kind: 'clinic', name: 'American Vet Center (Sheikh Zayed)', area: 'Sheikh Zayed', address: 'District 13, 1st Neighbourhood, Street 12',
    phone: '01110802802', hours: 'Open daily', lat: 30.04, lng: 30.985 },
  { id: 'avc-rehab', kind: 'clinic', name: 'American Vet Center (Rehab)', area: 'Rehab', address: 'B60 Eastern Market, El Rehab 2',
    phone: '01118848190', hours: 'Open daily', lat: 30.062, lng: 31.5 },
  { id: 'petcure-maadi', kind: 'clinic', name: 'Pet Cure Veterinary Clinic (Zahraa El Maadi)', area: 'Maadi', address: 'Zahraa El Maadi',
    phone: '01099548480', hours: 'Open 24 hours most days', is24: true, lat: 29.962, lng: 31.3 },
  { id: 'petcure-fifth', kind: 'clinic', name: 'Pet Cure Veterinary Clinic (Fifth Settlement)', area: 'Fifth Settlement', address: 'Fifth Settlement, New Cairo',
    phone: '01090980050', hours: 'Call for hours', lat: 30.02, lng: 31.46, note: 'Also home visits and dog licence papers.', noteAr: 'زيارات منزلية وأوراق ترخيص الكلاب كمان.' },
  { id: 'petcure-madinaty', kind: 'clinic', name: 'Pet Cure Veterinary Clinic (Madinaty)', area: 'Madinaty', address: 'Madinaty',
    phone: '01011396672', hours: 'Call for hours', lat: 30.1, lng: 31.64 },
  { id: 'thevet-madinaty', kind: 'clinic', name: 'The Vet Hospital (Madinaty)', area: 'Madinaty', address: 'Madinaty',
    phone: '01153899290', hours: 'Open 24 hours', is24: true, lat: 30.105, lng: 31.645,
    note: 'Surgery, digital X-ray, lab, boarding, grooming, home visits.', noteAr: 'عمليات، أشعة رقمية، معمل، فندقة، جرومينج وزيارات منزلية.' },
  { id: 'pawm-madinaty', kind: 'clinic', name: 'Paw-M Veterinary Clinic', area: 'Madinaty', address: 'Craft Zone, Madinaty',
    phone: '01210105624', hours: '24/7 emergency', is24: true, lat: 30.093, lng: 31.628 },
  { id: 'scout-nasr', kind: 'clinic', name: 'Scout Vet Clinic', area: 'Nasr City', address: 'Building 847, off El Methaq St., 10th District, Nasr City',
    phone: '01035868300', hours: 'Open 24 hours', is24: true, lat: 30.045, lng: 31.375 },
  { id: 'petpalace', kind: 'clinic', name: 'Pet Palace Veterinary Clinic', area: 'Fifth Settlement', address: 'Marcato Mall, 5th District, beside Qebaa Mosque',
    phone: '01126778883', hours: 'Call for hours', lat: 30.0, lng: 31.47 },
  { id: 'petsy', kind: 'clinic', name: 'Petsy Vet Clinic', area: 'Fifth Settlement', address: 'Street 17, beside Eureka café, behind Seoudi supermarket',
    phone: '01281808459', hours: 'Call for hours', lat: 30.012, lng: 31.447 },
  { id: 'petzone-newcairo', kind: 'clinic', name: 'Pet Zone Clinics (New Cairo)', area: 'Fifth Settlement', address: '259 Street 35, 5th District, behind Ikhnaton School',
    phone: '01211288882', hours: 'Call for hours', lat: 30.005, lng: 31.475 },
  { id: 'petnova', kind: 'clinic', name: 'Petnova Home Vet', area: 'New Cairo', address: 'Home visits: Shorouk, Madinaty, New Cairo, Rehab, Sheikh Zayed',
    phone: '01034710191', hours: 'Home visits — message first', homeVisits: true, lat: 30.03, lng: 31.47 },
];

export const PLACES: Directory[] = [
  // parks and walks
  { id: 'golf-park', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761481/m1ylcbotrunatyhvfdad.jpg', kind: 'park', name: 'Golf Park & Dog Park', area: 'Heliopolis', address: 'Ard El Golf, between Heliopolis and Nasr City',
    hours: 'Closes 10 pm', lat: 30.08, lng: 31.332,
    note: 'Fenced, in two parts; dogs can be off the lead in one part only.', noteAr: 'متسورة وفيها جزئين؛ الكلاب تمشي من غير طوق في جزء واحد بس.' },
  { id: 'wadi-degla', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761482/w4evoqpuzmvb3ifisxh8.jpg', kind: 'park', name: 'Wadi Degla Protectorate', area: 'Maadi', address: 'Wadi Degla, edge of Maadi',
    hours: 'Opens 7 am', lat: 29.958, lng: 31.33,
    note: 'Desert valley about 12 km long. No shade or water inside: bring water, avoid summer middays. Entry fee at the gate.',
    noteAr: 'وادي صحراوي حوالي ١٢ كم. مفيش ضل ولا مية جوه: خد مية معاك وابعد عن الضهرية في الصيف. فيه رسوم دخول.' },
  { id: 'shadow-dog-park', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761483/wukztg9gixij0ig3r3cf.jpg', kind: 'park', name: 'Shadow Dog Park', area: 'Mokattam', address: 'Al Abageyah, Mokattam hills',
    hours: 'Open all hours', lat: 30.023, lng: 31.283, note: 'Dedicated dog park. Reviews are mixed: check it before a long visit.',
    noteAr: 'حديقة مخصوص للكلاب. التقييمات مختلفة: شوفها الأول قبل زيارة طويلة.' },
  { id: 'maadi-road9', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761484/dzv08pfuon9lmspadxjc.jpg', kind: 'park', name: 'Road 9 and the Maadi Corniche', area: 'Maadi', address: 'Road 9 to the Nile Corniche, Maadi',
    hours: 'Best early morning', lat: 29.96, lng: 31.255, note: 'Shady streets and an early-weekend walk along the Nile. Keep dogs on a lead near traffic.',
    noteAr: 'شوارع فيها ضل ومشي الصبح بدري على النيل. خلي الكلب في الطوق جنب العربيات.' },
  // cafés
  { id: 'the-drive', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761485/hyfgbpbfjhciqypspfpj.jpg', kind: 'cafe', name: 'The Drive by Waterway', area: 'New Cairo', address: 'The Waterway, North 90th St., New Cairo',
    hours: 'Open late', lat: 30.026, lng: 31.47, note: 'Open-air food park; most of its restaurants welcome pets.', noteAr: 'مكان مفتوح للأكل؛ أغلب المطاعم فيه بترحب بالحيوانات.' },
  { id: 'puppuccino', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761487/ynju0xwhowsrkopdwdkw.jpg', kind: 'cafe', name: 'Puppuccino', area: 'New Cairo', address: 'East View Mall, New Cairo',
    hours: 'Until 2 am', lat: 30.03, lng: 31.485, note: 'Café built around pets; they relax and play next to you.', noteAr: 'كافيه معمول للحيوانات؛ يلعبوا ويرتاحوا جنبك.' },
  { id: 'ampersand', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761488/xfqsask6j2y5qashgqv9.jpg', kind: 'cafe', name: 'Ampersand Eatery & City Garden', area: 'New Cairo', address: 'Trivium Business Park, North Teseen Rd., New Cairo',
    hours: 'Dogs until 6 pm', lat: 30.03, lng: 31.457, note: 'Covered garden seating.', noteAr: 'قعدة في جنينة مغطاة.' },
  { id: 'dog-cafe', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761489/hoj880iwfybvgintyf4q.jpg', kind: 'cafe', name: 'The Dog Café', area: 'Sheikh Zayed', address: 'Eden Plaza, Sheikh Zayed',
    hours: 'Until midnight', lat: 30.022, lng: 30.99, note: 'Dogs welcome inside and out; cakes baked for dogs.', noteAr: 'الكلاب مرحب بيها جوه وبره؛ فيه كيك معمول للكلاب.' },
  { id: 'granita', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761490/dzi8aweihbdpemlzbzi4.jpg', kind: 'cafe', name: 'Granita', area: 'Zamalek', address: 'Michel Lutfallah St., All Saints\' Cathedral grounds, Zamalek',
    hours: 'Daytime', lat: 30.064, lng: 31.222, note: 'Dogs on the terrace.', noteAr: 'الكلاب في التراس.' },
  { id: 'holm', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761491/catzumxhlygqp5zdjqa6.jpg', kind: 'cafe', name: 'Holm Café', area: 'Zamalek', address: '14 El Sheikh El Marsafy St., Zamalek',
    phone: '01021100462', hours: 'Daytime', lat: 30.061, lng: 31.217, note: 'Dogs on the terrace.', noteAr: 'الكلاب في التراس.' },
  { id: 'cake-cafe', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761493/rctdrnl9vkst15wouced.jpg', kind: 'cafe', name: 'Cake Café', area: 'Zamalek', address: 'El Sheikh El Marsafy St., Zamalek',
    phone: '01025908800', hours: 'Daytime', lat: 30.061, lng: 31.218, note: 'Outdoor tables. Branches in New Cairo too.', noteAr: 'ترابيزات بره. ليه فروع في التجمع كمان.' },
  { id: 'frank-co', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761494/ndjwyf28p3d8kqwhejzd.jpg', kind: 'cafe', name: 'Frank & Co', area: 'Maadi', address: 'Road 18, Maadi',
    hours: 'Book ahead', lat: 29.958, lng: 31.256, note: 'Dogs sit with you at the table.', noteAr: 'الكلب يقعد جنبك على الترابيزة.' },
  { id: 'il-mulino', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761495/wtfqpnkvb03fulpo28wi.jpg', kind: 'cafe', name: 'Il Mulino', area: 'Heliopolis', address: 'El Horeya St., Almaza, Heliopolis',
    hours: 'Kitchen until midnight', lat: 30.09, lng: 31.343, note: 'Shaded outdoor area.', noteAr: 'قعدة بره فيها ضل.' },
  // beaches (North Coast resorts: for owners and their guests)
  { id: 'hacienda-white', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761464/jxqrdeesbtw91iiw4h5y.jpg', kind: 'beach', name: 'Hacienda White', area: 'North Coast', address: 'Sidi Abdel Rahman, New Fuka road',
    hours: 'Summer season', lat: 30.94, lng: 28.73, note: 'Large open areas where pets are welcome.', noteAr: 'مساحات مفتوحة كبيرة والحيوانات مرحب بيها.' },
  { id: 'hacienda-red', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761498/ymseg1m1zvjffamac633.jpg', kind: 'beach', name: 'Hacienda Red', area: 'North Coast', address: 'Km 139, Alexandria–Matrouh road',
    hours: 'Summer season', lat: 30.92, lng: 28.86 },
  { id: 'telal', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761499/rmqhlxk1jkmb63gh6aa3.jpg', kind: 'beach', name: 'Telal North Coast', area: 'North Coast', address: 'Km 142, Alexandria–Matrouh road',
    hours: 'Summer season', lat: 30.93, lng: 28.84 },
  { id: 'lavista-cascada', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761465/smsvakmpqdcakpxdstig.jpg', kind: 'beach', name: 'La Vista Cascada', area: 'North Coast', address: 'Km 130, Alexandria–Matrouh road, El Alamein',
    hours: 'Summer season', lat: 30.89, lng: 28.95 },
  { id: 'mv-ras-el-hekma', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761500/sxtb8a3rtfbuwysk6a6m.jpg', kind: 'beach', name: 'Mountain View Ras El Hekma', area: 'North Coast', address: 'Ras El Hekma',
    hours: 'Pets allowed in summer', lat: 31.12, lng: 27.85 },
];

export const PLACE_RULES = {
  beach: ['Beach resorts are for owners and their guests. Ask the resort about pets before you go.',
    'Most public beaches in Ain Sokhna do not allow dogs.'],
  all: ['Hours and pet rules change. Call or check their page before you go.'],
};

// ---------- weekly photo contest ----------
export const CONTEST_THEMES: [string, string][] = [
  ['Cutest sleeping pet', 'أجمل نومة'],
  ['Funniest face', 'أضحك وش'],
  ['Best friends (two pets)', 'أحسن صحاب (حيوانين مع بعض)'],
  ['Bath time', 'وقت الشاور'],
  ['Zoomies: pet in action', 'لحظة جري ولعب'],
  ['Best costume', 'أحلى لبس'],
  ['Window watcher', 'قاعد في الشباك'],
  ['Tongue out', 'لسانه بره'],
];
/** Same week number as the server (Cairo, ISO weeks). */
export function cairoWeek(ms = Date.now()) {
  const d = new Date(ms + 2 * 3600_000); // Cairo is UTC+2 in winter (close enough for a theme name)
  const day = (d.getUTCDay() + 6) % 7;
  const th = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate() - day + 3));
  const y = th.getUTCFullYear();
  const w = 1 + Math.round(((th.getTime() - Date.UTC(y, 0, 4)) / 86400000 - 3 + ((new Date(Date.UTC(y, 0, 4)).getUTCDay() + 6) % 7)) / 7);
  return y * 100 + w;
}
export const contestTheme = (week = cairoWeek(), ar = false) => CONTEST_THEMES[week % CONTEST_THEMES.length][ar ? 1 : 0];
