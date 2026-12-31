import Foundation

struct Surah { let name: String; let kind: String; let ayat: [String] }
struct MafText { let id: Int; let title: String; let body: String; var head: String; var sec: String }
struct MafHead { let id: Int; let title: String; let texts: [MafText] }
struct MafSection { let id: Int; let title: String; let sub: String; let heads: [MafHead] }

final class Content {
    static let shared = Content()

    private(set) lazy var quran: [Surah] = {
        guard let url = Bundle.main.url(forResource: "quran", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let arr = try? JSONSerialization.jsonObject(with: data) as? [[Any]] else { return [] }
        return arr.map { Surah(name: $0[0] as? String ?? "", kind: $0[1] as? String ?? "", ayat: $0[2] as? [String] ?? []) }
    }()

    private(set) lazy var sections: [MafSection] = {
        guard let url = Bundle.main.url(forResource: "mafatih", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let secs = obj["sections"] as? [[Any]] else { return [] }
        var out: [MafSection] = []
        for s in secs {
            let sid = (s[0] as? NSNumber)?.intValue ?? 0
            let stitle = s[1] as? String ?? ""
            let ssub = s[2] as? String ?? ""
            var heads: [MafHead] = []
            for h in (s[3] as? [[Any]] ?? []) {
                let hid = (h[0] as? NSNumber)?.intValue ?? 0
                let htitle = h[1] as? String ?? ""
                var texts: [MafText] = []
                for t in (h[2] as? [[Any]] ?? []) {
                    let tid = (t[0] as? NSNumber)?.intValue ?? 0
                    texts.append(MafText(id: tid, title: t[1] as? String ?? "", body: t[2] as? String ?? "", head: htitle, sec: stitle))
                }
                heads.append(MafHead(id: hid, title: htitle, texts: texts))
            }
            out.append(MafSection(id: sid, title: stitle, sub: ssub, heads: heads))
        }
        return out
    }()

    private(set) lazy var index: [Int: MafText] = {
        var d: [Int: MafText] = [:]
        for s in sections { for h in s.heads { for t in h.texts { d[t.id] = t } } }
        for (i, w) in fridayNightParts.enumerated() { d[9001 + i] = w }
        return d
    }()

    /// أعمال ليلة الجمعة من نص مفاتيح الجنان (رقم 36) مقسّمة على أعمالها كما رقّمها الكتاب
    static let fridayNightTitles: [(String, [Int])] = [
        ("الإكثار من التسبيح والتكبير والتهليل والصلاة على محمد وآله", Array(0...5)),
        ("قراءة سور ليلة الجمعة وصلواتها المأثورة", Array(6...14)),
        ("قراءة سورة الجمعة في فريضتي المغرب والعشاء", [15]),
        ("ترك إنشاد الشعر", [16]),
        ("الإكثار من الدعاء للإخوان المؤمنين", [17]),
        ("الأدعية المأثورة في ليلة الجمعة", Array(18...23)),
        ("دعاء كميل", [24]),
        ("دعاء: اللهم يا شاهد كل نجوى", [25]),
        ("ذكر: يا دائم الفضل على البرية، عشر مرات", [26]),
        ("أكل الرمان", [27, 28]),
        ("دعاء السحر في ليلة الجمعة", [30, 31, 32]),
        ("بين نافلة الصبح وفريضته وعند طلوع فجر الجمعة", [29, 33, 34])
    ]

    private(set) lazy var fridayNightParts: [MafText] = {
        var src: MafText? = nil
        for s in sections { for h in s.heads { for t in h.texts where t.id == 36 { src = t } } }
        guard let t = src else { return [] }
        let lines = t.body.components(separatedBy: "\n")
        guard lines.count >= 35 else { return [] }
        return Content.fridayNightTitles.enumerated().map { i, it in
            MafText(id: 9001 + i, title: it.0, body: it.1.map { lines[$0] }.joined(separator: "\n"), head: t.title, sec: t.sec)
        }
    }()

    private(set) lazy var sortedTexts: [MafText] = index.values.sorted { $0.id < $1.id }

    func head(_ id: Int) -> MafHead? {
        for s in sections { for h in s.heads where h.id == id { return h } }
        return nil
    }
}

// أرقام النصوص في مفاتيح الجنان
let DAY_DUA: [Int: Int] = [0: 28, 1: 29, 2: 30, 3: 31, 4: 32, 5: 33, 6: 34]
let DAY_ZY: [Int: [Int]] = [0: [40, 41], 1: [42, 43], 2: [44], 3: [45], 4: [46], 5: [47], 6: [39]]
let DAY_ZY_NAME = ["أمير المؤمنين والزهراء (ع)", "الحسن والحسين (ع)", "السجاد والباقر والصادق (ع)", "الكاظم والرضا والجواد والهادي (ع)", "الحسن العسكري (ع)", "صاحب الزمان (عج)", "النبي (ص)"]

let PNAME: [String: String] = ["fajr": "صلاة الفجر", "dhuhr": "الظهرين", "maghrib": "العشائين"]
let PNAME_EN: [String: String] = ["fajr": "Fajr prayer", "dhuhr": "Dhuhrain", "maghrib": "Ishaain"]

struct GridItemDef { let id: String; let ar: String; let en: String; let key: String }
let GRID: [GridItemDef] = [
    GridItemDef(id: "imsak", ar: "الإمساك / أذان الفجر", en: "Imsak / Fajr adhan", key: "fajr"),
    GridItemDef(id: "zawal", ar: "زوال الشمس", en: "Zawal (noon)", key: "zawal"),
    GridItemDef(id: "sunset", ar: "غروب الشمس", en: "Sunset", key: "sunset"),
    GridItemDef(id: "fajrFadEnd", ar: "انتهاء فضيلة الفجر", en: "Fajr virtue ends", key: "fajrFadEnd"),
    GridItemDef(id: "dhuhrFadEnd", ar: "انتهاء فضيلة الظهر", en: "Dhuhr virtue ends", key: "dhuhrFadEnd"),
    GridItemDef(id: "maghribFadEnd", ar: "انتهاء فضيلة المغرب", en: "Maghrib virtue ends", key: "maghribFadEnd"),
    GridItemDef(id: "sunrise", ar: "شروق الشمس", en: "Sunrise", key: "sunrise"),
    GridItemDef(id: "asrFadStart", ar: "أول فضيلة العصر", en: "Asr virtue begins", key: "asrFadStart"),
    GridItemDef(id: "midnight", ar: "منتصف الليل", en: "Midnight", key: "midnight"),
]

let MEANING: [String: String] = [
    "imsak": "طلوع الفجر الصادق، وهو أول وقت صلاة الصبح، ويجب على الصائم الإمساك عنده.",
    "zawal": "زوال الشمس عن منتصف السماء، وبه يدخل وقت صلاتي الظهر والعصر.",
    "sunset": "سقوط قرص الشمس عن الأفق. والمشهور عند الإمامية تأخير صلاة المغرب والإفطار حتى ذهاب الحمرة المشرقية، ولذلك يأتي وقت العشائين بعده.",
    "fajrFadEnd": "آخر وقت فضيلة صلاة الصبح، ويُحسب هنا عند انتشار الضياء في الأفق (حين تكون الشمس 6 درجات تحت الأفق).",
    "dhuhrFadEnd": "آخر وقت فضيلة صلاة الظهر، ويُحسب هنا حين يبلغ الظل الحادث بعد الزوال أربعة أسباع طول الشاخص (أربعة أقدام).",
    "maghribFadEnd": "آخر وقت فضيلة صلاة المغرب، وهو ذهاب الشفق الأحمر من جهة المغرب، ويُحسب هنا عند 15 درجة تحت الأفق.",
    "sunrise": "طلوع قرص الشمس، وهو آخر وقت أداء صلاة الصبح.",
    "asrFadStart": "أول وقت فضيلة صلاة العصر، ويُحسب هنا حين يبلغ الظل الحادث بعد الزوال سُبعَي طول الشاخص (قدمين).",
    "midnight": "منتصف ما بين غروب الشمس وطلوع الفجر، وهو آخر وقت صلاتي المغرب والعشاء للمختار.",
]

struct WorkItem: Identifiable { let id = UUID(); let t: String; let ids: [Int] }

func worksList(night: Bool, wd: Int) -> [WorkItem] {
    var L: [WorkItem] = []
    L.append(WorkItem(t: "دعاء يوم " + WD_AR[wd], ids: [DAY_DUA[wd]!]))
    L.append(WorkItem(t: "زيارة يوم " + WD_AR[wd] + " — " + DAY_ZY_NAME[wd], ids: DAY_ZY[wd]!))
    let azkar = Array(323...344)
    if night {
        if wd == 5 {
            let parts = Content.shared.fridayNightParts
            if parts.isEmpty { L.append(WorkItem(t: "أعمال ليلة الجمعة", ids: [36])); L.append(WorkItem(t: "دعاء كميل", ids: [50])) }
            else { for (i, p) in parts.enumerated() { L.append(WorkItem(t: p.title, ids: i == 6 ? [p.id, 50] : [p.id])) } }
        }
        L += [WorkItem(t: "تعقيب صلاة المغرب", ids: [25]), WorkItem(t: "تعقيب صلاة العشاء", ids: [26]),
              WorkItem(t: "ما يُعمل من الغروب إلى النوم", ids: [321]), WorkItem(t: "أذكار ودعوات المساء", ids: azkar),
              WorkItem(t: "الانتباه من النوم وصلاة الليل", ids: [322]), WorkItem(t: "التعقيبات العامة", ids: [22])]
    } else {
        if wd == 5 { L.append(WorkItem(t: "أعمال يوم الجمعة", ids: [37])); L.append(WorkItem(t: "دعاء السمات (آخر ساعة من نهار الجمعة)", ids: [52])) }
        L += [WorkItem(t: "دعاء الصباح", ids: [49]), WorkItem(t: "تعقيب صلاة الصبح", ids: [27]),
              WorkItem(t: "ما يُعمل بين الفجر وطلوع الشمس", ids: [313, 314, 315, 316]), WorkItem(t: "سجدة الشكر وأدعيتها", ids: [317, 318]),
              WorkItem(t: "أذكار ودعوات الصباح", ids: azkar), WorkItem(t: "ما يُدعى به في ساعات النهار", ids: [345]),
              WorkItem(t: "ما يُعمل بين طلوع الشمس وغروبها", ids: [319, 320]), WorkItem(t: "تعقيب صلاة العصر", ids: [24]),
              WorkItem(t: "التعقيبات العامة", ids: [22])]
    }
    return L
}

// المناسبات: [شهر هجري، يوم (0 = آخر يوم في الشهر)، العنوان]
/// مناسبات يوم هجري معيّن (lastDay: هل هو آخر يوم في الشهر)
func occasionsOn(_ h: HijriDate, lastDay: Bool) -> [String] {
    OccStore.shared.items.filter { $0.m == h.m && ($0.d == h.d || ($0.d == 0 && lastDay)) }.map { $0.t }
}

struct Occ { let m: Int; let d: Int; let t: String }

/// المناسبات: نسخة داخل التطبيق، وتُحدَّث من GitHub بلا إعادة تثبيت (تُحفظ آخر نسخة في الجهاز)
final class OccStore: ObservableObject {
    static let shared = OccStore()
    static let remote = "https://raw.githubusercontent.com/nbk0909/mawaqit-ios-/main/data/occasions.json"
    @Published var items: [Occ] = []
    private let cacheKey = "occasions.cache.v1"

    init() {
        if let d = UserDefaults.standard.data(forKey: cacheKey), let l = OccStore.parse(d), !l.isEmpty { items = l }
        else if let u = Bundle(for: BundleToken.self).url(forResource: "occasions", withExtension: "json") ?? Bundle.main.url(forResource: "occasions", withExtension: "json"),
                let d = try? Data(contentsOf: u), let l = OccStore.parse(d) { items = l }
    }

    static func parse(_ d: Data) -> [Occ]? {
        guard let j = try? JSONSerialization.jsonObject(with: d) else { return nil }
        let arr: [Any]? = (j as? [String: Any])?["items"] as? [Any] ?? (j as? [Any])
        guard let rows = arr else { return nil }
        var out: [Occ] = []
        for r in rows {
            guard let a = r as? [Any], a.count >= 3, let m = (a[0] as? NSNumber)?.intValue, let dd = (a[1] as? NSNumber)?.intValue, let t = a[2] as? String else { continue }
            out.append(Occ(m: m, d: dd, t: t))
        }
        return out
    }

    @MainActor func refresh() async {
        guard let u = URL(string: OccStore.remote + "?t=\(Int(Date().timeIntervalSince1970 / 3600))") else { return }
        guard let (d, r) = try? await URLSession.shared.data(from: u), (r as? HTTPURLResponse)?.statusCode == 200,
              let l = OccStore.parse(d), !l.isEmpty else { return }
        items = l
        UserDefaults.standard.set(d, forKey: cacheKey)
    }
}
private final class BundleToken {}

let QUIZ: [(String, [String], Int)] = [
    ("كم عدد سور القرآن الكريم؟", ["114", "110", "120", "99"], 0),
    ("ما أطول سورة في القرآن الكريم؟", ["آل عمران", "البقرة", "النساء", "الأنعام"], 1),
    ("ما أقصر سورة في القرآن الكريم؟", ["الإخلاص", "العصر", "الكوثر", "الناس"], 2),
    ("ما السورة التي لا تبدأ بالبسملة؟", ["الأنفال", "التوبة", "يونس", "هود"], 1),
    ("كم عدد الأئمة المعصومين (ع)؟", ["اثنا عشر", "عشرة", "أحد عشر", "أربعة عشر"], 0),
    ("في أي سنة هجرية كانت واقعة كربلاء؟", ["60", "61", "63", "50"], 1),
    ("من هو الإمام الثامن؟", ["الإمام الكاظم (ع)", "الإمام الجواد (ع)", "الإمام الرضا (ع)", "الإمام الصادق (ع)"], 2),
    ("أين يقع مرقد الإمام الرضا (ع)؟", ["قم", "سامراء", "مشهد", "الكاظمية"], 2),
    ("أين دُفن أمير المؤمنين (ع)؟", ["الكوفة", "النجف", "كربلاء", "المدينة"], 1),
    ("أي إمام يُلقّب بالسجّاد؟", ["علي بن الحسين (ع)", "محمد بن علي (ع)", "الحسن بن علي (ع)", "علي بن محمد (ع)"], 0),
    ("من هي أم الإمام الحسين (ع)؟", ["السيدة زينب (ع)", "السيدة خديجة (ع)", "السيدة فاطمة الزهراء (ع)", "السيدة فاطمة بنت أسد"], 2),
    ("كم مرة يُقال «الله أكبر» في تسبيح الزهراء (ع)؟", ["33", "34", "100", "10"], 1),
    ("كم عدد ركعات صلاة المغرب؟", ["ركعتان", "ثلاث", "أربع", "خمس"], 1),
    ("في أي شهر هجري يقع عيد الغدير؟", ["ذو القعدة", "محرم", "ذو الحجة", "رجب"], 2),
    ("في أي مدينة يقع مرقد الإمامين الكاظمين (ع)؟", ["الكاظمية في بغداد", "سامراء", "النجف", "كربلاء"], 0),
    ("ما لقب الإمام موسى بن جعفر (ع)؟", ["الباقر", "الكاظم", "الهادي", "الزكي"], 1),
]
