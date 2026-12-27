import SwiftUI

struct MeaningInfo: Identifiable { let id = UUID(); let title: String; let body: String }

struct HomeView: View {
    @StateObject private var fatihaCloud = FatihaCloud.shared
    @StateObject private var occStore = OccStore.shared
    @EnvironmentObject var store: AppStore
    @Binding var path: [Route]
    @Binding var drawer: Bool

    @State private var viewKey: Double = 0
    @State private var pinned = false
    @State private var meaning: MeaningInfo? = nil
    @State private var showCity = false
    @State private var showDate = false
    @State private var showWorks = false
    @State private var showShortcuts = false
    @State private var pickDate = Date()
    @State private var now = Date()

    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var p: Palette { store.p }
    var z: CGFloat { CGFloat(store.s.zoom) }
    func F(_ s: CGFloat, _ w: Font.Weight = .bold) -> Font { .system(size: s * z, weight: w) }
    func N(_ s: CGFloat, _ w: Font.Weight = .bold) -> Font { .system(size: s * z, weight: w, design: .rounded).monospacedDigit() }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: 0) {
                    if let a = store.nearArea { nearBanner(a) }
                    cityButton
                    dateRow
                    Text(store.hijriStr(viewKey))
                        .font(F(16)).foregroundColor(p.hijri).padding(.bottom, 16)
                    nextCard
                    cards
                    fajrNote
                    grid
                    occasionCard
                    worksSection
                }
                .padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 24)
            }
            .background(p.bg)
            bottomBar
        }
        .background(p.hdr.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { if viewKey == 0 { viewKey = store.autoDateKey() } }
        .task { if !fatihaCloud.loaded { await fatihaCloud.refresh() } }
        .task { await occStore.refresh() }
        .onReceive(tick) { d in
            now = d
            let k = store.autoDateKey()
            if !pinned && k != viewKey { viewKey = k }
        }
        .onChange(of: store.s.area) { _ in viewKey = store.autoDateKey(); pinned = false }
        .sheet(item: $meaning) { m in
            SheetBody(title: m.title) { Text(m.body).font(.system(size: 17, weight: .semibold)).lineSpacing(8) }
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showCity) { citySheet.presentationDetents([.medium, .large]) }
        .sheet(isPresented: $showDate) { dateSheet.presentationDetents([.medium, .large]) }
        .sheet(isPresented: $showWorks) { worksSheet.presentationDetents([.medium, .large]) }
        .sheet(isPresented: $showShortcuts) { shortcutsSheet.presentationDetents([.medium, .large]) }
    }

    // ===== الترويسة =====
    var header: some View {
        ZStack {
            HStack {
                Button { withAnimation { drawer = true } } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "line.3.horizontal").font(.system(size: 24, weight: .bold))
                        Text(store.t("القائمة", "Menu")).font(.system(size: 20, weight: .heavy))
                    }.foregroundColor(.white)
                }
                Spacer()
                HStack(spacing: 14) {
                    Button { store.s.lang = store.en ? "ar" : "en" } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "translate").font(.system(size: 18))
                            Text(store.en ? "EN" : "AR").font(.system(size: 14, weight: .heavy))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.white.opacity(0.35), lineWidth: 1.5))
                    }
                    Button { store.s.theme = store.isDark ? "light" : "dark" } label: {
                        Image(systemName: store.isDark ? "moon.fill" : "sun.max.fill")
                            .font(.system(size: 26)).foregroundColor(.white)
                    }
                }
            }
            Image("Logo").resizable().scaledToFit().frame(width: 34, height: 50)
        }
        .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 10)
        .background(p.hdr)
    }

    func nearBanner(_ a: Area) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "location.fill").foregroundColor(p.ink2)
            Text(store.t("أنت الآن قرب ", "You are near ") + (store.en ? a.en : a.ar))
                .font(F(15)).foregroundColor(p.ink2)
            Spacer()
            Button { store.s.area = a.id; store.nearArea = nil; store.rescheduleNotifications() } label: {
                Text(store.t("اعرض مواقيتها", "Show times")).font(F(15)).foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 9).background(p.btn, in: RoundedRectangle(cornerRadius: 16))
            }
            Button { store.s.nearDismiss = a.id; store.nearArea = nil } label: {
                Image(systemName: "xmark").foregroundColor(p.muted)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(p.box, in: RoundedRectangle(cornerRadius: 18))
        .padding(.bottom, 14)
    }

    var cityButton: some View {
        Button { showCity = true } label: {
            HStack(spacing: 7) {
                Image(systemName: "mappin.and.ellipse")
                Text(store.loc().name)
                Image(systemName: "arrowtriangle.down.fill").font(.system(size: 10))
            }
            .font(F(16)).foregroundColor(p.ink2)
            .frame(maxWidth: .infinity)
        }
        .padding(.top, 4).padding(.bottom, 12)
    }

    func dateLabel(_ k: Double) -> String {
        let L = store.loc(), n = nowLoc(L)
        let tk = dkey(n.y, n.m, n.d)
        let f = fromKey(k)
        let en = store.en
        var pre = ""
        if k == tk { pre = store.t("اليوم", "Today") } else if k == tk + DAY_MS { pre = store.t("غداً", "Tomorrow") } else if k == tk - DAY_MS { pre = store.t("أمس", "Yesterday") }
        let main = en ? "\(WD_EN[f.wd].prefix(3)) \(f.d) \(MON_EN[f.m - 1].prefix(3)) \(f.y)" : "\(WD_AR[f.wd]) \(f.d) \(MON_AR[f.m - 1]) \(f.y)"
        _ = pre  // التطبيق الأصلي يعرض التاريخ بلا «اليوم/غداً/أمس»
        return main
        return en ? pre + ", " + main : pre + " " + main
    }

    var dateRow: some View {
        HStack {
            Button { viewKey -= DAY_MS; pinned = true } label: {
                Image(systemName: "chevron.backward").font(.system(size: 22, weight: .heavy)).foregroundColor(p.brown).padding(8)
            }
            Spacer()
            Button {
                let f = fromKey(viewKey)
                var c = DateComponents(); c.year = f.y; c.month = f.m; c.day = f.d; c.hour = 12
                pickDate = Calendar(identifier: .gregorian).date(from: c) ?? Date()
                showDate = true
            } label: {
                HStack(spacing: 6) {
                    Text(dateLabel(viewKey)).font(F(20, .heavy)).foregroundColor(p.txt).lineLimit(1).minimumScaleFactor(0.7)
                    Image(systemName: "arrowtriangle.down.fill").font(.system(size: 11)).foregroundColor(p.txt)
                }
            }
            Spacer()
            Button { viewKey += DAY_MS; pinned = true } label: {
                Image(systemName: "chevron.forward").font(.system(size: 22, weight: .heavy)).foregroundColor(p.brown).padding(8)
            }
        }
    }

    func cd(_ np: AppStore.Next) -> String {
        let s = max(0, Int((np.abs - now.timeIntervalSince1970 * 1000) / 1000))
        return String(format: "%02d:%02d:%02d", s / 3600, s % 3600 / 60, s % 60)
    }

    var nextCard: some View {
        let np = store.nextPrayer()
        let name = store.en ? PNAME_EN[np.id]! : PNAME[np.id]!
        return HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 6) {
                Text(store.t("الصلاة القادمة", "Next prayer")).font(F(15)).foregroundColor(Palette.hex(0xd9ccf0))
                Text(name).font(F(30, .heavy)).foregroundColor(.white).blurIn(key: name)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 8) {
                Text(store.fmt(np.min).t).font(N(42, .heavy)).foregroundColor(.white)
                    .environment(\.layoutDirection, .leftToRight)
                    .rollingDigits().animation(.spring(response: 0.4), value: np.min)
                HStack(spacing: 8) {
                    Text(store.t("بعد", "in")).font(F(16))
                    Text(cd(np)).font(N(16)).environment(\.layoutDirection, .leftToRight)
                        .rollingDigits().animation(.easeOut(duration: 0.3), value: cd(np))
                }.foregroundColor(.white)
            }
        }
        .padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 14)
        .background(p.dark, in: RoundedRectangle(cornerRadius: 24))
        .starBorder(24, p.gold)
        .padding(.bottom, 12)
    }

    var cards: some View {
        let t = store.times(viewKey)
        let np = store.nextPrayer()
        let sel = np.key == viewKey ? np.id : ""
        let items: [(String, Double, String)] = [("fajr", t.pFajr, "pfajr"), ("dhuhr", t.pDhuhr, "pdhuhr"), ("maghrib", t.pMaghrib, "pmaghrib")]
        return HStack(spacing: 9) {
            ForEach(Array(items.enumerated()), id: \.element.0) { idx, it in
                Button { meaning = prayerMeaning(it.2) } label: {
                    VStack(spacing: 6) {
                        HStack(alignment: .top, spacing: 1) {
                            Text(store.en ? PNAME_EN[it.0]! : PNAME[it.0]!).font(F(16, .heavy)).foregroundColor(p.brown)
                                .lineLimit(1).minimumScaleFactor(0.7)
                            if it.0 == "fajr" && store.times(viewKey).pFajr > store.times(viewKey).fajr { Text("*").font(F(14)).foregroundColor(p.brown) }
                        }
                        Text(store.fmt(it.1).t).font(N(29)).foregroundColor(p.txt)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12).padding(.bottom, 10).padding(.horizontal, 4)
                    .background(sel == it.0 ? p.sel : p.card, in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(sel == it.0 ? p.brown : p.line, lineWidth: sel == it.0 ? 2 : 1.5))
                }
                .staggerIn(idx)
            }
        }
    }

    func prayerMeaning(_ id: String) -> MeaningInfo {
        let S = store.s
        switch id {
        case "pfajr":
            let dly = Int(store.times(viewKey).pFajr - store.times(viewKey).fajr)
            return MeaningInfo(title: "صلاة الفجر", body: "وقت صلاة الصبح المعتمد في الجدول، وهو بعد وقت الأذان بـ \(dly) دقيقة للاحتياط.")
        case "pdhuhr": return MeaningInfo(title: "الظهرين", body: "وقت صلاتي الظهر والعصر، وهو زوال الشمس مضافاً إليه \(Int(S.dhuhrDelay)) دقيقة للاحتياط.")
        default:
            let b = S.maghribMode == "angle"
                ? "وقت صلاتي المغرب والعشاء بعد ذهاب الحمرة المشرقية، ويُحسب عند \(Int(S.maghribAngle)) درجات تحت الأفق."
                : "وقت صلاتي المغرب والعشاء بعد ذهاب الحمرة المشرقية، ويُحسب هنا بعد الغروب بـ \(Int(S.maghribMin)) دقيقة."
            return MeaningInfo(title: "العشائين", body: b)
        }
    }

    @ViewBuilder var fajrNote: some View {
        if store.times(viewKey).pFajr > store.times(viewKey).fajr {
            let n = Int(store.times(viewKey).pFajr - store.times(viewKey).fajr)
            let msg: String = store.en ? "* Fajr prayer is set \(n) minutes after the adhan as a precaution." : "* تم تأخير وقت صلاة الفجر عن وقت الأذان للاحتياط (\(n) دقيقة)."
            Text(msg)
                .font(F(11.5)).foregroundColor(p.hijri).multilineTextAlignment(.center)
                .padding(.vertical, 10).padding(.horizontal, 4)
        } else {
            Spacer().frame(height: 10)
        }
    }

    var grid: some View {
        let t = store.times(viewKey)
        let cols = Array(repeating: GridItem(.flexible(), spacing: 4), count: 3)
        return VStack(spacing: 8) {
            LazyVGrid(columns: cols, spacing: 12) {
                ForEach(Array(GRID.enumerated()), id: \.element.id) { gi, g in
                    Button { meaning = MeaningInfo(title: g.ar, body: MEANING[g.id] ?? "") } label: {
                        VStack(spacing: 3) {
                            Text(store.en ? g.en : g.ar).font(F(12)).foregroundColor(p.ink2).lineLimit(1).minimumScaleFactor(0.7)
                            let v = store.fmt(t.value(g.key))
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text(v.t).font(N(19.5)).foregroundColor(p.txt)
                                if !v.s.isEmpty { Text(v.s).font(F(11)).foregroundColor(p.ink2) }
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .staggerIn(gi + 3)
                }
            }
        }
        .padding(.top, 14).padding(.bottom, 10).padding(.horizontal, 6)
        .background(p.box, in: RoundedRectangle(cornerRadius: 20))
    }

    // ===== مناسبة اليوم (كما في التطبيق الأصلي: مناسبات اليوم فقط) =====
    var todayOccasions: [String] {
        let adj = store.s.hijriAdj
        let h = hijriParts(viewKey, adj: adj)
        let last = hijriParts(viewKey + DAY_MS, adj: adj).m != h.m
        return occasionsOn(h, lastDay: last)
    }

    @ViewBuilder var occasionCard: some View {
        let list = todayOccasions
        if !list.isEmpty {
            Button { path.append(.occasions) } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Text(store.t("مناسبة اليوم", "Today's occasion")).font(F(14.5)).foregroundColor(p.ink2).shiny()
                    ForEach(Array(list.enumerated()), id: \.offset) { oi, t in
                        Text((list.count > 1 ? "- " + t : t) as String).font(F(17.5, .heavy)).foregroundColor(p.txt)
                            .multilineTextAlignment(.leading).lineSpacing(6)
                            .fixedSize(horizontal: false, vertical: true)
                            .blurIn(delay: 0.15 * Double(oi), key: t)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18).padding(.vertical, 16)
                .background(p.box, in: RoundedRectangle(cornerRadius: 20))
            }
            .padding(.top, 12)
        }
    }

    // ===== أعمال اليوم =====
    func worksContext() -> (night: Bool, wd: Int) {
        let L = store.loc(), n = nowLoc(L)
        let tk = dkey(n.y, n.m, n.d)
        let t = Sun.dayTimes(n.y, n.m, n.d, L, store.s)
        if viewKey != store.autoDateKey() && pinned { return (false, fromKey(viewKey).wd) }
        if n.min >= t.maghrib { return (true, (fromKey(tk).wd + 1) % 7) }
        if n.min < t.fajr { return (true, fromKey(tk).wd) }
        return (false, fromKey(tk).wd)
    }

    var worksSection: some View {
        let c = worksContext()
        let list = worksList(night: c.night, wd: c.wd)
        let title = store.en ? (c.night ? "Deeds of the eve of " : "Deeds of ") + WD_EN[c.wd] : (c.night ? "أعمال ليلة " : "أعمال يوم ") + WD_AR[c.wd]
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                Image(systemName: c.night ? "moon.fill" : "calendar.badge.checkmark")
                Text(title)
            }
            .font(F(17, .heavy)).foregroundColor(p.brown)
            .padding(.horizontal, 6).padding(.top, 22).padding(.bottom, 12)

            HStack(spacing: 9) {
                chip(store.t("دعاء اليوم", "Today's dua")) { path.append(.text(list[0].ids)) }
                chip(store.t("زيارة اليوم", "Today's ziyara")) { path.append(.text(list[1].ids)) }
                chip(store.t("الكل", "All") + " (\(list.count))", icon: "list.bullet.rectangle", dark: true) { showWorks = true }
            }
            .padding(.bottom, 10)

            FlowLayout(spacing: 9) {
                ForEach(store.s.shortcuts, id: \.self) { k in
                    if let sc = shortcut(k) {
                        chip(sc.t, icon: sc.icon, expand: false) { path.append(sc.r) }
                    }
                }
                Button { showShortcuts = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus").foregroundColor(p.brown)
                        Text(store.t("اختصارات", "Shortcuts"))
                    }
                    .font(F(15)).foregroundColor(p.ink2)
                    .padding(.horizontal, 14).frame(height: 43)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(store.isDark ? Palette.hex(0x3a2f4f) : Palette.hex(0xd9cfe8), lineWidth: 1.5))
                }
            }
        }
    }

    func chip(_ title: String, icon: String? = nil, dark: Bool = false, expand: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let i = icon { Image(systemName: i).foregroundColor(dark ? .white : p.brown) }
                Text(title).lineLimit(1).minimumScaleFactor(0.75)
            }
            .font(F(15)).foregroundColor(dark ? .white : p.ink2)
            .padding(.horizontal, 14).frame(maxWidth: expand ? .infinity : nil).frame(height: 43)
            .background(dark ? p.btn : p.box, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    // ===== الشريط السفلي =====
    var tickerText: String {
        var pub: [String] = []
        for x in fatihaCloud.names {
            let pre: String = S(x, "gender") == "f" ? "المرحومة " : "المرحوم "
            pub.append(pre + S(x, "name"))
        }
        let n = pub + store.s.fatiha
        if n.isEmpty { return store.t("اضغط + لإهداء الفاتحة إلى أرواح موتاك", "Tap + to dedicate Al-Fatiha to your deceased loved ones") }
        return store.t("الفاتحة لـ ", "Al-Fatiha for: ") + n.joined(separator: "، ")
    }

    var bottomBar: some View {
        VStack(spacing: 0) {
            ShareLink(item: shareText()) {
                HStack(spacing: 10) {
                    Text(store.t("لدعم التطبيق، شاركه الآن مع", "Share the app with")).foregroundColor(Palette.hex(0xf8f4ff))
                    Text(store.t("أحبابك", "loved ones")).foregroundColor(p.gold)
                }
                .font(.system(size: 18, weight: .heavy))
                .frame(maxWidth: .infinity).frame(height: 50)
                .background(p.banner)
            }
            HStack(spacing: 8) {
                Button { path.append(.fatiha) } label: {
                    Text("+").font(.system(size: 18, weight: .heavy)).foregroundColor(p.hdr)
                        .frame(width: 24, height: 22).background(Color.white, in: RoundedRectangle(cornerRadius: 3))
                }
                .padding(.horizontal, 10)
                Marquee(text: tickerText, rtl: !store.en)
                    .frame(height: 22)
            }
            .padding(.top, 6).padding(.bottom, 4)
            .background(p.hdr)
        }
    }

    func shareText() -> String {
        let L = store.loc(), f = fromKey(viewKey), t = store.times(viewKey)
        func g(_ m: Double) -> String { let v = store.fmt(m); return v.t + (v.s.isEmpty ? "" : " " + v.s) }
        return "🕌 مواقيت الصلاة — \(L.name)\n\(WD_AR[f.wd]) \(f.d) \(MON_AR[f.m - 1]) \(f.y)\n\(store.hijriStr(viewKey))\n\nالإمساك / أذان الفجر: \(g(t.fajr))\nصلاة الفجر: \(g(t.pFajr))\nشروق الشمس: \(g(t.sunrise))\nالظهرين: \(g(t.pDhuhr))\nغروب الشمس: \(g(t.sunset))\nالعشائين: \(g(t.pMaghrib))\nمنتصف الليل: \(g(t.midnight))"
    }

    // ===== الأوراق =====
    var citySheet: some View {
        SheetBody(title: store.t("اختر المنطقة", "Choose area")) {
            VStack(spacing: 0) {
                ForEach(AREAS) { a in
                    OptRow(title: store.en ? a.en : a.ar, on: store.s.area == a.id) {
                        store.s.area = a.id; showCity = false; store.rescheduleNotifications()
                    }
                }
                OptRow(title: store.t("📍 استخدم موقعي الحالي", "📍 Use my current location"), on: store.s.area == "gps") {
                    showCity = false; store.locate(useGPS: true)
                }
            }
        }
    }

    var dateSheet: some View {
        SheetBody(title: store.t("اختر التاريخ", "Pick a date")) {
            VStack {
                DatePicker("", selection: $pickDate, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .environment(\.calendar, Calendar(identifier: .gregorian))
                    .tint(p.brown)
                Button {
                    let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: pickDate)
                    viewKey = dkey(c.year!, c.month!, c.day!); pinned = true; showDate = false
                } label: { Text(store.t("عرض", "Show")).frame(maxWidth: .infinity) }
                .buttonStyle(BrownButton())
                Button { viewKey = store.autoDateKey(); pinned = false; showDate = false } label: {
                    Text(store.t("العودة إلى اليوم", "Back to today")).frame(maxWidth: .infinity)
                }
                .buttonStyle(BrownButton(ghost: true))
            }
        }
    }

    var worksSheet: some View {
        let c = worksContext()
        let list = worksList(night: c.night, wd: c.wd)
        return SheetBody(title: (c.night ? "أعمال ليلة " : "أعمال يوم ") + WD_AR[c.wd]) {
            VStack(spacing: 0) {
                ForEach(Array(list.enumerated()), id: \.offset) { i, w in
                    ListRow(num: i + 1, title: w.t) { showWorks = false; path.append(.text(w.ids)) }
                }
                Text("النصوص من مفاتيح الجنان والباقيات الصالحات للشيخ عباس القمي.").font(.system(size: 13, weight: .semibold)).foregroundColor(p.muted)
            }
        }
    }

    var shortcutsSheet: some View {
        SheetBody(title: "الاختصارات") {
            VStack(spacing: 0) {
                ForEach(SHORTCUTS, id: \.0) { k, sc in
                    OptRow(title: sc.t, on: store.s.shortcuts.contains(k)) {
                        if store.s.shortcuts.contains(k) { store.s.shortcuts.removeAll { $0 == k } } else { store.s.shortcuts.append(k) }
                    }
                }
            }
        }
    }
}

// ===================== مكوّنات مشتركة =====================
struct SheetBody<C: View>: View {
    @EnvironmentObject var store: AppStore
    let title: String
    @ViewBuilder var content: () -> C
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(title).font(.system(size: 20, weight: .heavy)).foregroundColor(store.p.brown).padding(.top, 18)
                content()
            }
            .padding(.horizontal, 20).padding(.bottom, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(store.p.card)
        .environment(\.layoutDirection, store.en ? .leftToRight : .rightToLeft)
        .preferredColorScheme(store.isDark ? .dark : .light)
        .foregroundColor(store.p.txt)
    }
}

struct OptRow: View {
    @EnvironmentObject var store: AppStore
    let title: String
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                Text(title).font(.system(size: 17, weight: .bold)).foregroundColor(on ? store.p.brown : store.p.txt)
                Spacer()
                if on { Image(systemName: "checkmark").font(.system(size: 16, weight: .heavy)).foregroundColor(store.p.brown) }
            }
            .padding(.vertical, 14).padding(.horizontal, 4)
            .contentShape(Rectangle())
        }
        Divider().background(store.p.line)
    }
}

struct ListRow: View {
    @EnvironmentObject var store: AppStore
    var num: Int? = nil
    let title: String
    var sub: String? = nil
    var highlight = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if let n = num {
                    Text(String(n)).font(.system(size: 14, weight: .bold, design: .rounded)).foregroundColor(store.p.brown)
                        .frame(width: 34, height: 34).background(store.p.box, in: RoundedRectangle(cornerRadius: 11))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 16.5 * store.s.zoom, weight: .heavy)).foregroundColor(store.p.txt).multilineTextAlignment(.leading)
                    if let s = sub { Text(s).font(.system(size: 12.5, weight: .bold)).foregroundColor(store.p.muted).multilineTextAlignment(.leading) }
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.forward").font(.system(size: 14, weight: .bold)).foregroundColor(store.p.muted)
            }
            .padding(.vertical, 13).padding(.horizontal, 14)
            .background(highlight ? store.p.box : store.p.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(store.p.line, lineWidth: 1.5))
        }
        .padding(.bottom, 8)
    }
}

struct BrownButton: ButtonStyle {
    var ghost = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .heavy))
            .foregroundColor(ghost ? Palette.hex(0x5b3a9e) : .white)
            .padding(.horizontal, 18).padding(.vertical, 12)
            .background(ghost ? Palette.hex(0xeee8f7) : Palette.hex(0x5b3a9e), in: RoundedRectangle(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// شريط نص متحرك
struct Marquee: View {
    let text: String
    let rtl: Bool
    @State private var textW: CGFloat = 0
    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { tl in
                let w = geo.size.width
                let total = w + textW
                let speed: Double = 40 // نقطة في الثانية
                let tt = tl.date.timeIntervalSinceReferenceDate
                let off = total > 0 ? CGFloat((tt * speed).truncatingRemainder(dividingBy: Double(total))) : 0
                Text(text)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .fixedSize()
                    .background(GeometryReader { g in Color.clear.onAppear { textW = g.size.width }.onChange(of: text) { _ in textW = g.size.width } })
                    .offset(x: rtl ? (-textW + off) : (w - off))
                    .environment(\.layoutDirection, .leftToRight)
            }
        }
        .clipped()
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// تخطيط يلف العناصر على أسطر
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? 360
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, widest: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > maxW { y += rowH + spacing; x = 0; rowH = 0 }
            x += s.width + spacing
            rowH = max(rowH, s.height)
            widest = max(widest, x)
        }
        return CGSize(width: min(maxW, widest), height: y + rowH)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > bounds.width { y += rowH + spacing; x = 0; rowH = 0 }
            v.place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}
