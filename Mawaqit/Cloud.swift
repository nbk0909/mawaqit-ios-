import SwiftUI
import Security

// ===================== الاتصال بقاعدة المحتوى (Supabase) =====================
// المفتاح العام للقراءة فقط؛ الإضافة والتعديل والحذف تمر بدوال تتحقق من كلمة سر المدير.
enum Cloud {
    static let base = "https://vjxfsmorcyhipqnfknep.supabase.co"
    static let key = "sb_publishable_MpsZVyF2mNWbu7Qzxj10Fw_zy1lpKmt"

    static func request(_ path: String, method: String = "GET", body: Any? = nil) async throws -> Any {
        guard let url = URL(string: base + path) else { throw URLError(.badURL) }
        var r = URLRequest(url: url, timeoutInterval: 20)
        r.httpMethod = method
        r.setValue(key, forHTTPHeaderField: "apikey")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let b = body { r.httpBody = try JSONSerialization.data(withJSONObject: b) }
        let (data, resp) = try await URLSession.shared.data(for: r)
        if let h = resp as? HTTPURLResponse, h.statusCode >= 400 { throw URLError(.badServerResponse) }
        if data.isEmpty { return NSNull() }
        return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }

    static func rows(_ table: String, _ query: String) async throws -> [[String: Any]] {
        (try await request("/rest/v1/\(table)?\(query)")) as? [[String: Any]] ?? []
    }

    static func rpc(_ fn: String, _ args: [String: Any] = [:]) async throws -> Any {
        try await request("/rest/v1/rpc/\(fn)", method: "POST", body: args)
    }

    static func rpcObj(_ fn: String, _ args: [String: Any] = [:]) async -> [String: Any] {
        do { return (try await rpc(fn, args)) as? [String: Any] ?? ["ok": false, "error": "رد غير متوقع"] }
        catch { return ["ok": false, "error": "تعذّر الاتصال بالإنترنت"] }
    }
}

func S(_ d: [String: Any], _ k: String) -> String {
    if let s = d[k] as? String { return s }
    if let n = d[k] as? NSNumber { return n.stringValue }
    return ""
}
func I(_ d: [String: Any], _ k: String) -> Int { (d[k] as? NSNumber)?.intValue ?? Int(S(d, k)) ?? 0 }

func dateAr(_ s: String) -> String {
    let p = s.prefix(10).split(separator: "-").compactMap { Int($0) }
    guard p.count == 3, (1...12).contains(p[1]) else { return s }
    return "\(p[2]) \(MON_AR[p[1] - 1]) \(p[0])"
}

func todayISO() -> String {
    let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = TimeZone(identifier: "Asia/Kuwait"); f.dateFormat = "yyyy-MM-dd"
    return f.string(from: Date())
}

// ===================== حفظ كلمة سر المدير في Keychain =====================
enum KC {
    static let acct = "mawaqit.admin"
    static func get() -> String {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: acct,
                                kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return "" }
        return String(data: d, encoding: .utf8) ?? ""
    }
    static func set(_ v: String) {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: acct]
        SecItemDelete(q as CFDictionary)
        if v.isEmpty { return }
        var a = q; a[kSecValueData as String] = Data(v.utf8)
        a[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(a as CFDictionary, nil)
    }
}

// ===================== أدوات عرض مشتركة =====================
struct FieldRow: View {
    @EnvironmentObject var store: AppStore
    let label: String
    @Binding var text: String
    var secure = false
    var multi = false
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.system(size: 13.5, weight: .heavy)).foregroundColor(store.p.muted)
            Group {
                if secure { SecureField("", text: $text) }
                else if multi { TextField("", text: $text, axis: .vertical).lineLimit(3...8) }
                else { TextField("", text: $text) }
            }
            .font(.system(size: 16, weight: .bold))
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(store.p.sec, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(store.p.line, lineWidth: 1.5))
        }
        .padding(.bottom, 8)
    }
}

struct InfoLine: View {
    @EnvironmentObject var store: AppStore
    let k: String
    let v: String
    var body: some View {
        if !v.isEmpty {
            HStack(alignment: .top, spacing: 6) {
                Text(k + ":").font(.system(size: 14, weight: .heavy)).foregroundColor(store.p.brown)
                Text(v).font(.system(size: 14.5, weight: .bold)).multilineTextAlignment(.leading)
            }
        }
    }
}

struct LoadState: View {
    let loading: Bool
    let error: String
    let empty: Bool
    let emptyText: String
    var body: some View {
        if loading { ProgressView().frame(maxWidth: .infinity).padding(30) }
        else if !error.isEmpty { Muted(text: error, center: true) }
        else if empty { Muted(text: emptyText, center: true) }
    }
}

// ===================== الوفيات =====================
struct ObituariesView: View {
    @EnvironmentObject var store: AppStore
    @State private var items: [[String: Any]] = []
    @State private var loading = true
    @State private var err = ""
    var body: some View {
        Page(title: "الوفيات") {
            LoadState(loading: loading, error: err, empty: items.isEmpty, emptyText: "لا توجد وفيات منشورة حالياً.")
            ForEach(Array(items.enumerated()), id: \.offset) { _, o in
                BoxV {
                    let f = S(o, "gender") == "f"
                    let who = (f ? "انتقلت إلى رحمة الله تعالى" : "انتقل إلى رحمة الله تعالى") as String
                    Text(who).font(.system(size: 13, weight: .bold)).foregroundColor(store.p.muted)
                    Text(S(o, "name")).font(.system(size: 19, weight: .heavy))
                    InfoLine(k: "تاريخ الوفاة", v: dateAr(S(o, "died_on")))
                    InfoLine(k: "صلة القرابة", v: S(o, "relation"))
                    InfoLine(k: "عزاء الرجال", v: [S(o, "men_place"), S(o, "men_times")].filter { !$0.isEmpty }.joined(separator: " · "))
                    InfoLine(k: "عزاء النساء", v: [S(o, "women_place"), S(o, "women_times")].filter { !$0.isEmpty }.joined(separator: " · "))
                    InfoLine(k: "الدفن", v: S(o, "burial"))
                    InfoLine(k: "ملاحظات", v: S(o, "notes"))
                    Text("إنا لله وإنا إليه راجعون").font(.system(size: 13.5, weight: .heavy)).foregroundColor(store.p.brown)
                }
            }
        }
        .task { await load() }
        .refreshable { await load() }
    }
    func load() async {
        do { items = try await Cloud.rows("obituaries", "select=*&order=died_on.desc,id.desc&limit=200"); err = "" }
        catch { err = "تعذّر تحميل الوفيات. تأكد من الاتصال بالإنترنت." }
        loading = false
    }
}

// ===================== الإعلانات والمناسبات =====================
func annActive(_ a: [String: Any]) -> Bool {
    let t = todayISO()
    let end = S(a, "ends_on").isEmpty ? S(a, "event_date") : S(a, "ends_on")
    return end.isEmpty || end >= t
}

struct AnnouncementsView: View {
    @EnvironmentObject var store: AppStore
    @State private var items: [[String: Any]] = []
    @State private var loading = true
    @State private var err = ""
    var body: some View {
        Page(title: "الإعلانات والمناسبات") {
            LoadState(loading: loading, error: err, empty: items.isEmpty, emptyText: "لا توجد إعلانات أو مناسبات حالياً.")
            ForEach(Array(items.enumerated()), id: \.offset) { _, a in
                BoxV {
                    HStack(spacing: 6) {
                        Text(S(a, "kind") == "occasion" ? "مناسبة" : "إعلان")
                            .font(.system(size: 12, weight: .heavy)).foregroundColor(store.p.badgeTxt)
                            .padding(.horizontal, 10).padding(.vertical, 4).background(store.p.badge, in: Capsule())
                        if (a["pinned"] as? Bool) == true { Image(systemName: "pin.fill").font(.system(size: 12)).foregroundColor(store.p.brown) }
                    }
                    Text(S(a, "title")).font(.system(size: 18, weight: .heavy))
                    if !S(a, "body").isEmpty { Text(S(a, "body")).font(.system(size: 15, weight: .bold)).lineSpacing(5) }
                    InfoLine(k: "المكان", v: S(a, "place"))
                    InfoLine(k: "التاريخ", v: S(a, "event_date").isEmpty ? "" : dateAr(S(a, "event_date")))
                    InfoLine(k: "الوقت", v: S(a, "event_time"))
                }
            }
        }
        .task { await load() }
        .refreshable { await load() }
    }
    func load() async {
        do {
            let all = try await Cloud.rows("announcements", "select=*&order=pinned.desc,event_date.asc.nullslast,id.desc&limit=200")
            items = all.filter(annActive); err = ""
        } catch { err = "تعذّر تحميل الإعلانات. تأكد من الاتصال بالإنترنت." }
        loading = false
    }
}

// ===================== أسماء الفاتحة من القاعدة =====================
@MainActor final class FatihaCloud: ObservableObject {
    static let shared = FatihaCloud()
    @Published var names: [[String: Any]] = []
    @Published var total = 0
    var loaded = false
    func refresh() async {
        if let arr = try? await Cloud.rpc("mw_fatiha_next", ["n": 8]) as? [[String: Any]] { names = arr; loaded = true }
        if let st = try? await Cloud.rpc("mw_fatiha_stats") as? [String: Any] { total = I(st, "names") }
    }
    func markRead() async {
        let ids = names.map { I($0, "id") }.filter { $0 > 0 }
        if !ids.isEmpty { _ = try? await Cloud.rpc("mw_fatiha_read", ["ids": ids]) }
    }
}

// ===================== إدارة المحتوى =====================
enum CMTab: String, CaseIterable { case obituaries, announcements, quiz_questions, fatiha_names
    var label: String { switch self { case .obituaries: return "الوفيات"; case .announcements: return "الإعلانات"; case .quiz_questions: return "المسابقة"; case .fatiha_names: return "الفاتحة" } }
    var addLabel: String { switch self { case .obituaries: return "+ إضافة وفاة"; case .announcements: return "+ إضافة إعلان أو مناسبة"; case .quiz_questions: return "+ إضافة سؤال"; case .fatiha_names: return "+ إضافة اسم" } }
}

struct AdminView: View {
    @EnvironmentObject var store: AppStore
    @State private var pw = KC.get()
    @State private var loginPw = ""
    @State private var err = ""
    @State private var busy = false
    @State private var tab: CMTab = .obituaries
    @State private var items: [[String: Any]] = []
    @State private var loading = false
    @State private var editing: EditItem? = nil
    @State private var showPw = false

    var body: some View {
        Page(title: "إدارة المحتوى") {
            if pw.isEmpty { loginBox } else { manager }
        }
        .sheet(item: $editing) { e in
            EditSheet(tab: e.tab, item: e.item, pw: pw) { changed in editing = nil; if changed { Task { await load() } } } onAuthFail: { msg in
                editing = nil; logout(msg)
            }
            .environmentObject(store)
        }
        .sheet(isPresented: $showPw) { PwSheet(pw: $pw) { showPw = false }.environmentObject(store) }
        .task { if !pw.isEmpty { await load() } }
    }

    var loginBox: some View {
        VStack(alignment: .leading, spacing: 0) {
            BoxV {
                Text("دخول المدير").font(.system(size: 17, weight: .heavy))
                FieldRow(label: "كلمة السر", text: $loginPw, secure: true)
                Button { Task { await login() } } label: { Text(busy ? "جارِ الدخول…" : "دخول").frame(maxWidth: .infinity) }
                    .buttonStyle(BrownButton()).disabled(busy)
                if !err.isEmpty { Text(err).font(.system(size: 14, weight: .bold)).foregroundColor(Palette.hex(0xb3261e)) }
            }
            Muted(text: "هذه الصفحة للمدير فقط. التطبيق للجميع للقراءة.")
        }
    }

    var manager: some View {
        VStack(alignment: .leading, spacing: 0) {
            Picker("", selection: $tab) { ForEach(CMTab.allCases, id: \.self) { Text($0.label).tag($0) } }
                .pickerStyle(.segmented).padding(.bottom, 12)
                .onChange(of: tab) { _ in Task { await load() } }
            Button { editing = EditItem(tab: tab, item: [:]) } label: { Text(tab.addLabel).frame(maxWidth: .infinity) }
                .buttonStyle(BrownButton()).padding(.bottom, 12)
            LoadState(loading: loading, error: err, empty: items.isEmpty, emptyText: "لا يوجد شيء بعد.")
            ForEach(Array(items.enumerated()), id: \.offset) { _, it in
                let l = line(it)
                Button { editing = EditItem(tab: tab, item: it) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(l.0).font(.system(size: 16, weight: .heavy)).foregroundColor(store.p.txt).multilineTextAlignment(.leading)
                            if !l.1.isEmpty { Text(l.1).font(.system(size: 12.5, weight: .bold)).foregroundColor(store.p.muted) }
                        }
                        Spacer()
                        Image(systemName: "pencil").foregroundColor(store.p.brown)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .background(store.p.card, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(store.p.line, lineWidth: 1.5))
                }
                .padding(.bottom, 8)
            }
            HStack(spacing: 10) {
                Button { showPw = true } label: { Text("تغيير كلمة السر").frame(maxWidth: .infinity) }.buttonStyle(BrownButton(ghost: true))
                Button { logout("") } label: { Text("خروج").frame(maxWidth: .infinity) }.buttonStyle(BrownButton(ghost: true))
            }
            .padding(.top, 14)
        }
    }

    func line(_ it: [String: Any]) -> (String, String) {
        switch tab {
        case .obituaries: return (S(it, "name"), dateAr(S(it, "died_on")))
        case .announcements:
            let d = S(it, "event_date").isEmpty ? (S(it, "kind") == "occasion" ? "مناسبة" : "إعلان") : dateAr(S(it, "event_date"))
            return (S(it, "title"), (annActive(it) ? "" : "منتهي · ") + d)
        case .quiz_questions: return (S(it, "question"), (it["active"] as? Bool) == false ? "موقوف" : "")
        case .fatiha_names:
            let a = "أُضيف " + dateAr(S(it, "added_on"))
            let b = "ظهر " + S(it, "shown_count") + " · قُرئ " + S(it, "read_count")
            return (S(it, "name"), a + " · " + b)
        }
    }

    func login() async {
        let p = loginPw
        guard !p.isEmpty else { return }
        busy = true; err = ""
        let r = await Cloud.rpcObj("mw_admin_login", ["pw": p])
        busy = false
        if (r["ok"] as? Bool) == true { pw = p; KC.set(p); loginPw = ""; await load() }
        else { err = S(r, "error").isEmpty ? "تعذّر الدخول" : S(r, "error") }
    }

    func logout(_ msg: String) { pw = ""; KC.set(""); items = []; err = msg }

    func load() async {
        loading = true; err = ""
        do {
            switch tab {
            case .obituaries: items = try await Cloud.rows("obituaries", "select=*&order=died_on.desc,id.desc")
            case .announcements: items = try await Cloud.rows("announcements", "select=*&order=pinned.desc,event_date.desc.nullslast,id.desc")
            case .quiz_questions:
                items = try await Cloud.rows("quiz_questions", "select=*&order=id.desc")
            case .fatiha_names:
                let r = await Cloud.rpcObj("mw_fatiha_admin_list", ["pw": pw])
                if (r["ok"] as? Bool) == true { items = r["rows"] as? [[String: Any]] ?? [] }
                else { let e = S(r, "error"); if e.contains("كلمة السر") || e.contains("محاولات") { logout(e) } else { err = e } }
            }
        } catch { err = "تعذّر التحميل. تأكد من الاتصال بالإنترنت." }
        loading = false
    }
}

struct EditItem: Identifiable { let id = UUID(); let tab: CMTab; let item: [String: Any] }

struct EditSheet: View {
    @EnvironmentObject var store: AppStore
    let tab: CMTab
    let item: [String: Any]
    let pw: String
    let done: (Bool) -> Void
    let onAuthFail: (String) -> Void
    @State private var f: [String: String] = [:]
    @State private var gender = "m"
    @State private var kind = "announcement"
    @State private var pinned = false
    @State private var active = true
    @State private var opts: [String] = ["", "", "", ""]
    @State private var correct = 0
    @State private var err = ""
    @State private var busy = false
    @State private var confirmDel = false

    var isNew: Bool { I(item, "id") == 0 }

    func b(_ k: String) -> Binding<String> { Binding(get: { f[k] ?? "" }, set: { f[k] = $0 }) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) { form }
                    .padding(16)
            }
            .background(store.p.bg.ignoresSafeArea())
            .foregroundColor(store.p.txt)
            .navigationTitle(isNew ? "إضافة" : "تعديل")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("إلغاء") { done(false) } }
                ToolbarItem(placement: .confirmationAction) { Button(busy ? "…" : "حفظ") { Task { await save() } }.disabled(busy) }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear(perform: fill)
        .confirmationDialog("حذف هذا العنصر نهائياً؟", isPresented: $confirmDel, titleVisibility: .visible) {
            Button("حذف", role: .destructive) { Task { await del() } }
            Button("إلغاء", role: .cancel) {}
        }
    }

    @ViewBuilder var form: some View {
        switch tab {
        case .obituaries:
            FieldRow(label: "الاسم", text: b("name"))
            genderPicker
            FieldRow(label: "تاريخ الوفاة (سنة-شهر-يوم)", text: b("died_on"))
            FieldRow(label: "صلة القرابة", text: b("relation"))
            FieldRow(label: "مكان عزاء الرجال", text: b("men_place"))
            FieldRow(label: "أوقات عزاء الرجال", text: b("men_times"))
            FieldRow(label: "مكان عزاء النساء", text: b("women_place"))
            FieldRow(label: "أوقات عزاء النساء", text: b("women_times"))
            FieldRow(label: "الدفن", text: b("burial"))
            FieldRow(label: "ملاحظات", text: b("notes"), multi: true)
        case .announcements:
            Picker("", selection: $kind) { Text("إعلان").tag("announcement"); Text("مناسبة").tag("occasion") }
                .pickerStyle(.segmented).padding(.bottom, 10)
            FieldRow(label: "العنوان", text: b("title"))
            FieldRow(label: "التفاصيل", text: b("body"), multi: true)
            FieldRow(label: "المكان", text: b("place"))
            FieldRow(label: "التاريخ (سنة-شهر-يوم)", text: b("event_date"))
            FieldRow(label: "الوقت", text: b("event_time"))
            FieldRow(label: "ينتهي في (سنة-شهر-يوم، اختياري)", text: b("ends_on"))
            Toggle("تثبيت في الأعلى", isOn: $pinned).font(.system(size: 15, weight: .heavy)).padding(.bottom, 8)
        case .quiz_questions:
            FieldRow(label: "السؤال", text: b("question"), multi: true)
            ForEach(0..<opts.count, id: \.self) { i in
                HStack(spacing: 8) {
                    Button { correct = i } label: {
                        Image(systemName: correct == i ? "checkmark.circle.fill" : "circle").font(.system(size: 22)).foregroundColor(store.p.brown)
                    }
                    FieldRow(label: "الخيار \(i + 1)", text: Binding(get: { opts[i] }, set: { opts[i] = $0 }))
                }
            }
            Muted(text: "اضغط الدائرة بجانب الإجابة الصحيحة. الخيارات الفارغة لا تُحفظ.")
            FieldRow(label: "شرح الإجابة (اختياري)", text: b("explanation"), multi: true)
            Toggle("السؤال مفعّل", isOn: $active).font(.system(size: 15, weight: .heavy)).padding(.bottom, 8)
        case .fatiha_names:
            FieldRow(label: "الاسم", text: b("name"))
            genderPicker
            FieldRow(label: "تاريخ الإضافة (سنة-شهر-يوم)", text: b("added_on"))
            Muted(text: "يبقى الاسم سنة كاملة من تاريخ الإضافة ثم يُحذف تلقائياً.")
        }
        if !err.isEmpty { Text(err).font(.system(size: 14, weight: .bold)).foregroundColor(Palette.hex(0xb3261e)).padding(.vertical, 6) }
        Button { Task { await save() } } label: { Text(busy ? "جارِ الحفظ…" : "حفظ").frame(maxWidth: .infinity) }
            .buttonStyle(BrownButton()).disabled(busy).padding(.top, 8)
        if !isNew {
            Button { confirmDel = true } label: { Text("حذف").frame(maxWidth: .infinity) }
                .buttonStyle(BrownButton(ghost: true)).padding(.top, 10)
        }
    }

    var genderPicker: some View {
        Picker("", selection: $gender) { Text("ذكر").tag("m"); Text("أنثى").tag("f") }
            .pickerStyle(.segmented).padding(.bottom, 10)
    }

    func fill() {
        for (k, v) in item { if let s = v as? String { f[k] = s } else if let n = v as? NSNumber, !(v is Bool) { f[k] = n.stringValue } }
        gender = S(item, "gender").isEmpty ? "m" : S(item, "gender")
        kind = S(item, "kind").isEmpty ? "announcement" : S(item, "kind")
        pinned = (item["pinned"] as? Bool) ?? false
        active = (item["active"] as? Bool) ?? true
        if let o = item["options"] as? [String], !o.isEmpty { opts = o + Array(repeating: "", count: max(0, 4 - o.count)) }
        correct = I(item, "correct")
        if isNew {
            if tab == .obituaries { f["died_on"] = todayISO() }
            if tab == .fatiha_names { f["added_on"] = todayISO() }
        }
    }

    func payload() -> [String: Any] {
        var p: [String: Any] = [:]
        if !isNew { p["id"] = I(item, "id") }
        func put(_ ks: [String]) { for k in ks { p[k] = (f[k] ?? "").trimmingCharacters(in: .whitespacesAndNewlines) } }
        switch tab {
        case .obituaries: put(["name", "died_on", "relation", "men_place", "men_times", "women_place", "women_times", "burial", "notes"]); p["gender"] = gender
        case .announcements: put(["title", "body", "place", "event_date", "event_time", "ends_on"]); p["kind"] = kind; p["pinned"] = pinned
        case .quiz_questions:
            put(["question", "explanation"])
            var kept: [String] = []; var c = 0
            for (i, o) in opts.enumerated() {
                let t = o.trimmingCharacters(in: .whitespaces)
                if t.isEmpty { continue }
                if i == correct { c = kept.count }
                kept.append(t)
            }
            p["options"] = kept; p["correct"] = c; p["active"] = active
        case .fatiha_names: put(["name", "added_on"]); p["gender"] = gender
        }
        return p
    }

    func handle(_ r: [String: Any]) {
        busy = false
        if (r["ok"] as? Bool) == true { done(true); return }
        let e = S(r, "error").isEmpty ? "تعذّر الحفظ" : S(r, "error")
        if e.contains("كلمة السر") || e.contains("محاولات") { onAuthFail(e) } else { err = e }
    }

    func save() async {
        if tab == .quiz_questions, (payload()["options"] as? [String])?.count ?? 0 < 2 { err = "اكتب خيارين على الأقل"; return }
        busy = true; err = ""
        handle(await Cloud.rpcObj("mw_save", ["pw": pw, "tbl": tab.rawValue, "item": payload()]))
    }

    func del() async {
        busy = true; err = ""
        handle(await Cloud.rpcObj("mw_delete", ["pw": pw, "tbl": tab.rawValue, "item_id": I(item, "id")]))
    }
}

struct PwSheet: View {
    @EnvironmentObject var store: AppStore
    @Binding var pw: String
    let close: () -> Void
    @State private var a = ""
    @State private var b2 = ""
    @State private var err = ""
    @State private var busy = false
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                FieldRow(label: "كلمة السر الجديدة", text: $a, secure: true)
                FieldRow(label: "أعد كتابتها", text: $b2, secure: true)
                if !err.isEmpty { Text(err).font(.system(size: 14, weight: .bold)).foregroundColor(Palette.hex(0xb3261e)).padding(.bottom, 8) }
                Button { Task { await go() } } label: { Text(busy ? "…" : "حفظ كلمة السر").frame(maxWidth: .infinity) }
                    .buttonStyle(BrownButton()).disabled(busy)
                Spacer()
            }
            .padding(16)
            .background(store.p.bg.ignoresSafeArea())
            .foregroundColor(store.p.txt)
            .navigationTitle("تغيير كلمة السر").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("إلغاء") { close() } } }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
    func go() async {
        if a.count < 8 { err = "كلمة السر لازم تكون 8 أحرف على الأقل"; return }
        if a != b2 { err = "الكلمتان غير متطابقتين"; return }
        busy = true
        let r = await Cloud.rpcObj("mw_admin_change", ["pw": pw, "new_pw": a])
        busy = false
        if (r["ok"] as? Bool) == true { pw = a; KC.set(a); close() } else { err = S(r, "error").isEmpty ? "تعذّر الحفظ" : S(r, "error") }
    }
}
