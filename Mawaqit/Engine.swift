import Foundation

// محرك المواقيت — موقع الشمس بخوارزمية NOAA (مبنية على Meeus)
// منقول حرفياً من نسخة الصفحة المعايَرة على جدول مدينة الكويت.

let D2R = Double.pi / 180
let R2D = 180 / Double.pi
let DAY_MS: Double = 86_400_000

struct Loc { var lat: Double; var lng: Double; var tz: Double; var name: String }

struct DayTimes {
    var fajr = Double.nan, sunrise = Double.nan, zawal = Double.nan, sunset = Double.nan
    var fajrFadEnd = Double.nan, dhuhrFadEnd = Double.nan, asrFadStart = Double.nan
    var maghribFadEnd = Double.nan, midnight = Double.nan, maghrib = Double.nan
    var pFajr = Double.nan, pDhuhr = Double.nan, pMaghrib = Double.nan

    func value(_ key: String) -> Double {
        switch key {
        case "fajr": return fajr
        case "sunrise": return sunrise
        case "zawal": return zawal
        case "sunset": return sunset
        case "fajrFadEnd": return fajrFadEnd
        case "dhuhrFadEnd": return dhuhrFadEnd
        case "asrFadStart": return asrFadStart
        case "maghribFadEnd": return maghribFadEnd
        case "midnight": return midnight
        case "maghrib": return maghrib
        case "pFajr": return pFajr
        case "pDhuhr": return pDhuhr
        case "pMaghrib": return pMaghrib
        default: return .nan
        }
    }
}

enum Sun {
    static func julian(_ y0: Int, _ m0: Int, _ d: Int) -> Double {
        var y = Double(y0), m = Double(m0)
        if m <= 2 { y -= 1; m += 12 }
        let A = floor(y / 100)
        let B = 2 - A + floor(A / 4)
        return floor(365.25 * (y + 4716)) + floor(30.6001 * (m + 1)) + Double(d) + B - 1524.5
    }

    static func pos(_ jd: Double) -> (dec: Double, eq: Double) {
        let T = (jd - 2451545) / 36525
        var L0 = (280.46646 + T * (36000.76983 + 0.0003032 * T)).truncatingRemainder(dividingBy: 360)
        L0 = (L0 + 360).truncatingRemainder(dividingBy: 360)
        let M = 357.52911 + T * (35999.05029 - 0.0001537 * T)
        let e = 0.016708634 - T * (0.000042037 + 0.0000001267 * T)
        let c1 = sin(M * D2R) * (1.914602 - T * (0.004817 + 0.000014 * T))
        let c2 = sin(2 * M * D2R) * (0.019993 - 0.000101 * T)
        let c3 = sin(3 * M * D2R) * 0.000289
        let C = c1 + c2 + c3
        let om = 125.04 - 1934.136 * T
        let lam = L0 + C - 0.00569 - 0.00478 * sin(om * D2R)
        let epsInner = 21.448 - T * (46.815 + T * (0.00059 - T * 0.001813))
        let eps = 23 + (26 + epsInner / 60) / 60 + 0.00256 * cos(om * D2R)
        let dec = asin(sin(eps * D2R) * sin(lam * D2R)) * R2D
        var y = tan(eps * D2R / 2)
        y *= y
        let t1 = y * sin(2 * L0 * D2R)
        let t2 = 2 * e * sin(M * D2R)
        let t3 = 4 * e * y * sin(M * D2R) * cos(2 * L0 * D2R)
        let t4 = 0.5 * y * y * sin(4 * L0 * D2R)
        let t5 = 1.25 * e * e * sin(2 * M * D2R)
        let eq = 4 * R2D * (t1 - t2 + t3 - t4 - t5)
        return (dec, eq)
    }

    static func noonAt(_ y: Int, _ m: Int, _ d: Int, _ L: Loc) -> Double {
        var t = 12.0
        for _ in 0..<3 {
            let s = pos(julian(y, m, d) + (t - L.tz) / 24)
            t = 12 + L.tz - L.lng / 15 - s.eq / 60
        }
        return t
    }

    static func hourAngleTime(_ y: Int, _ m: Int, _ d: Int, _ L: Loc, _ alt: Double, _ dir: Double) -> Double {
        var t: Double = dir < 0 ? 6 : 18
        for _ in 0..<4 {
            let s = pos(julian(y, m, d) + (t - L.tz) / 24)
            let noon = 12 + L.tz - L.lng / 15 - s.eq / 60
            let c = (sin(alt * D2R) - sin(L.lat * D2R) * sin(s.dec * D2R)) / (cos(L.lat * D2R) * cos(s.dec * D2R))
            if c > 1 || c < -1 { return .nan }
            t = noon + dir * acos(c) * R2D / 15
        }
        return t
    }

    static func shadowTime(_ y: Int, _ m: Int, _ d: Int, _ L: Loc, _ inc: Double) -> Double {
        var t = 14.0
        for _ in 0..<4 {
            let s = pos(julian(y, m, d) + (t - L.tz) / 24)
            let noon = 12 + L.tz - L.lng / 15 - s.eq / 60
            let a0 = 90 - abs(L.lat - s.dec)
            let alt = atan(1 / (1 / tan(a0 * D2R) + inc)) * R2D
            let c = (sin(alt * D2R) - sin(L.lat * D2R) * sin(s.dec * D2R)) / (cos(L.lat * D2R) * cos(s.dec * D2R))
            if c > 1 || c < -1 { return .nan }
            t = noon + acos(c) * R2D / 15
        }
        return t
    }

    /// دقائق من منتصف الليل (تقريب للأسفل)
    /// يُزاد 1.2 ثانية قبل التقريب: بهذا تطابقت الأوقات العشرة في صور الأصل لأربعة أيام (12 و22 و28 و31 ديسمبر 2026)
    static let secAdj = 1.2
    static func fl(_ h: Double) -> Double { h.isNaN ? .nan : floor(h * 60 + secAdj / 60 + 1e-7) }

    static func dayTimes(_ y: Int, _ m: Int, _ d: Int, _ L: Loc, _ S: SettingsData) -> DayTimes {
        let sunset = hourAngleTime(y, m, d, L, -0.833, 1)
        let fajrH = hourAngleTime(y, m, d, L, -S.fajrAngle, -1)
        let maghribH = S.maghribMode == "angle" ? hourAngleTime(y, m, d, L, -S.maghribAngle, 1) : sunset + S.maghribMin / 60
        var r = DayTimes()
        r.fajr = fl(fajrH)
        r.sunrise = fl(hourAngleTime(y, m, d, L, -0.833, -1))
        r.zawal = fl(noonAt(y, m, d, L))
        r.sunset = fl(sunset)
        r.fajrFadEnd = fl(hourAngleTime(y, m, d, L, -S.fajrFadAngle, -1))
        r.dhuhrFadEnd = fl(shadowTime(y, m, d, L, 4.0 / 7.0))
        r.asrFadStart = fl(shadowTime(y, m, d, L, 2.0 / 7.0))
        r.maghribFadEnd = fl(hourAngleTime(y, m, d, L, -S.maghribFadAngle, 1))
        r.midnight = fl((sunset + fajrH + 24) / 2)
        r.maghrib = fl(maghribH)
        r.pFajr = S.fajrMode == "angle" ? fl(hourAngleTime(y, m, d, L, -S.fajrPrayerAngle, -1)) : r.fajr + S.fajrDelay
        r.pDhuhr = r.zawal + S.dhuhrDelay
        r.pMaghrib = r.maghrib + S.maghribDelay
        return r
    }
}

// ===================== أدوات التاريخ =====================
struct YMD { var y: Int; var m: Int; var d: Int; var wd: Int }

/// مفتاح اليوم = بداية اليوم بتوقيت UTC بالملي ثانية (مثل Date.UTC)
func dkey(_ y: Int, _ m: Int, _ d: Int) -> Double {
    var c = DateComponents()
    c.year = y; c.month = m; c.day = d
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "UTC")!
    return (cal.date(from: c)?.timeIntervalSince1970 ?? 0) * 1000
}

func fromKey(_ k: Double) -> YMD {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "UTC")!
    let c = cal.dateComponents([.year, .month, .day, .weekday], from: Date(timeIntervalSince1970: k / 1000))
    return YMD(y: c.year!, m: c.month!, d: c.day!, wd: c.weekday! - 1)
}

struct NowLoc { var y: Int; var m: Int; var d: Int; var min: Double; var ms: Double }

func nowLoc(_ L: Loc) -> NowLoc {
    let ms = Date().timeIntervalSince1970 * 1000
    let shifted = ms + L.tz * 3_600_000
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "UTC")!
    let c = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: Date(timeIntervalSince1970: shifted / 1000))
    let mins = Double(c.hour! * 60 + c.minute!) + Double(c.second!) / 60
    return NowLoc(y: c.year!, m: c.month!, d: c.day!, min: mins, ms: ms)
}

let WD_AR = ["الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"]
let WD_EN = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
/// شكل التاريخ الميلادي في البرنامج كله، في سطر واحد: السنة ثم الشهر ثم اليوم، مثل 2027-01-30.
/// العلامتان قبله وبعده تمنعان انقلابه (30-01-2027) حين يأتي بعد كلمة عربية.
func dateText(_ y: Int, _ m: Int, _ d: Int) -> String { String(format: "\u{200E}%04d-%02d-%02d\u{200F}", y, m, d) }
let MON_AR = ["يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو", "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"]
let MON_EN = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
let HMON = ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"]
let HMON_EN = ["Muharram", "Safar", "Rabi I", "Rabi II", "Jumada I", "Jumada II", "Rajab", "Shaban", "Ramadan", "Shawwal", "Dhu al-Qadah", "Dhu al-Hijjah"]

struct HijriDate { var d: Int; var m: Int; var y: Int }

func hijriParts(_ k: Double, adj: Int) -> HijriDate {
    var cal = Calendar(identifier: .islamicUmmAlQura)
    cal.timeZone = TimeZone(identifier: "UTC")!
    let date = Date(timeIntervalSince1970: (k + Double(adj) * DAY_MS + 12 * 3_600_000) / 1000)
    let c = cal.dateComponents([.year, .month, .day], from: date)
    return HijriDate(d: c.day ?? 1, m: c.month ?? 1, y: c.year ?? 1448)
}

struct TimeText { var t: String; var s: String }

func fmtTime(_ minIn: Double, h24: Bool, en: Bool) -> TimeText {
    if minIn.isNaN { return TimeText(t: "--:--", s: "") }
    let mi = Int(minIn)
    let min = ((mi % 1440) + 1440) % 1440
    var h = min / 60
    let mm = String(format: "%02d", min % 60)
    if h24 { return TimeText(t: String(format: "%02d", h) + ":" + mm, s: "") }
    let s = h < 12 ? (en ? "AM" : "ص") : (en ? "PM" : "م")
    h = h % 12
    if h == 0 { h = 12 }
    return TimeText(t: String(format: "%02d", h) + ":" + mm, s: s)
}

func arabicDigits(_ n: Int) -> String {
    let map: [Character: Character] = ["0": "٠", "1": "١", "2": "٢", "3": "٣", "4": "٤", "5": "٥", "6": "٦", "7": "٧", "8": "٨", "9": "٩"]
    return String(String(n).map { map[$0] ?? $0 })
}

/// تطبيع النص العربي للبحث
func norm(_ s: String) -> String {
    var out = ""
    for u in s.unicodeScalars {
        let v = u.value
        if (0x064B...0x0670).contains(v) || (0x06D6...0x06ED).contains(v) || v == 0x0640 || v == 0x065F { continue }
        switch v {
        case 0x0623, 0x0625, 0x0622, 0x0671: out.unicodeScalars.append("ا")
        case 0x0649: out.unicodeScalars.append("ي")
        case 0x0629: out.unicodeScalars.append("ه")
        default: out.unicodeScalars.append(u)
        }
    }
    return out.lowercased()
}
