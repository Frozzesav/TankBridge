import SwiftUI
import AVFoundation
import AudioRing

@MainActor final class BridgeModel: ObservableObject {
    @Published var devices: [Device] = []
    @Published var micID: UInt32 = 0
    @Published var guitarID: UInt32 = 0
    @Published var outputID: UInt32 = 0
    @Published var guitarChannel = 1
    @Published var micVolume: Double = 0.7 { didSet { updateGains() } }
    @Published var guitarVolume: Double = 0.7 { didSet { updateGains() } }
    @Published var micMuted = false { didSet { updateGains() } }
    @Published var guitarMuted = false { didSet { updateGains() } }
    @Published var micLevel: Float = 0
    @Published var guitarLevel: Float = 0
    @Published var diagnostics = ""
    @Published var outputLevel: Float = 0
    @Published var running = false
    @Published var busy = false
    @Published var status = "Подключи TANK-G по USB и выбери входы."
    var routing: Routing?
    var timer: Timer?
    var ticks = 0
    var inputs: [Device] { devices.filter { $0.inputs > 0 && !$0.virtual } }
    var outputs: [Device] { devices.filter { $0.virtual && $0.inputs > 0 && $0.outputs >= 2 } }
    var ready: Bool { micID != 0 && guitarID != 0 && micID != guitarID && outputID != 0 }
    init() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if let route = self.routing {
                    self.diagnostics = "Голос: \(tb_written(route.mic.pointer) > 0 ? "поток идёт" : "нет данных") · Гитара: \(tb_written(route.guitar.pointer) > 0 ? "поток идёт" : "нет данных") · Выход: \(self.outputLevel > 0.0001 ? "есть звук" : "тишина")"
                    self.outputLevel = max(tb_level(route.loopback.pointer), self.outputLevel * 0.78)
                    self.micLevel = max(tb_level(route.mic.pointer), self.micLevel * 0.78)
                    self.guitarLevel = max(tb_level(route.guitar.pointer), self.guitarLevel * 0.78)
                }
                if let route = self.routing, let failed = route.captures.first(where: { tb_input_error($0.input) != 0 }) {
                    let code = tb_input_error(failed.input)
                    self.stop()
                    self.status = "Ошибка чтения входа (Core Audio \(code)). Проверь подключение и запусти снова."
                }
                self.ticks += 1
                if self.ticks % 25 == 0 {
                    let available = Devices.all()
                    if available != self.devices { self.refresh() }
                }
            }
        }
    }
    func refresh() {
        devices = Devices.all()
        if running && ![micID, guitarID, outputID].allSatisfy({ id in devices.contains { $0.id == id } }) {
            stop(); status = "Устройство отключено. Подключи его и запусти передачу снова."
        }
        guard !running else { return }
        func remembered(_ key: String, in list: [Device]) -> UInt32? {
            let uid = UserDefaults.standard.string(forKey: key)
            return list.first { $0.uid == uid }?.id
        }
        if !inputs.contains(where: { $0.id == micID }) {
            micID = remembered("mic", in: inputs) ?? inputs.first(where: { $0.uid.lowercased().contains("builtin") || $0.name.lowercased().contains("macbook") })?.id ?? 0
        }
        if !inputs.contains(where: { $0.id == guitarID }) {
            guitarID = remembered("guitar", in: inputs) ?? inputs.first(where: { $0.name.lowercased().contains("tank") || $0.name.lowercased().contains("usb") })?.id ?? 0
        }
        if !outputs.contains(where: { $0.id == outputID }) { outputID = remembered("output", in: outputs) ?? outputs.first(where: { $0.uid == "TankBridgeAudio_UID" })?.id ?? outputs.first?.id ?? 0 }
        if outputs.isEmpty { status = "Установи TankBridge Audio из общего установщика и перезагрузи Mac." }
    }
    func updateGains() {
        guard let route = routing else { return }
        tb_gain(route.mic.pointer, micMuted ? 0 : Float(micVolume))
        tb_gain(route.guitar.pointer, guitarMuted ? 0 : Float(guitarVolume))
    }
    func start() {
        guard ready, !busy, !running else { return }
        busy = true
        Task { [self] in
            let permitted = await AVCaptureDevice.requestAccess(for: .audio)
            busy = false
            guard permitted else { status = "Разреши TankBridge доступ к микрофону в Системных настройках → Конфиденциальность и безопасность → Микрофон."; return }
            guard let mic = devices.first(where: { $0.id == micID }), let guitar = devices.first(where: { $0.id == guitarID }), let output = devices.first(where: { $0.id == outputID }) else { refresh(); return }
            do {
                let route = try Routing(microphone: mic, instrument: guitar, output: output, selection: guitarChannel) { [weak self] in
                    self?.stop(); self?.status = "Аудиоустройство изменилось. Проверь подключение и запусти снова."
                }
                routing = route
                updateGains()
                try route.start()
                running = true
                status = "Передаём голос + гитару в \(output.name). Выбери этот микрофон в приложении созвона."
                for (key, device) in [("mic", mic), ("guitar", guitar), ("output", output)] { UserDefaults.standard.set(device.uid, forKey: key) }
            } catch { stop(); status = error.localizedDescription }
        }
    }
    func stop() { routing?.stop(); routing = nil; running = false; micLevel = 0; guitarLevel = 0; status = "Передача остановлена." }
}

struct Meter: View {
    let level: Float
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.08))
                Capsule().fill(level > 0.92 ? Color.orange : Color.mint).frame(width: max(0, geometry.size.width * min(1, Double(level))))
            }
        }.frame(height: 5)
    }
}
struct ContentView: View {
    @StateObject var model = BridgeModel()
    let panel = Color.white.opacity(0.045)
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("TANK / BRIDGE").font(.system(size: 29, weight: .bold, design: .rounded))
                    Text("Твой голос и гитара. Один вход для созвонов.").foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 6) { Circle().fill(model.running ? Color.mint : .gray).frame(width: 7, height: 7); Text(model.running ? "В ЭФИРЕ" : "ОЖИДАНИЕ").font(.system(size: 10, weight: .bold, design: .monospaced)) }.padding(10).background(panel, in: Capsule())
            }
            HStack(spacing: 15) {
                channel(title: "01  ГОЛОС", icon: "mic.fill", selection: $model.micID, volume: $model.micVolume, muted: $model.micMuted, level: model.micLevel)
                channel(title: "02  ГИТАРА", icon: "guitars.fill", selection: $model.guitarID, volume: $model.guitarVolume, muted: $model.guitarMuted, level: model.guitarLevel)
            }
            HStack {
                Image(systemName: "arrow.triangle.merge").foregroundStyle(.mint).font(.title2)
                VStack(alignment: .leading, spacing: 4) { Text("Виртуальный микрофон").fontWeight(.semibold); Text("Этот вход выбери в приложении созвона").font(.caption).foregroundStyle(.secondary) }
                Spacer()
                Picker("Выход", selection: $model.outputID) { Text("Выбрать…").tag(UInt32(0)); ForEach(model.outputs) { Text($0.name).tag($0.id) } }.labelsHidden().frame(width: 190).disabled(model.running || model.busy)
            }.padding(17).background(panel, in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 10) {
                Text("ПОДКЛЮЧЕНИЕ").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(.secondary)
                Text("Гитара → TANK-G → OUT → комбик\n                             ↳ USB → Mac → TankBridge → созвон")
                    .font(.system(size: 12, design: .monospaced)).lineSpacing(5)
                Text("В созвоне: микрофон — TankBridge Audio (или BlackHole 2ch), звук — наушники. Отключи шумоподавление, чтобы гитара не обрезалась. Комбик поставь подальше от микрофона Mac и начни с небольшой громкости.")
                    .font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 16) {
                    Link("Скачать общий установщик ↗", destination: URL(string: "https://github.com/Frozzesav/TankBridge/releases/latest")!)
                    Link("Открыть Телемост ↗", destination: URL(string: "https://telemost.yandex.ru")!)
                    Spacer()
                    Button { model.refresh() } label: { Image(systemName: "arrow.clockwise"); Text("Обновить устройства") }.buttonStyle(.plain).disabled(model.running || model.busy)
                }.font(.caption).tint(.mint)
            }
            Text(model.diagnostics).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary)
            Divider().overlay(.white.opacity(0.06))
            HStack(spacing: 18) {
                Text(model.status).font(.system(size: 12)).foregroundStyle(model.running ? Color.mint : Color.secondary).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button { model.running ? model.stop() : model.start() } label: {
                    Label(model.busy ? "Доступ…" : model.running ? "Остановить" : "Начать передачу", systemImage: model.running ? "stop.fill" : "play.fill").font(.system(size: 13, weight: .semibold)).padding(.horizontal, 12).padding(.vertical, 8)
                }.buttonStyle(.borderedProminent).tint(model.running ? .orange : .mint).foregroundStyle(.black).disabled(model.busy || (!model.ready && !model.running))
            }
        }.padding(28).frame(width: 760).background(Color(red: 0.065, green: 0.075, blue: 0.085)).preferredColorScheme(.dark)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in model.stop() }
    }
    func channel(title: String, icon: String, selection: Binding<UInt32>, volume: Binding<Double>, muted: Binding<Bool>, level: Float) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack { Text(title).font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(.secondary); Spacer(); Image(systemName: icon).foregroundStyle(title.contains("ГИТАРА") ? .orange : .mint) }
            Picker("Устройство", selection: selection) { Text("Выбрать вход…").tag(UInt32(0)); ForEach(model.inputs) { Text($0.name).tag($0.id) } }.labelsHidden().disabled(model.running || model.busy)
            if title.contains("ГИТАРА") {
                Picker("Канал", selection: $model.guitarChannel) { Text("1").tag(1); Text("2").tag(2); Text("1 + 2").tag(0) }.pickerStyle(.segmented).disabled(model.running || model.busy)
            } else { Text("Встроенный микрофон Mac").font(.caption).foregroundStyle(.secondary).frame(height: 24) }
            Meter(level: muted.wrappedValue ? 0 : level * Float(volume.wrappedValue))
            HStack { Slider(value: volume, in: 0...1.5).tint(.mint); Text("\(Int(volume.wrappedValue * 100))%").font(.system(size: 11, design: .monospaced)).frame(width: 38); Button { muted.wrappedValue.toggle() } label: { Image(systemName: muted.wrappedValue ? "speaker.slash.fill" : "speaker.wave.2.fill").foregroundStyle(muted.wrappedValue ? .orange : .secondary) }.buttonStyle(.plain) }
        }.padding(18).frame(maxWidth: .infinity).background(panel, in: RoundedRectangle(cornerRadius: 16))
    }
}
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) { NSApp.activate(ignoringOtherApps: true) }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
@main struct TankBridgeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    init() {
        if CommandLine.arguments.contains("--devices") {
            for d in Devices.all() { print("\(d.id) | \(d.name) | input=\(d.inputs) output=\(d.outputs) | \(d.uid)") }
            exit(0)
        }
    }
    var body: some Scene {
        WindowGroup("TankBridge") { ContentView() }
            .commands { CommandGroup(replacing: .newItem) {} }
    }
}
