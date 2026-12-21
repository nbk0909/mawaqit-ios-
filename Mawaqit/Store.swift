import Foundation
import SwiftUI
import CoreLocation
import UserNotifications

struct Area: Identifiable { let id: String; let ar: String; let en: String; let lat: Double; let lng: Double }

let AREAS: [Area] = [
    Area(id: "kw", ar: "مدينة الكويت وضواحيها", en: "Kuwait City & suburbs", lat: 29.3759, lng: 47.9774),
    Area(id: "hw", ar: "حولي", en: "Hawalli", lat: 29.3326, lng: 48.0288),
    Area(id: "fr", ar: "الفروانية", en: "Farwaniya", lat: 29.2775, lng: 47.9586),
    Area(id: "mk", ar: "مبارك الكبير", en: "Mubarak Al-Kabeer", lat: 29.1880, lng: 48.0700),
    Area(id: "ah", ar: "الأحمدي", en: "Ahmadi", lat: 29.0769, lng: 48.0838),
    Area(id: "jh", ar: "الجهراء", en: "Jahra", lat: 29.3375, lng: 47.6581),
]

struct GPSPoint: Codable { var lat: Double; var lng: Double; var tz: Double }

struct TasbihState: Codable { var free = 0; var target = 33; var z = 0 }
struct SajdaState: Codable { var total = 0; var day = ""; var today = 0 }
struct QadaState: Codable { var fajr = 0, dhuhr = 0, asr = 0, maghrib = 0, isha = 0, fast = 0 }
struct KhatmaState: Codable { var done: [Int] = []; var count = 0 }

struct SettingsData: Codable {
    var area = "kw"
    var gps: GPSPoint? = nil
    var fajrAngle: Double = 18
    var fajrFadAngle: Double = 6
    var maghribFadAngle: Double = 15
    var maghribMode = "min"
    var maghribMin: Double = 15
    var maghribAngle: Double = 4
    var fajrDelay: Double = 14
    var fajrMode = "angle"
    var fajrPrayerAngle: Double = 15
    var dhuhrDelay: Double = 2
    var maghribDelay: Double = 0
    var hijriAdj = -1
    var h24 = false
    var alert = false
    var alertSunrise = false
    var theme = "light"
    var lang = "ar"
    var zoom: Double = 1
    var shortcuts = ["quran", "duas", "qibla", "zahra", "sabah", "rizq"]
    var fatiha: [String] = []
    var nearDismiss = ""
    // حالات الصفحات
    var tasbih = TasbihState()
    var sajda = SajdaState()
    var qada = QadaState()
    var khatma = KhatmaState()
    var lastSurah = 0
    var readerScale: Double = 1

    init() {}

    // قراءة متسامحة: أي مفتاح ناقص يأخذ القيمة الافتراضية
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = SettingsData()
        func v<T: Decodable>(_ k: CodingKeys, _ def: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? def }
        area = v(.area, d.area); gps = try? c.decodeIfPresent(GPSPoint.self, forKey: .gps)
        fajrAngle = v(.fajrAngle, d.fajrAngle); fajrFadAngle = v(.fajrFadAngle, d.fajrFadAngle)
        maghribFadAngle = v(.maghribFadAngle, d.maghribFadAngle); maghribMode = v(.maghribMode, d.maghribMode)
        maghribMin = v(.maghribMin, d.maghribMin); maghribAngle = v(.maghribAngle, d.maghribAngle)
        fajrMode = v(.fajrMode, d.fajrMode); fajrPrayerAngle = v(.fajrPrayerAngle, d.fajrPrayerAngle)
        fajrDelay = v(.fajrDelay, d.fajrDelay); dhuhrDelay = v(.dhuhrDelay, d.dhuhrDelay); maghribDelay = v(.maghribDelay, d.maghribDelay)
        hijriAdj = v(.hijriAdj, d.hijriAdj); h24 = v(.h24, d.h24); alert = v(.alert, d.alert); alertSunrise = v(.alertSunrise, d.alertSunrise)
        theme = v(.theme, d.theme); lang = v(.lang, d.lang); zoom = v(.zoom, d.zoom)
        shortcuts = v(.shortcuts, d.shortcuts); fatiha = v(.fatiha, d.fatiha); nearDismiss = v(.nearDismiss, d.nearDismiss)
        tasbih = v(.tasbih, d.tasbih); sajda = v(.sajda, d.sajda); qada = v(.qada, d.qada); khatma = v(.khatma, d.khatma)
        lastSurah = v(.lastSurah, d.lastSurah); readerScale = v(.readerScale, d.readerScale)
    }
}

final class AppStore: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var s: SettingsData { didSet { save() } }
    @Published var nearArea: Area? = nil
    @Published var heading: Double? = nil
    @Published var toast: String? = nil

    private let lm = CLLocationManager()
    private var wantGPS = false

    override init() {
        if let data = UserDefaults.standard.data(forKey: "mw_settings"),
           let v = try? JSONDecoder().decode(SettingsData.self, from: data) {
            s = v
        } else {
            s = SettingsData()
        }
        super.init()
        lm.delegate = self
        lm.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func save() {
        if let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey: "mw_settings") }
    }

    var en: Bool { s.lang == "en" }
    var isDark: Bool { s.theme == "dark" }
    var p: Palette { isDark ? .dark : .light }

    func t(_ ar: String, _ en: String) -> String { self.en ? en : ar }

    func loc() -> Loc {
        if s.area == "gps", let g = s.gps { return Loc(lat: g.lat, lng: g.lng, tz: g.tz, name: t("موقعي الحالي", "My location")) }
        let a = AREAS.first { $0.id == s.area } ?? AREAS[0]
        return Loc(lat: a.lat, lng: a.lng, tz: 3, name: en ? a.en : a.ar)
    }

    func times(_ k: Double) -> DayTimes {
        let f = fromKey(k)
        return Sun.dayTimes(f.y, f.m, f.d, loc(), s)
    }

    func fmt(_ m: Double) -> TimeText { fmtTime(m, h24: s.h24, en: en) }

    func hijriStr(_ k: Double) -> String {
        let h = hijriParts(k, adj: s.hijriAdj)
        return en ? "\(h.d) \(HMON_EN[h.m - 1]) \(h.y) AH" : "\(h.d) \(HMON[h.m - 1]) \(h.y)"
    }

    /// بعد منتصف الليل الشرعي نعرض الغد
    func autoDateKey() -> Double {
        let L = loc(), n = nowLoc(L)
        let tk = dkey(n.y, n.m, n.d)
        let t = Sun.dayTimes(n.y, n.m, n.d, L, s)
        return n.min >= t.midnight ? tk + DAY_MS : tk
    }

    struct Next { var id: String; var min: Double; var abs: Double; var key: Double }

    func nextPrayer() -> Next {
        let L = loc(), n = nowLoc(L)
        let tk = dkey(n.y, n.m, n.d)
        for i in 0..<3 {
            let k = tk + Double(i) * DAY_MS
            let f = fromKey(k)
            let t = Sun.dayTimes(f.y, f.m, f.d, L, s)
            for (id, min) in [("fajr", t.pFajr), ("dhuhr", t.pDhuhr), ("maghrib", t.pMaghrib)] {
                let abs = k - L.tz * 3_600_000 + min * 60_000
                if abs > n.ms { return Next(id: id, min: min, abs: abs, key: k) }
            }
        }
        return Next(id: "fajr", min: 0, abs: n.ms, key: tk)
    }

    func showToast(_ msg: String) {
        toast = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in
            if self?.toast == msg { self?.toast = nil }
        }
    }

    // ===================== الموقع =====================
    func locate(useGPS: Bool) {
        wantGPS = useGPS
        let st = lm.authorizationStatus
        if st == .notDetermined { lm.requestWhenInUseAuthorization(); return }
        if st == .denied || st == .restricted {
            if useGPS { showToast("لم يُسمح بتحديد الموقع. فعّله من الإعدادات") }
            return
        }
        lm.requestLocation()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let st = manager.authorizationStatus
        if st == .authorizedWhenInUse || st == .authorizedAlways {
            UserDefaults.standard.set(true, forKey: "mw_geoOk")
            manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        DispatchQueue.main.async {
            if self.wantGPS {
                self.wantGPS = false
                self.s.gps = GPSPoint(lat: c.latitude, lng: c.longitude, tz: Double(TimeZone.current.secondsFromGMT()) / 3600)
                self.s.area = "gps"
                self.showToast("تم اعتماد موقعك الحالي")
                self.rescheduleNotifications()
                return
            }
            var best: Area? = nil
            var bd = 1e9
            for a in AREAS {
                let d = hypot(a.lat - c.latitude, (a.lng - c.longitude) * cos(c.latitude * D2R))
                if d < bd { bd = d; best = a }
            }
            if let b = best, bd < 0.35, b.id != self.s.area, self.s.nearDismiss != b.id { self.nearArea = b }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if wantGPS { DispatchQueue.main.async { self.showToast("تعذر تحديد الموقع") } }
        wantGPS = false
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let h = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        DispatchQueue.main.async { self.heading = h }
    }

    func startHeading() {
        if CLLocationManager.headingAvailable() { lm.startUpdatingHeading() }
    }
    func stopHeading() { lm.stopUpdatingHeading() }

    // ===================== تنبيهات الأذان =====================
    func setAlert(_ on: Bool) {
        if on {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
                DispatchQueue.main.async {
                    self.s.alert = ok
                    if !ok { self.showToast("اسمح بالإشعارات من إعدادات الآيفون") }
                    self.rescheduleNotifications()
                }
            }
        } else {
            s.alert = false
            rescheduleNotifications()
        }
    }

    /// يجدول تنبيهات الأيام القادمة (حد iOS 64 تنبيهاً)
    func rescheduleNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard s.alert else { return }
        let L = loc()
        let n = nowLoc(L)
        let tk = dkey(n.y, n.m, n.d)
        let names: [(String, String)] = [("pFajr", "صلاة الفجر"), ("pDhuhr", "الظهرين"), ("pMaghrib", "العشائين")]
        var count = 0
        for i in 0..<21 {
            let k = tk + Double(i) * DAY_MS
            let t = times(k)
            var items = names
            if s.alertSunrise { items.insert(("sunrise", "شروق الشمس"), at: 1) }
            for (key, name) in items {
                let m = t.value(key)
                if m.isNaN { continue }
                let absMs = k - L.tz * 3_600_000 + m * 60_000
                let date = Date(timeIntervalSince1970: absMs / 1000)
                if date <= Date() { continue }
                if count >= 60 { break }
                let content = UNMutableNotificationContent()
                content.title = key == "sunrise" ? "شروق الشمس" : "حان الآن وقت \(name)"
                content.body = L.name
                content.sound = .default
                let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
                let trig = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                center.add(UNNotificationRequest(identifier: "mw_\(key)_\(Int(k))", content: content, trigger: trig))
                count += 1
            }
        }
    }
}

// ===================== الألوان =====================
struct Palette {
    var hdr, bg, dark, card, sel, box, txt, brown, muted, badge, badgeTxt, line, sec, banner, gold, ink2, hijri: Color

    static func hex(_ h: UInt32) -> Color {
        Color(red: Double((h >> 16) & 0xff) / 255, green: Double((h >> 8) & 0xff) / 255, blue: Double(h & 0xff) / 255)
    }

    static let light = Palette(hdr: hex(0x5b3a9e), bg: hex(0xf6f3fb), dark: hex(0x3d2670), card: hex(0xffffff), sel: hex(0xe9e1f6),
                               box: hex(0xeee8f7), txt: hex(0x221a33), brown: hex(0x5b3a9e), muted: hex(0x7a6e90), badge: hex(0xf0e8fb),
                               badgeTxt: hex(0x6d3fc0), line: hex(0xe8e0f3), sec: hex(0xf7f4fc), banner: hex(0x7b5cc6), gold: hex(0xecd9a6),
                               ink2: hex(0x3d2670), hijri: hex(0x4e4266))
    static let dark = Palette(hdr: hex(0x2b1d4a), bg: hex(0x120d1c), dark: hex(0x3d2670), card: hex(0x1c1529), sel: hex(0x2a2040),
                              box: hex(0x1a1426), txt: hex(0xefe8fa), brown: hex(0xc8b4f0), muted: hex(0xa296b8), badge: hex(0x2b1d4a),
                              badgeTxt: hex(0xd3b8fb), line: hex(0x2a2138), sec: hex(0x17111f), banner: hex(0x3f2b6b), gold: hex(0xe6cf93),
                              ink2: hex(0xe3d8f5), hijri: hex(0xa296b8))
    /// لون الأزرار الممتلئة
    var btn: Color { Palette.hex(0x5b3a9e) }
}
