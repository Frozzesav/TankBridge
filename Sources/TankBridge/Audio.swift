import AVFoundation
import AudioToolbox
import AudioRing

struct BridgeError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
func setDevice(_ node: AVAudioIONode, _ device: AudioDeviceID) throws {
    guard let unit = node.audioUnit else { throw BridgeError(message: "Не удалось открыть аудиоустройство.") }
    var id = device
    let status = AudioUnitSetProperty(unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0, &id, UInt32(MemoryLayout<AudioDeviceID>.size))
    guard status == noErr else { throw BridgeError(message: "Не удалось выбрать устройство (Core Audio \(status)).") }
}
final class Channel {
    let pointer: OpaquePointer
    init() { pointer = tb_create()! }
    deinit { tb_destroy(pointer) }
}
final class Capture {
    let channel: Channel
    let input: OpaquePointer
    init(device: Device, channel: Channel, selection: Int, outputRate: Double) throws {
        self.channel = channel
        var error: Int32 = 0
        guard let input = tb_input_create(device.id, channel.pointer, Int32(selection), outputRate, &error) else {
            throw BridgeError(message: "Не удалось открыть «\(device.name)» (Core Audio \(error)). Проверь канал и доступ к микрофону.")
        }
        self.input = input
    }
    func start() throws {
        let error = tb_input_start(input)
        guard error == 0 else { throw BridgeError(message: "Не удалось запустить вход (Core Audio \(error)).") }
    }
    deinit { tb_input_destroy(input) }
}
final class Routing {
    let mic = Channel(), guitar = Channel(), loopback = Channel()
    let engine = AVAudioEngine()
    var captures: [Capture] = []
    var source: AVAudioSourceNode?
    var observers: [NSObjectProtocol] = []
    private var active = false
    private var configurationCheck: DispatchWorkItem?
    init(microphone: Device, instrument: Device, output: Device, selection: Int, disconnected: @escaping () -> Void) throws {
        guard microphone.id != instrument.id, !microphone.virtual, !instrument.virtual, output.virtual, output.inputs > 0, output.outputs > 0 else {
            throw BridgeError(message: "Выбери два разных физических входа и BlackHole как выход.")
        }
        try setDevice(engine.outputNode, output.id)
        let hardware = engine.outputNode.inputFormat(forBus: 0)
        guard hardware.sampleRate > 0, hardware.channelCount >= 2,
              let format = AVAudioFormat(standardFormatWithSampleRate: hardware.sampleRate, channels: 2) else {
            throw BridgeError(message: "Виртуальный аудиовыход недоступен. Обнови список устройств.")
        }
        captures.append(try Capture(device: microphone, channel: mic, selection: 0, outputRate: format.sampleRate))
        captures.append(try Capture(device: instrument, channel: guitar, selection: selection, outputRate: format.sampleRate))
        captures.append(try Capture(device: output, channel: loopback, selection: 0, outputRate: format.sampleRate))
        let m = mic, g = guitar
        let source = AVAudioSourceNode(format: format) { silence, _, count, list in
            silence.pointee = false
            let buffers = UnsafeMutableAudioBufferListPointer(list)
            for frame in 0..<Int(count) {
                let value = tb_limit(tb_next(m.pointer) + tb_next(g.pointer))
                for buffer in buffers {
                    guard let memory = buffer.mData else { continue }
                    let data = memory.assumingMemoryBound(to: Float.self)
                    for ch in 0..<Int(buffer.mNumberChannels) { data[frame * Int(buffer.mNumberChannels) + ch] = value }
                }
            }
            return noErr
        }
        self.source = source
        engine.attach(source)
        engine.connect(source, to: engine.mainMixerNode, format: format)
        engine.connect(engine.mainMixerNode, to: engine.outputNode, format: format)
        engine.prepare()
        // Observe only after the initial graph has been configured.
        for item in [engine] {
            observers.append(NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: item, queue: .main) { [weak self] _ in
                // Core Audio also emits this during initial device/graph setup.
                // A notification alone does not mean that audio has stopped.
                guard let self, self.active else { return }
                self.configurationCheck?.cancel()
                let check = DispatchWorkItem { [weak self] in
                    guard let self, self.active else { return }
                    guard !self.engine.isRunning else { return }
                    disconnected()
                }
                self.configurationCheck = check
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: check)
            })
        }
    }
    func start() throws {
        do {
            for capture in captures { try capture.start() }
            try engine.start()
            active = true
        }
        catch { stop(); throw error }
    }
    func stop() {
        active = false
        configurationCheck?.cancel()
        configurationCheck = nil
        observers.forEach { NotificationCenter.default.removeObserver($0) }; observers.removeAll()
        engine.stop(); captures.removeAll()
    }
    deinit { stop() }
}
