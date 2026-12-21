import SwiftUI

// ===================== هيكل الصفحة =====================
struct Page<C: View>: View {
    @EnvironmentObject var store: AppStore
    let title: String
    var showSize = false
    @ViewBuilder var content: () -> C
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) { content() }
                .padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 40)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(store.p.bg.ignoresSafeArea())
        .foregroundColor(store.p.txt)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showSize {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { store.s.readerScale = min(1.6, store.s.readerScale + 0.1) } label: { Image(systemName: "textformat.size.larger") }
                    Button { store.s.readerScale = max(0.75, store.s.readerScale - 0.1) } label: { Image(systemName: "textformat.size.smaller") }
                }
            }
        }
    }
}

struct Muted: View {
    @EnvironmentObject var store: AppStore
    let text: String
    var center = false
    var body: some View {
        Text(text).font(.system(size: 13.5, weight: .bold)).foregroundColor(store.p.muted).lineSpacing(6)
            .multilineTextAlignment(center ? .center : .leading)
            .frame(maxWidth: .infinity, alignment: center ? .center : .leading)
            .padding(.vertical, 8)
    }
}

struct BoxV<C: View>: View {
    @EnvironmentObject var store: AppStore
    @ViewBuilder var content: () -> C
    var body: some View {
        VStack(alignment: .leading, spacing: 8) { content() }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(store.p.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(store.p.line, lineWidth: 1.5))
            .padding(.bottom, 10)
    }
}

struct SearchField: View {
    @EnvironmentObject var store: AppStore
    let placeholder: String
    @Binding var text: String
    var body: some View {
        TextField(placeholder, text: $text)
            .font(.system(size: 16, weight: .bold))
            .autocorrectionDisabled()
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(store.p.card, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(store.p.line, lineWidth: 1.5))
            .padding(.bottom, 12)
    }
}

// ===================== القرآن =====================
struct QuranListView: View {
    @EnvironmentObject var store: AppStore
    @State private var q = ""
    var body: some View {
        let Q = Content.shared.quran
        let qq = norm(q)
        Page(title: "القرآن الكريم") {
            SearchField(placeholder: "ابحث عن سورة", text: $q)
            if store.s.lastSurah > 0 && store.s.lastSurah <= Q.count {
                NavigationLink(value: Route.surah(store.s.lastSurah)) {
                    RowLabel(num: store.s.lastSurah, title: "متابعة القراءة: سورة \(Q[store.s.lastSurah - 1].name)", highlight: true)
                }
            }
            LazyVStack(spacing: 0) {
                ForEach(Array(Q.enumerated()), id: \.offset) { i, s in
                    if qq.isEmpty || norm(s.name).contains(qq) {
                        NavigationLink(value: Route.surah(i + 1)) {
                            RowLabel(num: i + 1, title: "سورة \(s.name)", sub: "\(s.kind) · \(s.ayat.count) آية")
                        }
                    }
                }
            }
        }
    }
}

struct RowLabel: View {
    @EnvironmentObject var store: AppStore
    var num: Int? = nil
    let title: String
    var sub: String? = nil
    var highlight = false
    var body: some View {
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
        .padding(.bottom, 8)
    }
}

struct SurahView: View {
    @EnvironmentObject var store: AppStore
    let n: Int
    var body: some View {
        let Q = Content.shared.quran
        let idx = max(1, min(114, n))
        let s: Surah = Q[idx - 1]
        let size: Double = 25.0 * store.s.readerScale
        let title: String = "سورة \(s.name)"
        let header: String = "سورة \(s.name) · \(s.kind) · آياتها \(s.ayat.count)"
        let attr: AttributedString = surahText(s, size: size)
        Page(title: title, showSize: true) {
            Text(header)
                .font(.system(size: 16, weight: .heavy)).foregroundColor(store.p.brown)
                .frame(maxWidth: .infinity).padding(12)
                .background(store.p.box, in: RoundedRectangle(cornerRadius: 16)).padding(.bottom, 10)
            if idx != 1 && idx != 9 {
                Text("بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ").font(.custom("AmiriQuran-Regular", size: size)).foregroundColor(store.p.brown)
                    .frame(maxWidth: .infinity).padding(.bottom, 14)
            }
            Text(attr)
                .lineSpacing(size * 0.9)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                if idx > 1 { NavigationLink(value: Route.surah(idx - 1)) { Text("السورة السابقة") }.buttonStyle(BrownButton(ghost: true)) }
                Spacer()
                if idx < 114 { NavigationLink(value: Route.surah(idx + 1)) { Text("السورة التالية") }.buttonStyle(BrownButton()) }
            }
            .padding(.top, 20)
            Muted(text: "نص المصحف بالرسم العثماني من موسوعة القرآن الكريم (QuranEnc) عبر حزمة quran-json.")
        }
        .onAppear { store.s.lastSurah = idx }
    }

    func surahText(_ s: Surah, size: Double) -> AttributedString {
        var out = AttributedString()
        for (i, v) in s.ayat.enumerated() {
            var a = AttributedString(v + " ")
            a.font = .custom("AmiriQuran-Regular", size: size)
            a.foregroundColor = store.p.txt
            let num: String = arabicDigits(i + 1)
            var m = AttributedString("﴿\(num)﴾ ")
            m.font = .custom("AmiriQuran-Regular", size: size)
            m.foregroundColor = store.p.brown
            out += a
            out += m
        }
        return out
    }
}

// ===================== الأدعية =====================
struct DuasView: View {
    @EnvironmentObject var store: AppStore
    @State private var q = ""
    var body: some View {
        let qq = norm(q.trimmingCharacters(in: .whitespaces))
        Page(title: "أدعية وزيارات") {
            SearchField(placeholder: "ابحث في عناوين الأدعية والزيارات", text: $q)
            if qq.count < 2 {
                ForEach(Content.shared.sections, id: \.id) { s in
                    NavigationLink(value: Route.duaSection(s.id)) { RowLabel(title: s.title, sub: "\(s.sub) · \(s.heads.count) فصل") }
                }
            } else {
                let res = Content.shared.sortedTexts.filter { norm($0.title).contains(qq) }.prefix(80)
                if res.isEmpty { Muted(text: "لا توجد نتائج") }
                LazyVStack(spacing: 0) {
                    ForEach(Array(res), id: \.id) { t in
                        NavigationLink(value: Route.text([t.id])) {
                            RowLabel(title: t.title, sub: t.head.components(separatedBy: "—").first ?? "")
                        }
                    }
                }
            }
        }
    }
}

struct DuaSectionView: View {
    let id: Int
    var body: some View {
        let s = Content.shared.sections.first { $0.id == id }
        Page(title: s?.title.components(separatedBy: "—").last?.trimmingCharacters(in: .whitespaces) ?? "") {
            ForEach(s?.heads ?? [], id: \.id) { h in
                NavigationLink(value: Route.duaHead(h.id)) { RowLabel(title: h.title, sub: "\(h.texts.count) نص") }
            }
        }
    }
}

struct DuaHeadView: View {
    let id: Int
    var body: some View {
        let h = Content.shared.head(id)
        Page(title: h?.title.components(separatedBy: "—").last?.trimmingCharacters(in: .whitespaces) ?? "") {
            LazyVStack(spacing: 0) {
                ForEach(h?.texts ?? [], id: \.id) { t in
                    NavigationLink(value: Route.text([t.id])) { RowLabel(title: t.title) }
                }
            }
        }
    }
}

struct TextReaderView: View {
    @EnvironmentObject var store: AppStore
    let ids: [Int]
    var body: some View {
        let idx = Content.shared.index
        let items = ids.compactMap { idx[$0] }
        let first = items.first
        let title: String = {
            guard let f = first else { return "غير موجود" }
            if items.count > 1 && items[1].title == "الأول" { return f.head.components(separatedBy: "—").last?.trimmingCharacters(in: .whitespaces) ?? f.title }
            return f.title
        }()
        let size = 22 * store.s.readerScale
        Page(title: title, showSize: true) {
            if let f = first { Muted(text: f.sec) }
            LazyVStack(alignment: .leading, spacing: 14) {
                ForEach(Array(items.enumerated()), id: \.offset) { j, t in
                    if j > 0 && items.count > 1 {
                        Text(t.title).font(.system(size: 19, weight: .heavy)).foregroundColor(store.p.brown).padding(.top, 12)
                    }
                    ForEach(Array(t.body.components(separatedBy: "\n").enumerated()), id: \.offset) { _, para in
                        if !para.trimmingCharacters(in: .whitespaces).isEmpty {
                            Text(para).font(.custom("Amiri-Regular", size: size)).lineSpacing(size * 0.75)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
            Muted(text: "المصدر: مفاتيح الجنان والباقيات الصالحات — الشيخ عباس القمي.")
        }
    }
}

// ===================== القبلة =====================
struct QiblaView: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        let L = store.loc()
        let K = (lat: 21.4225, lng: 39.8262)
        let p1 = L.lat * D2R, p2 = K.lat * D2R, dl = (K.lng - L.lng) * D2R
        let qRaw = atan2(sin(dl) * cos(p2), cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(dl)) * R2D
        let q = (qRaw + 360).truncatingRemainder(dividingBy: 360)
        let dist = 6371 * acos(sin(p1) * sin(p2) + cos(p1) * cos(p2) * cos(dl))
        let hd = store.heading
        let distText: String = "\(L.name) · المسافة إلى الكعبة نحو \(Int(dist.rounded())) كم"
        Page(title: "اتجاه القبلة") {
            ZStack {
                Circle().fill(store.p.card).overlay(Circle().stroke(store.p.line, lineWidth: 3))
                ForEach(0..<72, id: \.self) { i in
                    Rectangle().fill(store.p.muted)
                        .frame(width: i % 18 == 0 ? 3 : 1.4, height: i % 18 == 0 ? 18 : (i % 2 == 1 ? 4 : 10))
                        .offset(y: -122 + (i % 18 == 0 ? 9 : (i % 2 == 1 ? 2 : 5)))
                        .rotationEffect(.degrees(Double(i) * 5))
                }
                Text("N").font(.system(size: 20, weight: .heavy)).foregroundColor(Palette.hex(0xb3261e)).offset(y: -92)
                ZStack {
                    Triangle().fill(store.p.brown).frame(width: 22, height: 95).offset(y: -47)
                    RoundedRectangle(cornerRadius: 3).fill(Palette.hex(0x221a33)).frame(width: 24, height: 24).offset(y: -101)
                    Rectangle().fill(Palette.hex(0xd4af37)).frame(width: 24, height: 4).offset(y: -105)
                }
                .rotationEffect(.degrees(q))
                Circle().fill(store.p.brown).frame(width: 16, height: 16)
            }
            .frame(width: 270, height: 270)
            .rotationEffect(.degrees(-(hd ?? 0)))
            .animation(.linear(duration: 0.15), value: hd)
            .environment(\.layoutDirection, .leftToRight)
            .frame(maxWidth: .infinity).padding(.vertical, 16)

            BoxV {
                Text("زاوية القبلة من الشمال الجغرافي").font(.system(size: 15, weight: .bold)).foregroundColor(store.p.muted).frame(maxWidth: .infinity)
                Text(String(format: "%.1f°", q)).font(.system(size: 40, weight: .heavy, design: .rounded)).foregroundColor(store.p.brown)
                    .environment(\.layoutDirection, .leftToRight).frame(maxWidth: .infinity)
                Text(distText)
                    .font(.system(size: 13.5, weight: .bold)).foregroundColor(store.p.muted).frame(maxWidth: .infinity)
            }
            if let h = hd {
                let diff = ((q - h) + 540).truncatingRemainder(dividingBy: 360) - 180
                let turn: String = abs(diff) < 4 ? "✓ أنت الآن باتجاه القبلة" : "استدر \(Int(abs(diff).rounded()))° \(diff > 0 ? "يميناً" : "يساراً")"
                Text(turn)
                    .font(.system(size: 18, weight: .heavy)).foregroundColor(abs(diff) < 4 ? Palette.hex(0x2f7d4f) : store.p.txt)
                    .frame(maxWidth: .infinity)
            } else {
                Muted(text: "ضع الهاتف أفقياً بعيداً عن المعادن، ثم وجّهه حتى يشير السهم البني إلى الأعلى.", center: true)
            }
        }
        .onAppear { store.startHeading() }
        .onDisappear { store.stopHeading() }
    }
}

struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

// ===================== التسبيح =====================
struct BigCounter: View {
    @EnvironmentObject var store: AppStore
    let count: String
    let label: String
    let pct: Double
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(store.p.dark).shadow(color: Palette.hex(0x3d2670).opacity(0.25), radius: 15, y: 10)
                Circle().stroke(Color.white.opacity(0.15), lineWidth: 7).padding(8)
                Circle().trim(from: 0, to: max(0, min(1, pct))).stroke(Palette.hex(0xecd9a6), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90)).padding(8)
                VStack(spacing: 4) {
                    Text(count).font(.system(size: 64, weight: .heavy, design: .rounded))
                    Text(label).font(.system(size: 18, weight: .heavy))
                }
                .foregroundColor(.white)
            }
            .frame(width: 240, height: 240)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity).padding(.vertical, 20)
    }
}

func haptic(_ strong: Bool) {
    let g = UIImpactFeedbackGenerator(style: strong ? .heavy : .light)
    g.impactOccurred()
    if strong { DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { g.impactOccurred() } }
}

struct TasbihView: View {
    @EnvironmentObject var store: AppStore
    let zahra: Bool
    let Z: [(String, Int)] = [("الله أكبر", 34), ("الحمد لله", 33), ("سبحان الله", 33)]

    var body: some View {
        let st = store.s.tasbih
        var lbl = "", cnt = 0, pct = 0.0, sub = ""
        if zahra {
            var r = st.z, i = 0
            while i < 2 && r >= Z[i].1 { r -= Z[i].1; i += 1 }
            if st.z >= 100 { lbl = "تقبّل الله"; cnt = 100 } else { lbl = Z[i].0; cnt = r }
            pct = Double(st.z) / 100
            sub = "المجموع \(st.z) من 100"
        } else {
            lbl = "سبحان الله"; cnt = st.free
            if st.target > 0 {
                let m = st.free % st.target
                pct = Double(m == 0 && st.free > 0 ? st.target : m) / Double(st.target)
                sub = "الهدف \(st.target) · الدورات \(st.free / st.target)"
            } else { sub = "بلا هدف" }
        }
        return Page(title: zahra ? "تسبيح الزهراء (ع)" : "عداد التسبيح") {
            if zahra {
                Muted(text: "الله أكبر ٣٤ مرة، ثم الحمد لله ٣٣ مرة، ثم سبحان الله ٣٣ مرة.", center: true)
            } else {
                HStack(spacing: 8) {
                    ForEach([33, 100, 1000, 0], id: \.self) { v in
                        Button { store.s.tasbih.target = v } label: {
                            Text(v == 0 ? "∞" : String(v)).font(.system(size: 14, weight: .heavy))
                                .foregroundColor(st.target == v ? .white : store.p.ink2)
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .background(st.target == v ? store.p.btn : store.p.box, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            BigCounter(count: String(cnt), label: lbl, pct: pct) {
                if zahra {
                    if store.s.tasbih.z < 100 { store.s.tasbih.z += 1 }
                    let z = store.s.tasbih.z
                    haptic(z == 34 || z == 67 || z == 100)
                } else {
                    store.s.tasbih.free += 1
                    let t = store.s.tasbih
                    haptic(t.target > 0 && t.free % t.target == 0)
                }
            }
            Muted(text: sub, center: true)
            Button { if zahra { store.s.tasbih.z = 0 } else { store.s.tasbih.free = 0 } } label: { Text("تصفير") }
                .buttonStyle(BrownButton(ghost: true)).frame(maxWidth: .infinity)
        }
    }
}

struct SajdaView: View {
    @EnvironmentObject var store: AppStore
    var today: String { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX"); return f.string(from: Date()) }
    var body: some View {
        Page(title: "عداد السجدات") {
            Muted(text: "اضغط على الدائرة مع كل سجدة.", center: true)
            BigCounter(count: String(store.s.sajda.today), label: "سجدة اليوم", pct: 0) {
                store.s.sajda.today += 1; store.s.sajda.total += 1; haptic(false)
            }
            Muted(text: "المجموع الكلي: \(store.s.sajda.total)", center: true)
            HStack(spacing: 10) {
                Button { if store.s.sajda.today > 0 { store.s.sajda.today -= 1; store.s.sajda.total -= 1 } } label: { Text("− تراجع") }
                    .buttonStyle(BrownButton(ghost: true))
                Button { store.s.sajda.total -= store.s.sajda.today; store.s.sajda.today = 0 } label: { Text("تصفير اليوم") }
                    .buttonStyle(BrownButton(ghost: true))
            }
            .frame(maxWidth: .infinity)
        }
        .onAppear { if store.s.sajda.day != today { store.s.sajda.day = today; store.s.sajda.today = 0 } }
    }
}

// ===================== قضاء الفرائض =====================
struct QadaView: View {
    @EnvironmentObject var store: AppStore
    @State private var y = ""
    @State private var m = ""
    @State private var d = ""
    @State private var fast = false
    @State private var confirmReset = false
    let P: [(WritableKeyPath<QadaState, Int>, String)] = [(\.fajr, "الصبح"), (\.dhuhr, "الظهر"), (\.asr, "العصر"), (\.maghrib, "المغرب"), (\.isha, "العشاء"), (\.fast, "صيام")]

    var body: some View {
        Page(title: "حاسبة قضاء الفرائض") {
            BoxV {
                Text("احسب ما فاتك").font(.system(size: 17, weight: .heavy))
                HStack(spacing: 8) {
                    numField("سنوات", $y); numField("أشهر", $m); numField("أيام", $d)
                }
                Toggle(isOn: $fast) { Text("أضف صيام شهر رمضان لكل سنة").font(.system(size: 14, weight: .bold)) }.tint(store.p.btn)
                Button {
                    let yy = Int(y) ?? 0, mm = Int(m) ?? 0, dd = Int(d) ?? 0
                    let days = yy * 354 + mm * 30 + dd
                    if days == 0 { store.showToast("أدخل المدة أولاً"); return }
                    store.s.qada.fajr += days; store.s.qada.dhuhr += days; store.s.qada.asr += days
                    store.s.qada.maghrib += days; store.s.qada.isha += days
                    if fast { store.s.qada.fast += yy * 30 }
                    store.showToast("أُضيف \(days) يوماً")
                } label: { Text("إضافة إلى ما عليّ").frame(maxWidth: .infinity) }
                .buttonStyle(BrownButton())
                Muted(text: "الحساب تقريبي: السنة 354 يوماً هجرياً والشهر 30 يوماً. للتكليف والكفارات راجع رسالة مرجعك.")
            }
            ForEach(P, id: \.1) { k, n in
                BoxV {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(n).font(.system(size: 17, weight: .heavy))
                            Text("المتبقي").font(.system(size: 13, weight: .bold)).foregroundColor(store.p.muted)
                        }
                        Spacer()
                        Stepperish(value: store.s.qada[keyPath: k], onPlus: { store.s.qada[keyPath: k] += 1 }, onMinus: {
                            if store.s.qada[keyPath: k] > 0 { store.s.qada[keyPath: k] -= 1; store.showToast("تقبّل الله") }
                        })
                    }
                }
            }
            Button { confirmReset = true } label: { Text("تصفير الكل").frame(maxWidth: .infinity) }.buttonStyle(BrownButton(ghost: true))
        }
        .confirmationDialog("تصفير كل الأعداد؟", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("تصفير", role: .destructive) { store.s.qada = QadaState() }
            Button("إلغاء", role: .cancel) {}
        }
    }

    func numField(_ ph: String, _ b: Binding<String>) -> some View {
        TextField(ph, text: b).keyboardType(.numberPad)
            .font(.system(size: 16, weight: .bold))
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(store.p.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(store.p.line, lineWidth: 1.5))
    }
}

struct Stepperish: View {
    @EnvironmentObject var store: AppStore
    let value: Int
    let onPlus: () -> Void
    let onMinus: () -> Void
    var body: some View {
        HStack(spacing: 8) {
            Button(action: onPlus) { Text("+").stepBtn(store) }
            Text(String(value)).font(.system(size: 17, weight: .bold, design: .rounded)).frame(minWidth: 32)
            Button(action: onMinus) { Text("−").stepBtn(store) }
        }
    }
}

extension Text {
    func stepBtn(_ store: AppStore) -> some View {
        self.font(.system(size: 18, weight: .heavy)).foregroundColor(store.p.brown)
            .frame(width: 34, height: 34).background(store.p.box, in: RoundedRectangle(cornerRadius: 11))
    }
}

// ===================== الختمة =====================
struct KhatmaView: View {
    @EnvironmentObject var store: AppStore
    @Binding var path: [Route]
    var body: some View {
        let st = store.s.khatma
        Page(title: "الختمة") {
            BoxV {
                Text("الأجزاء المقروءة في الختمة الحالية").font(.system(size: 13.5, weight: .bold)).foregroundColor(store.p.muted).frame(maxWidth: .infinity)
                Text("\(st.done.count) / 30" as String).font(.system(size: 38, weight: .heavy, design: .rounded)).foregroundColor(store.p.brown)
                    .environment(\.layoutDirection, .leftToRight).frame(maxWidth: .infinity)
                Text("الختمات المكتملة: \(st.count)" as String).font(.system(size: 13.5, weight: .bold)).foregroundColor(store.p.muted).frame(maxWidth: .infinity)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                ForEach(1...30, id: \.self) { j in
                    Button {
                        if store.s.khatma.done.contains(j) { store.s.khatma.done.removeAll { $0 == j } } else { store.s.khatma.done.append(j) }
                        if store.s.khatma.done.count == 30 { store.s.khatma.count += 1; store.s.khatma.done = []; store.showToast("ختمة مباركة، تقبّل الله") }
                    } label: {
                        Text(String(j)).font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundColor(st.done.contains(j) ? .white : store.p.ink2)
                            .frame(maxWidth: .infinity).frame(height: 52)
                            .background(st.done.contains(j) ? store.p.btn : store.p.box, in: RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
            Muted(text: "اضغط على الجزء بعد قراءته. عند إكمال الثلاثين تُحسب ختمة جديدة.")
            Button { path.append(.quran) } label: { Text("فتح المصحف").frame(maxWidth: .infinity) }.buttonStyle(BrownButton(ghost: true))
        }
    }
}

// ===================== إهداء الفاتحة =====================
struct FatihaView: View {
    @EnvironmentObject var store: AppStore
    @Binding var path: [Route]
    @StateObject private var cloud = FatihaCloud.shared
    @State private var name = ""
    var body: some View {
        Page(title: "اهداءات الفاتحة") {
            BoxV {
                Text("إهداء ثواب سورة الفاتحة إلى أرواح المؤمنين والمؤمنات").font(.system(size: 16, weight: .heavy))
                if cloud.names.isEmpty {
                    Muted(text: cloud.loaded ? "لا توجد أسماء الآن." : "جارِ التحميل…")
                } else {
                    ForEach(Array(cloud.names.enumerated()), id: \.offset) { _, n in
                        let pre = (S(n, "gender") == "f" ? "المرحومة " : "المرحوم ") as String
                        Text(pre + S(n, "name")).font(.system(size: 16, weight: .heavy)).foregroundColor(store.p.brown)
                    }
                }
                if cloud.total > 0 { Muted(text: "عدد الأسماء: \(cloud.total)") }
            }
            Button {
                Task { await cloud.markRead() }
                path.append(.surah(1))
            } label: { Text("اقرأ سورة الفاتحة").frame(maxWidth: .infinity) }.buttonStyle(BrownButton())
            Button { Task { await cloud.refresh() } } label: { Text("أسماء أخرى").frame(maxWidth: .infinity) }
                .buttonStyle(BrownButton(ghost: true)).padding(.top, 10)

            Text("أسماء خاصة بك").font(.system(size: 15, weight: .heavy)).padding(.top, 22).padding(.bottom, 8)
            BoxV {
                HStack {
                    TextField("مثال: المرحوم فلان بن فلان", text: $name)
                        .font(.system(size: 16, weight: .bold))
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(store.p.line, lineWidth: 1.5))
                    Button {
                        let v = name.trimmingCharacters(in: .whitespaces)
                        if !v.isEmpty { store.s.fatiha.append(String(v.prefix(60))); name = "" }
                    } label: { Text("إضافة") }.buttonStyle(BrownButton())
                }
            }
            ForEach(Array(store.s.fatiha.enumerated()), id: \.offset) { i, n in
                BoxV {
                    HStack {
                        Text(n).font(.system(size: 16, weight: .heavy))
                        Spacer()
                        Button { store.s.fatiha.remove(at: i) } label: { Text("حذف") }.buttonStyle(BrownButton(ghost: true))
                    }
                }
            }
            Muted(text: "الأسماء الخاصة تُحفظ في جهازك فقط. الأسماء العامة يضيفها المدير من إدارة المحتوى وتبقى سنة.")
        }
        .task { if !cloud.loaded { await cloud.refresh() } }
    }
}

// ===================== المناسبات =====================
struct OccItem: Identifiable { let id = UUID(); let k: Double; let h: HijriDate; let t: String; let i: Int }

struct OccasionsView: View {
    @EnvironmentObject var store: AppStore
    var items: [OccItem] {
        let L = store.loc(), n = nowLoc(L)
        let start = dkey(n.y, n.m, n.d)
        var days: [(Double, HijriDate)] = []
        for i in 0...385 { let k = start + Double(i) * DAY_MS; days.append((k, hijriParts(k, adj: store.s.hijriAdj))) }
        var list: [OccItem] = []
        var seen = Set<String>()
        for (i, x) in days.enumerated() {
            let isLast = i + 1 < days.count && days[i + 1].1.m != x.1.m
            for t in occasionsOn(x.1, lastDay: isLast) {
                if seen.contains(t) { continue }
                seen.insert(t)
                list.append(OccItem(k: x.0, h: x.1, t: t, i: i))
            }
        }
        return list
    }
    var body: some View {
        Page(title: "المناسبات الإسلامية") {
            ForEach(items) { x in
                let f = fromKey(x.k)
                HStack(spacing: 12) {
                    VStack(spacing: 0) {
                        Text(String(x.h.d)).font(.system(size: 20, weight: .heavy, design: .rounded)).foregroundColor(store.p.brown)
                        Text(HMON[x.h.m - 1]).font(.system(size: 11, weight: .heavy)).foregroundColor(store.p.ink2).lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .frame(width: 58).padding(.vertical, 6).background(store.p.box, in: RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(x.t).font(.system(size: 15.5, weight: .heavy)).multilineTextAlignment(.leading)
                        Text("\(WD_AR[f.wd]) \(f.d) \(MON_AR[f.m - 1]) \(f.y)" as String).font(.system(size: 12.5, weight: .bold)).foregroundColor(store.p.muted)
                    }
                    Spacer(minLength: 4)
                    Text(x.i == 0 ? "اليوم" : x.i == 1 ? "غداً" : "بعد\n\(x.i) يوم" as String)
                        .font(.system(size: 12, weight: .heavy)).foregroundColor(store.p.brown).multilineTextAlignment(.center)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(store.p.card, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(store.p.line, lineWidth: 1.5))
                .padding(.bottom, 8)
            }
            Muted(text: "التواريخ الهجرية محسوبة بتقويم أم القرى مع تعديل \(store.s.hijriAdj) يوم (يُغيَّر من الإعدادات)، وقد تختلف بيوم حسب ثبوت الهلال. بعض المناسبات فيها أكثر من رواية.")
        }
    }
}

// ===================== المسابقة =====================
struct QuizView: View {
    @EnvironmentObject var store: AppStore
    @State private var bank: [(String, [String], Int)] = QUIZ
    @State private var order: [Int] = Array(0..<QUIZ.count).shuffled()
    @State private var i = 0
    @State private var score = 0
    @State private var picked: Int? = nil

    var body: some View {
        Page(title: "المسابقة الثقافية") {
            if i >= order.count {
                BoxV {
                    Text("نتيجتك").font(.system(size: 14, weight: .bold)).foregroundColor(store.p.muted).frame(maxWidth: .infinity)
                    Text("\(score) / \(order.count)" as String).font(.system(size: 46, weight: .heavy, design: .rounded)).foregroundColor(store.p.brown)
                        .environment(\.layoutDirection, .leftToRight).frame(maxWidth: .infinity)
                    Button { restart() } label: { Text("إعادة") }
                        .buttonStyle(BrownButton()).frame(maxWidth: .infinity)
                }
            } else {
                let q = bank[order[i]]
                Muted(text: "السؤال \(i + 1) من \(order.count) · النتيجة \(score)")
                BoxV { Text(q.0).font(.system(size: 19, weight: .heavy)).lineSpacing(6) }
                ForEach(Array(q.1.enumerated()), id: \.offset) { j, o in
                    Button {
                        guard picked == nil else { return }
                        picked = j
                        if j == q.2 { score += 1 }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { i += 1; picked = nil }
                    } label: {
                        Text(o).font(.system(size: 16, weight: .heavy))
                            .foregroundColor(picked != nil && (j == q.2 || j == picked) ? .white : store.p.txt)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16).padding(.vertical, 13)
                            .background(color(j, q.2), in: RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.bottom, 8)
                }
            }
        }
        .task { await loadCloud() }
    }

    func restart() { order = Array(0..<bank.count).shuffled(); i = 0; score = 0; picked = nil }

    func loadCloud() async {
        guard let rows = try? await Cloud.rows("quiz_questions", "select=question,options,correct&active=eq.true") else { return }
        var add: [(String, [String], Int)] = []
        for r in rows {
            let o = r["options"] as? [String] ?? []
            let c = I(r, "correct")
            if o.count >= 2, c >= 0, c < o.count { add.append((S(r, "question"), o, c)) }
        }
        if add.isEmpty { return }
        bank = add + QUIZ
        if i == 0 && picked == nil { restart() }
    }

    func color(_ j: Int, _ ok: Int) -> Color {
        guard let p = picked else { return store.p.box }
        if j == ok { return Palette.hex(0x2f7d4f) }
        if j == p { return Palette.hex(0xa23b2a) }
        return store.p.box
    }
}

// ===================== تعليم الصلاة =====================
struct LearnView: View {
    @EnvironmentObject var store: AppStore
    @Binding var path: [Route]
    let steps: [(String, String, String?)] = [
        ("النية:", "قصد الصلاة قربةً إلى الله تعالى، ولا يلزم التلفظ بها.", nil),
        ("تكبيرة الإحرام", "مع رفع اليدين:", "اللهُ أكبر"),
        ("القراءة", "في الركعتين الأوليين: سورة الفاتحة ثم سورة كاملة.", nil),
        ("الركوع:", "", "سُبحانَ رَبِّيَ العَظيمِ وبِحَمدِه"),
        ("السجود", "مرتين، على الجبهة والكفين والركبتين وإبهامَي القدمين، والجبهة على الأرض أو ما ينبت منها:", "سُبحانَ رَبِّيَ الأعلى وبِحَمدِه"),
        ("القنوت", "في الركعة الثانية قبل الركوع، برفع اليدين والدعاء.", nil),
        ("التشهد", "بعد سجدتي الركعة الثانية والأخيرة:", "أشهدُ أن لا إلهَ إلا اللهُ وحدَهُ لا شريكَ له، وأشهدُ أنَّ محمداً عبدُهُ ورسولُه، اللهمَّ صلِّ على محمدٍ وآلِ محمد"),
        ("التسبيحات الأربع", "في الركعة الثالثة والرابعة بدل الفاتحة (ثلاث مرات احتياطاً):", "سُبحانَ اللهِ والحمدُ للهِ ولا إلهَ إلا اللهُ واللهُ أكبر"),
        ("التسليم", "في الركعة الأخيرة بعد التشهد:", "السلامُ عليكَ أيُّها النبيُّ ورحمةُ اللهِ وبركاتُه، السلامُ علينا وعلى عبادِ اللهِ الصالحين، السلامُ عليكم ورحمةُ اللهِ وبركاتُه"),
        ("التعقيب:", "ويستحب بعد الصلاة تسبيح الزهراء (ع).", nil),
    ]
    var body: some View {
        Page(title: "تعليم الصلاة") {
            BoxV {
                Text("عدد الركعات").font(.system(size: 16, weight: .heavy))
                Text("الصبح ركعتان · الظهر أربع · العصر أربع · المغرب ثلاث · العشاء أربع").font(.system(size: 15, weight: .bold)).foregroundColor(store.p.muted)
            }
            BoxV {
                ForEach(Array(steps.enumerated()), id: \.offset) { n, s in
                    HStack(alignment: .top, spacing: 12) {
                        Text(String(n + 1)).font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundColor(.white)
                            .frame(width: 30, height: 30).background(store.p.btn, in: RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(s.0) \(s.1)" as String).font(.system(size: 15.5, weight: .semibold))
                            if let q = s.2 { Text(q).font(.custom("Amiri-Regular", size: 19)).foregroundColor(store.p.brown) }
                        }
                        .lineSpacing(6)
                    }
                    .padding(.bottom, 8)
                }
            }
            Button { path.append(.tasbih(true)) } label: { Text("تسبيح الزهراء (ع)").frame(maxWidth: .infinity) }.buttonStyle(BrownButton())
            Muted(text: "هذا ملخص عام على فقه الإمامية. التفاصيل والاحتياطات تختلف بين المراجع، فارجع إلى رسالة مرجع تقليدك.")
        }
    }
}

// ===================== الملاحظات =====================
struct FeedbackView: View {
    @EnvironmentObject var store: AppStore
    @State private var text = ""
    var body: some View {
        Page(title: "الملاحظات والاقتراحات") {
            TextEditor(text: $text)
                .font(.system(size: 16, weight: .bold))
                .frame(height: 200)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(store.p.card, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(store.p.line, lineWidth: 1.5))
            HStack(spacing: 10) {
                Button {
                    let msg = "ملاحظة على تطبيق مواقيت:\n" + text.trimmingCharacters(in: .whitespacesAndNewlines)
                    let enc = msg.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    if let u = URL(string: "https://wa.me/?text=" + enc) { UIApplication.shared.open(u) }
                } label: { Text("إرسال عبر واتساب").frame(maxWidth: .infinity) }.buttonStyle(BrownButton())
                Button { UIPasteboard.general.string = text; store.showToast("تم نسخ النص") } label: { Text("نسخ النص").frame(maxWidth: .infinity) }
                    .buttonStyle(BrownButton(ghost: true))
            }
            .padding(.top, 10)
        }
    }
}

// ===================== الإعدادات =====================
struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @State private var confirmReset = false
    @State private var showCity = false

    var body: some View {
        Page(title: "إعدادات الأذان") {
            Button { showCity = true } label: {
                BoxV { HStack { Text("المنطقة").font(.system(size: 16, weight: .heavy)); Spacer(); Text(store.loc().name).font(.system(size: 14, weight: .bold)).foregroundColor(store.p.muted) } }
            }
            BoxV {
                Toggle(isOn: Binding(get: { store.s.alert }, set: { store.setAlert($0) })) {
                    Text("تنبيه الأذان عند دخول الوقت").font(.system(size: 16, weight: .heavy))
                }.tint(store.p.btn)
                Toggle(isOn: Binding(get: { store.s.alertSunrise }, set: { store.s.alertSunrise = $0; store.rescheduleNotifications() })) {
                    Text("تنبيه عند شروق الشمس").font(.system(size: 16, weight: .heavy))
                }.tint(store.p.btn).disabled(!store.s.alert)
                Muted(text: "التنبيه يصلك حتى والتطبيق مغلق. يُجدول لثلاثة أسابيع قادمة، ويتجدد كلما فتحت التطبيق.")
            }
            BoxV {
                Text("حساب وقت صلاة الفجر").font(.system(size: 16, weight: .heavy))
                Picker("", selection: Binding(get: { store.s.fajrMode }, set: { store.s.fajrMode = $0; store.rescheduleNotifications() })) {
                    Text("زاوية تحت الأفق").tag("angle")
                    Text("دقائق بعد الأذان").tag("min")
                }
                .pickerStyle(.segmented)
            }
            if store.s.fajrMode == "angle" { stepRow("زاوية صلاة الفجر (درجة)", \.fajrPrayerAngle, 12, 17) } else { stepRow("تأخير صلاة الفجر عن الأذان (دقيقة)", \.fajrDelay, 0, 30) }
            stepRow("احتياط الظهرين بعد الزوال (دقيقة)", \.dhuhrDelay, 0, 15)
            BoxV {
                Text("حساب وقت العشائين").font(.system(size: 16, weight: .heavy))
                Picker("", selection: Binding(get: { store.s.maghribMode }, set: { store.s.maghribMode = $0; store.rescheduleNotifications() })) {
                    Text("بعد الغروب بدقائق").tag("min")
                    Text("زاوية تحت الأفق").tag("angle")
                }
                .pickerStyle(.segmented)
            }
            if store.s.maghribMode == "min" { stepRow("دقائق بعد الغروب", \.maghribMin, 10, 25) } else { stepRow("الزاوية (درجة)", \.maghribAngle, 3, 6) }
            stepRow("زاوية الفجر (درجة)", \.fajrAngle, 15, 20)
            BoxV {
                HStack {
                    Text("تعديل التاريخ الهجري (يوم)").font(.system(size: 16, weight: .heavy))
                    Spacer()
                    Stepperish(value: store.s.hijriAdj, onPlus: { if store.s.hijriAdj < 2 { store.s.hijriAdj += 1 } }, onMinus: { if store.s.hijriAdj > -2 { store.s.hijriAdj -= 1 } })
                }
            }
            BoxV {
                Toggle(isOn: Binding(get: { store.s.h24 }, set: { store.s.h24 = $0 })) { Text("نظام 24 ساعة").font(.system(size: 16, weight: .heavy)) }.tint(store.p.btn)
            }
            Button { confirmReset = true } label: { Text("استعادة الإعدادات الافتراضية").frame(maxWidth: .infinity) }.buttonStyle(BrownButton(ghost: true))
            Muted(text: "الحساب فلكي ومعاير على جدول مدينة الكويت: الفجر 18°، العشائين بعد الغروب بـ 15 دقيقة، وصلاة الفجر عند 15° تحت الأفق، فيتغيّر الاحتياط بين 14 و15 دقيقة حسب الموسم.")
        }
        .confirmationDialog("استعادة الإعدادات الافتراضية للمواقيت؟", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("استعادة") {
                let d = SettingsData()
                store.s.fajrAngle = d.fajrAngle; store.s.fajrFadAngle = d.fajrFadAngle; store.s.maghribFadAngle = d.maghribFadAngle
                store.s.maghribMode = d.maghribMode; store.s.maghribMin = d.maghribMin; store.s.maghribAngle = d.maghribAngle
                store.s.fajrDelay = d.fajrDelay; store.s.fajrMode = d.fajrMode; store.s.fajrPrayerAngle = d.fajrPrayerAngle; store.s.dhuhrDelay = d.dhuhrDelay; store.s.maghribDelay = d.maghribDelay
                store.s.hijriAdj = d.hijriAdj; store.s.h24 = d.h24
                store.rescheduleNotifications()
            }
            Button("إلغاء", role: .cancel) {}
        }
        .sheet(isPresented: $showCity) {
            SheetBody(title: "اختر المنطقة") {
                VStack(spacing: 0) {
                    ForEach(AREAS) { a in
                        OptRow(title: a.ar, on: store.s.area == a.id) { store.s.area = a.id; showCity = false; store.rescheduleNotifications() }
                    }
                    OptRow(title: "📍 استخدم موقعي الحالي", on: store.s.area == "gps") { showCity = false; store.locate(useGPS: true) }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }

    func stepRow(_ title: String, _ k: WritableKeyPath<SettingsData, Double>, _ mn: Double, _ mx: Double) -> some View {
        BoxV {
            HStack {
                Text(title).font(.system(size: 16, weight: .heavy))
                Spacer()
                Stepperish(value: Int(store.s[keyPath: k]), onPlus: {
                    if store.s[keyPath: k] < mx { store.s[keyPath: k] += 1; store.rescheduleNotifications() }
                }, onMinus: {
                    if store.s[keyPath: k] > mn { store.s[keyPath: k] -= 1; store.rescheduleNotifications() }
                })
            }
        }
    }
}
