import SwiftUI
import UserNotifications

enum Route: Hashable {
    case quran, surah(Int), duas, duaSection(Int), duaHead(Int), text([Int]), qibla, tasbih(Bool), sajda, qada, khatma
    case fatiha, occasions, quiz, learn, feedback, settings, obituaries, announcements, admin
}

struct Shortcut { let t: String; let icon: String?; let r: Route }
let SHORTCUTS: [(String, Shortcut)] = [
    ("quran", Shortcut(t: "القرآن", icon: "book.fill", r: .quran)),
    ("duas", Shortcut(t: "الأدعية", icon: "book", r: .duas)),
    ("qibla", Shortcut(t: "القبلة", icon: "location.north.circle", r: .qibla)),
    ("zahra", Shortcut(t: "تسبيح الزهراء", icon: "circle.hexagongrid", r: .tasbih(true))),
    ("sabah", Shortcut(t: "دعاء الصباح", icon: nil, r: .text([49]))),
    ("rizq", Shortcut(t: "مناجاة طلب الرزق", icon: nil, r: .text([526]))),
    ("kumayl", Shortcut(t: "دعاء كميل", icon: nil, r: .text([50]))),
    ("tawassul", Shortcut(t: "الجوشن الصغير", icon: nil, r: .text([58]))),
    ("occ", Shortcut(t: "المناسبات", icon: "calendar", r: .occasions)),
    ("qada", Shortcut(t: "قضاء الفرائض", icon: "plus.forwardslash.minus", r: .qada)),
    ("khatma", Shortcut(t: "الختمة", icon: "square.grid.3x3", r: .khatma)),
    ("sajda", Shortcut(t: "عداد السجدات", icon: "dot.radiowaves.left.and.right", r: .sajda)),
    ("settings", Shortcut(t: "الإعدادات", icon: "gearshape.fill", r: .settings)),
    ("yasin", Shortcut(t: "سورة يس", icon: "book.fill", r: .surah(36))),
    ("fatihaS", Shortcut(t: "سورة الفاتحة", icon: "book.fill", r: .surah(1))),
]
func shortcut(_ k: String) -> Shortcut? { SHORTCUTS.first { $0.0 == k }?.1 }

final class NotifDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotifDelegate()
    // إظهار التنبيه والصوت حتى والتطبيق مفتوح
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
    }
}

@main
struct MawaqitApp: App {
    @StateObject private var store = AppStore()
    @Environment(\.scenePhase) private var phase

    init() { UNUserNotificationCenter.current().delegate = NotifDelegate.shared }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environment(\.layoutDirection, store.en ? .leftToRight : .rightToLeft)
                .preferredColorScheme(store.isDark ? .dark : .light)
        }
        .onChange(of: phase) { p in
            if p == .active {
                store.rescheduleNotifications()
                if UserDefaults.standard.bool(forKey: "mw_geoOk") { store.locate(useGPS: false) }
            }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: AppStore
    @State private var path: [Route] = []
    @State private var drawer = false

    var body: some View {
        ZStack {
            NavigationStack(path: $path) {
                HomeView(path: $path, drawer: $drawer)
                    .navigationDestination(for: Route.self) { r in
                        RouteView(route: r, path: $path)
                            .toolbarBackground(store.p.hdr, for: .navigationBar)
                            .toolbarBackground(.visible, for: .navigationBar)
                            .toolbarColorScheme(.dark, for: .navigationBar)
                    }
            }
            .tint(store.isDark ? store.p.brown : .white)

            if drawer {
                Color.black.opacity(0.45).ignoresSafeArea()
                    .onTapGesture { withAnimation(.easeOut(duration: 0.25)) { drawer = false } }
                    .transition(.opacity)
                HStack(spacing: 0) {
                    DrawerView(path: $path, open: $drawer)
                        .frame(width: min(UIScreen.main.bounds.width * 0.8, 320))
                    Spacer(minLength: 0)
                }
                .transition(.move(edge: .leading))
            }

            if let t = store.toast {
                VStack {
                    Spacer()
                    Text(t)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18).padding(.vertical, 11)
                        .background(Palette.hex(0x221a33), in: RoundedRectangle(cornerRadius: 14))
                        .padding(.bottom, 110)
                }
                .transition(.opacity)
                .allowsHitTesting(false)
            }
        }
        .animation(.easeOut(duration: 0.25), value: drawer)
        .animation(.easeOut(duration: 0.25), value: store.toast)
    }
}

struct RouteView: View {
    let route: Route
    @Binding var path: [Route]

    var body: some View {
        switch route {
        case .quran: QuranListView()
        case .surah(let n): SurahView(n: n)
        case .duas: DuasView()
        case .duaSection(let id): DuaSectionView(id: id)
        case .duaHead(let id): DuaHeadView(id: id)
        case .text(let ids): TextReaderView(ids: ids)
        case .qibla: QiblaView()
        case .tasbih(let z): TasbihView(zahra: z)
        case .sajda: SajdaView()
        case .qada: QadaView()
        case .khatma: KhatmaView(path: $path)
        case .fatiha: FatihaView(path: $path)
        case .obituaries: ObituariesView()
        case .announcements: AnnouncementsView()
        case .admin: AdminView()
        case .occasions: OccasionsView()
        case .quiz: QuizView()
        case .learn: LearnView(path: $path)
        case .feedback: FeedbackView()
        case .settings: SettingsView()
        }
    }
}
