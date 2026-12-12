import SwiftUI

struct MenuEntry: Identifiable {
    let id = UUID()
    var section: String? = nil
    var sectionEn: String? = nil
    var title: String = ""
    var en: String = ""
    var icon: String = ""
    var route: Route? = nil
    var sub: [(String, Route)] = []
    var badge: String? = nil
    var share = false
}

let MENU: [MenuEntry] = [
    MenuEntry(section: "الرئيسية", sectionEn: "Main"),
    MenuEntry(title: "الصفحة الرئيسية", en: "Home", icon: "house.fill"),
    MenuEntry(section: "القرآن والأدعية", sectionEn: "Quran & Duas"),
    MenuEntry(title: "القرآن الكريم", en: "Holy Quran", icon: "book.fill", route: .quran),
    MenuEntry(title: "الختمات", en: "Khatmas", icon: "square.grid.3x3", route: .khatma),
    MenuEntry(title: "أدعية وزيارات", en: "Duas & Ziyarat", icon: "book", sub: [
        ("كل الأقسام", .duas), ("الأدعية المشهورة", .duaHead(9)), ("دعوات أيام الأسبوع", .duaHead(6)), ("زيارات أيام الأسبوع", .duaHead(8)),
        ("التعقيبات", .duaHead(4)), ("المناجيات الخمس عشرة", .duaHead(11)), ("الزيارات", .duaSection(4)), ("أعمال الأشهر", .duaSection(3)),
    ]),
    MenuEntry(section: "العبادات", sectionEn: "Worship"),
    MenuEntry(title: "تعليم الصلاة", en: "Learn to pray", icon: "graduationcap", route: .learn, badge: "جديد"),
    MenuEntry(title: "البوصلة", en: "Compass", icon: "location.north.circle", sub: [("اتجاه القبلة", .qibla)]),
    MenuEntry(title: "عداد التسبيح", en: "Tasbih counter", icon: "circle.hexagongrid", sub: [("تسبيح الزهراء (ع)", .tasbih(true)), ("تسبيح حر", .tasbih(false))]),
    MenuEntry(title: "حاسبة قضاء الفرائض", en: "Qada calculator", icon: "plus.forwardslash.minus", route: .qada),
    MenuEntry(title: "عداد السجدات", en: "Sajda counter", icon: "dot.radiowaves.left.and.right", route: .sajda),
    MenuEntry(section: "المناسبات والفعاليات", sectionEn: "Occasions"),
    MenuEntry(title: "المناسبات الإسلامية", en: "Islamic occasions", icon: "calendar", route: .occasions),
    MenuEntry(title: "المسابقة الثقافية", en: "Quiz", icon: "gift.fill", route: .quiz),
    MenuEntry(section: "الخدمات", sectionEn: "Services"),
    MenuEntry(title: "اهداءات الفاتحة", en: "Fatiha dedications", icon: "megaphone.fill", route: .fatiha),
    MenuEntry(title: "الوفيات", en: "Obituaries", icon: "book.closed", route: .obituaries),
    MenuEntry(title: "الإعلانات والمناسبات", en: "Announcements & events", icon: "calendar.badge.clock", route: .announcements),
    MenuEntry(title: "إدارة المحتوى", en: "Content management", icon: "gearshape.fill", route: .admin),
    MenuEntry(section: "أخرى", sectionEn: "Other"),
    MenuEntry(title: "الملاحظات والاقتراحات", en: "Feedback", icon: "bubble.left", route: .feedback),
    MenuEntry(title: "إعدادات الأذان", en: "Adhan settings", icon: "gearshape.fill", route: .settings),
    MenuEntry(section: "نشر المواقيت", sectionEn: "Share times"),
    MenuEntry(share: true),
]

struct SearchHit: Identifiable { let id = UUID(); let t: String; let k: String; let r: Route? }

struct DrawerView: View {
    @EnvironmentObject var store: AppStore
    @Binding var path: [Route]
    @Binding var open: Bool
    @State private var q = ""
    @State private var expanded: Set<UUID> = []
    @State private var shareImage: Image? = nil

    var p: Palette { store.p }

    func go(_ r: Route?) {
        withAnimation { open = false }
        if let r = r { path = [r] } else { path = [] }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { store.s.zoom = max(0.85, store.s.zoom - 0.075) } label: { Image(systemName: "minus.magnifyingglass") }
                    .disabled(store.s.zoom <= 0.85)
                Spacer()
                Text(store.t("القائمة", "Menu")).font(.system(size: 24, weight: .heavy))
                Spacer()
                Button { store.s.zoom = min(1.3, store.s.zoom + 0.075) } label: { Image(systemName: "plus.magnifyingglass") }
                    .disabled(store.s.zoom >= 1.3)
            }
            .font(.system(size: 26)).foregroundColor(.white)
            .padding(.horizontal, 20).padding(.top, 26).padding(.bottom, 22)
            .background(p.hdr)

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundColor(p.muted)
                TextField(store.t("ابحث عن صفحة أو دعاء أو سورة", "Search a page, dua or surah"), text: $q)
                    .font(.system(size: 15, weight: .bold))
                    .autocorrectionDisabled()
            }
            .padding(.horizontal, 14).frame(height: 48)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(store.isDark ? Palette.hex(0x352a4a) : Palette.hex(0xd6cde6), lineWidth: 1.5))
            .padding(.horizontal, 10).padding(.top, 12).padding(.bottom, 8)

            ScrollView {
                if q.trimmingCharacters(in: .whitespaces).isEmpty { menuList } else { results }
            }
        }
        .background(p.card.ignoresSafeArea())
        .clipShape(UnevenCorners(r: 26, rtl: !store.en))
        .onAppear { shareImage = HomeShare.image(store) }
        .ignoresSafeArea(edges: .bottom)
    }

    var menuList: some View {
        LazyVStack(spacing: 0) {
            ForEach(MENU) { m in
                if let s = m.section {
                    Text(store.en ? (m.sectionEn ?? s) : s)
                        .font(.system(size: 17, weight: .heavy)).foregroundColor(p.brown)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20).padding(.vertical, 13)
                        .background(p.sec)
                        .overlay(Rectangle().frame(height: 1).foregroundColor(p.line), alignment: .bottom)
                } else if m.share {
                    shareRow
                } else if !m.sub.isEmpty {
                    Button {
                        if expanded.contains(m.id) { expanded.remove(m.id) } else { expanded.insert(m.id) }
                    } label: {
                        item(m.icon, store.en ? m.en : m.title, chevron: expanded.contains(m.id) ? "chevron.up" : "chevron.down")
                    }
                    if expanded.contains(m.id) {
                        ForEach(Array(m.sub.enumerated()), id: \.offset) { _, s in
                            Button { go(s.1) } label: {
                                Text(s.0).font(.system(size: 16, weight: .bold)).foregroundColor(p.txt)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.leading, 58).padding(.trailing, 20).padding(.vertical, 13)
                                    .background(p.sec)
                                    .overlay(Rectangle().frame(height: 1).foregroundColor(p.line), alignment: .bottom)
                            }
                        }
                    }
                } else {
                    Button { go(m.route) } label: { item(m.icon, store.en ? m.en : m.title, badge: m.badge) }
                }
            }
        }
        .padding(.bottom, 30)
    }

    func item(_ icon: String, _ title: String, badge: String? = nil, chevron: String? = nil) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 21)).foregroundColor(p.brown).frame(width: 28)
            Text(title).font(.system(size: 18, weight: .heavy)).foregroundColor(p.txt)
            if let b = badge {
                Text(store.en ? "New" : b).font(.system(size: 12.5, weight: .heavy)).foregroundColor(.white)
                    .padding(.horizontal, 12).padding(.vertical, 5).background(Palette.hex(0xb45309), in: RoundedRectangle(cornerRadius: 12))
            }
            Spacer()
            if let c = chevron { Image(systemName: c).foregroundColor(p.muted) }
        }
        .padding(.horizontal, 20).padding(.vertical, 13)
        .contentShape(Rectangle())
        .overlay(Rectangle().frame(height: 1).foregroundColor(p.line), alignment: .bottom)
    }

    var shareRow: some View {
        let txt = HomeShare.text(store)
        return HStack(spacing: 10) {
            Button {
                let enc = txt.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                if let u = URL(string: "whatsapp://send?text=" + enc), UIApplication.shared.canOpenURL(u) {
                    UIApplication.shared.open(u)
                } else if let u = URL(string: "https://wa.me/?text=" + enc) { UIApplication.shared.open(u) }
            } label: { shareBtn("bubble.left.and.bubble.right.fill", store.t("واتساب", "WhatsApp"), Palette.hex(0x25D366)) }
            if let img = shareImage {
                ShareLink(item: img, preview: SharePreview("مواقيت الصلاة", image: img)) {
                    shareBtn("camera.fill", store.t("انستغرام", "Instagram"), p.txt)
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 16)
    }

    func shareBtn(_ icon: String, _ t: String, _ c: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(c).font(.system(size: 20))
            Text(t).font(.system(size: 16, weight: .bold)).foregroundColor(p.txt)
        }
        .padding(.horizontal, 18).padding(.vertical, 10)
        .background(p.sec, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.hex(0xd6cde6), lineWidth: 1.5))
    }

    var hits: [SearchHit] {
        let qq = norm(q.trimmingCharacters(in: .whitespaces))
        var res: [SearchHit] = []
        for m in MENU where !m.title.isEmpty {
            if norm(m.title + " " + m.en).contains(qq) { res.append(SearchHit(t: m.title, k: "صفحة", r: m.route)) }
            for s in m.sub where norm(s.0).contains(qq) { res.append(SearchHit(t: s.0, k: "صفحة", r: s.1)) }
        }
        if qq.count >= 2 {
            for (i, s) in Content.shared.quran.enumerated() where norm(s.name).contains(qq) {
                res.append(SearchHit(t: "سورة " + s.name, k: "سورة", r: .surah(i + 1)))
            }
            for t in Content.shared.sortedTexts where norm(t.title).contains(qq) {
                res.append(SearchHit(t: t.title, k: t.head.components(separatedBy: "—").first?.trimmingCharacters(in: .whitespaces) ?? "", r: .text([t.id])))
                if res.count > 80 { break }
            }
        }
        return Array(res.prefix(80))
    }

    var results: some View {
        let h = hits
        return LazyVStack(spacing: 0) {
            if h.isEmpty {
                Text("لا توجد نتائج").font(.system(size: 14, weight: .bold)).foregroundColor(p.muted).padding(20)
            }
            ForEach(h) { r in
                Button { go(r.r) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.t).font(.system(size: 16, weight: .heavy)).foregroundColor(p.txt).multilineTextAlignment(.leading)
                        Text(r.k).font(.system(size: 12, weight: .bold)).foregroundColor(p.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20).padding(.vertical, 12)
                    .overlay(Rectangle().frame(height: 1).foregroundColor(p.line), alignment: .bottom)
                }
            }
        }
    }
}

struct UnevenCorners: Shape {
    var r: CGFloat
    var rtl: Bool
    func path(in rect: CGRect) -> Path {
        // زوايا مدورة في الجهة الداخلية للقائمة
        let corners: UIRectCorner = rtl ? [.topLeft, .bottomLeft] : [.topRight, .bottomRight]
        return Path(UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: r, height: r)).cgPath)
    }
}

// ===================== مشاركة المواقيت =====================
enum HomeShare {
    static func text(_ store: AppStore) -> String {
        let k = store.autoDateKey()
        let L = store.loc(), f = fromKey(k), t = store.times(k)
        func g(_ m: Double) -> String { let v = store.fmt(m); return v.t + (v.s.isEmpty ? "" : " " + v.s) }
        return "🕌 مواقيت الصلاة — \(L.name)\n\(WD_AR[f.wd]) \(f.d) \(MON_AR[f.m - 1]) \(f.y)\n\(store.hijriStr(k))\n\nالإمساك / أذان الفجر: \(g(t.fajr))\nصلاة الفجر: \(g(t.pFajr))\nشروق الشمس: \(g(t.sunrise))\nالظهرين: \(g(t.pDhuhr))\nغروب الشمس: \(g(t.sunset))\nالعشائين: \(g(t.pMaghrib))\nمنتصف الليل: \(g(t.midnight))"
    }

    @MainActor static func image(_ store: AppStore) -> Image? {
        let r = ImageRenderer(content: TimesCard(store: store).frame(width: 1080, height: 1920))
        r.scale = 1
        guard let ui = r.uiImage else { return nil }
        return Image(uiImage: ui)
    }
}

struct TimesCard: View {
    let store: AppStore
    var body: some View {
        let k = store.autoDateKey()
        let L = store.loc(), f = fromKey(k), t = store.times(k)
        let rows: [(String, Double)] = [("الإمساك / أذان الفجر", t.fajr), ("صلاة الفجر", t.pFajr), ("شروق الشمس", t.sunrise), ("الظهرين", t.pDhuhr), ("غروب الشمس", t.sunset), ("العشائين", t.pMaghrib), ("منتصف الليل", t.midnight)]
        return VStack(spacing: 0) {
            VStack(spacing: 20) {
                Text("مواقيت الصلاة").font(.system(size: 78, weight: .heavy)).foregroundColor(.white)
                Text(L.name).font(.system(size: 46, weight: .bold)).foregroundColor(Palette.hex(0xe4d9f5))
            }
            .frame(maxWidth: .infinity).frame(height: 330).background(Palette.hex(0x5b3a9e))
            Text("\(WD_AR[f.wd]) \(f.d) \(MON_AR[f.m - 1]) \(f.y)" as String).font(.system(size: 60, weight: .heavy)).foregroundColor(Palette.hex(0x221a33)).padding(.top, 70)
            Text(store.hijriStr(k)).font(.system(size: 46, weight: .bold)).foregroundColor(Palette.hex(0x5b3a9e)).padding(.top, 14).padding(.bottom, 40)
            ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                let main = i == 1 || i == 3 || i == 5
                let v = store.fmt(row.1)
                HStack {
                    Text(row.0).font(.system(size: 50, weight: .heavy))
                    Spacer()
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        Text(v.s).font(.system(size: 36, weight: .bold))
                        Text(v.t).font(.system(size: 64, weight: .heavy, design: .rounded))
                    }
                }
                .foregroundColor(main ? .white : Palette.hex(0x3d2670))
                .padding(.horizontal, 50).frame(height: 135)
                .background(main ? Palette.hex(0x3d2670) : Palette.hex(0xeee8f7), in: RoundedRectangle(cornerRadius: 36))
                .padding(.horizontal, 70).padding(.bottom, 30)
            }
            Spacer()
            Text("* صلاة الفجر بعد الأذان بـ \(Int(store.s.fajrDelay)) دقيقة للاحتياط" as String).font(.system(size: 34, weight: .bold)).foregroundColor(Palette.hex(0x7a6e90)).padding(.bottom, 80)
        }
        .frame(width: 1080, height: 1920)
        .background(Palette.hex(0xf6f3fb))
        .environment(\.layoutDirection, .rightToLeft)
    }
}
