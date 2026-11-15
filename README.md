# TankBridge

**Your voice + your guitar. One microphone input for calls.**

[English](README.md) · [Русский](docs/README.ru.md) · [Download for Mac](https://github.com/Frozzesav/TankBridge/releases/latest)

TankBridge is a native macOS audio mixer for a built-in microphone and a USB guitar processor such as the **M‑VAVE TANK‑G**. It sends their mix to **BlackHole 2ch**, which a calling or recording app can use as its microphone input. Your guitar continues to play through your physical amplifier directly from the TANK‑G's OUT jack.

**It is not tied to Yandex Telemost.** Use it with an app that lets you select BlackHole as an audio input, including calling apps, browser meetings, and recording software. Zoom, Discord, Telegram, OBS, and Telemost are examples of potential destinations; each app's audio settings and processing differ. The original setup was checked with TANK‑G on Apple Silicon; other combinations have not all been tested.

## How it works

```text
Guitar → TANK-G ── OUT ───────────────────────→ Amplifier
            │
            └─ USB → Guitar input ─┐
                                   ├─ TankBridge → BlackHole 2ch → Call / recorder
Mac microphone → Voice input ─────┘

Call / meeting audio ─────────────────────────→ Headphones on the Mac
```

The amplifier path is direct hardware monitoring. TankBridge mixes audio for the call; it does not route your microphone into the amplifier or play the mix through your Mac's speakers. No aggregate audio device is required.

## Requirements

- macOS 13 or later.
- A USB audio input: the original setup uses M‑VAVE TANK‑G and a USB **data** cable.
- A separate microphone input, usually the Mac's built-in microphone.
- [BlackHole 2ch](https://existential.audio/blackhole/), installed separately.
- A destination app/browser that supports selecting an audio input, plus microphone permission.
- Headphones for hearing the other person, and a guitar amplifier if you want the direct OUT monitoring path.

The downloadable app is built for **Apple Silicon**. Intel builds are not provided or tested. The current app interface is in **Russian**; this documentation is available in both languages.

## Quick start

1. Download `TankBridge-macOS-arm64-v1.0.2.zip` from [Releases](https://github.com/Frozzesav/TankBridge/releases/latest), unzip it, and open `TankBridge.app`. You can move the app to Applications.
2. Install **BlackHole 2ch** from its [official website](https://existential.audio/blackhole/). The installer may require an administrator password and a restart. Restart the browser and TankBridge after installation.
3. Connect your guitar to TANK‑G **IN**, TANK‑G **OUT** to the amplifier, and TANK‑G to the Mac over USB. Start with the amp volume low.
4. In TankBridge select **Voice / Голос** → the Mac microphone, **Guitar / Гитара** → TANK‑G (it may appear as `USB-Audio`), and **Virtual microphone / Виртуальный микрофон** → `BlackHole 2ch`.
5. Click **Start streaming / Начать передачу** and allow microphone access. Speak and play a few notes: the input meters should respond. The status line reports input streams and whether the BlackHole input has a signal.
6. In your calling/recording app, choose **BlackHole 2ch** as the microphone/input. Choose **headphones** as the speakers/output. Do not choose BlackHole as the listening output.
7. Disable noise suppression and, where available, automatic gain control for music. Some apps offer a music/original-sound mode. These options vary; speech processing can suppress sustained guitar notes.
8. Keep TankBridge open during the call. Use its two volume sliders to balance voice and guitar. **Stop / Остановить** ends routing to BlackHole.

### Example: Yandex Telemost in a browser

Allow microphone access for the site and the browser. In the meeting's audio settings select `BlackHole 2ch` as the microphone, headphones as the output, and turn off noise suppression. If BlackHole does not appear, restart the browser after installing the driver. See [Telemost's audio settings](https://yandex.ru/support/yandex-360/business/telemost/web/ru/call/access).

### Russian interface guide

| App label | Meaning |
| --- | --- |
| Голос | Voice / microphone input |
| Гитара | Guitar / USB input |
| Канал: 1 / 2 / 1 + 2 | Channel 1, channel 2, or the average of both |
| Виртуальный микрофон | Output to BlackHole |
| Начать передачу / Остановить | Start / stop routing |
| В ЭФИРЕ | Routing is running; this does not prove the remote listener can hear it |
| Поток идёт / Нет данных | Input callbacks are arriving / no input data |
| BlackHole: есть звук / тишина | A signal was detected on BlackHole's input / no signal detected at that moment |

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Start is disabled | Select two **different physical inputs** and BlackHole as the output. Check USB connection and refresh devices. |
| BlackHole is missing | Install the **2ch** driver, complete any requested restart, then reopen TankBridge and the destination app. |
| No voice | Check the Voice device, mute button, and slider. Allow TankBridge in System Settings → Privacy & Security → Microphone. |
| No guitar | Check power, the USB data cable, preset/tuner mute, and input meter. Stop routing and try channel **2**, then **1 + 2**. |
| BlackHole has sound, but the other person hears nothing | Select BlackHole in the destination app/site, allow its mic access, unmute in the call, and check its input meter. The system default microphone may still be selected. |
| Guitar is chopped up or fades out | Turn off noise suppression and automatic gain, or enable the destination app's music mode if available. |
| Distortion | Lower the input sliders and/or the TANK‑G USB recording level if available. A peak clamp prevents values above full scale; it cannot repair an already clipped source. |
| Guitar sounds doubled or roomy | The Mac microphone can also pick up the amplifier. Move the amp farther away, lower its volume, or use a closer/directional voice microphone. |
| Echo from the call | Listen to the other person through headphones instead of speakers. |
| Device disconnected / changed | Reconnect it, refresh the devices, and start routing again. Automatic reconnection is not implemented. |
| You do not hear the mix on the Mac | Expected: the mix goes to BlackHole for the destination app. Hear your guitar directly through the TANK‑G/amp path. |

A moving input meter confirms a local source, not delivery to the remote listener. BlackHole signal detection checks the virtual input locally; confirm the final call with the other person.

## Features and limits

- Two independent physical inputs with separate level controls (0–150%) and mute buttons.
- Guitar channel selection: 1, 2, or the average of 1 + 2.
- Identical mono mix in both stereo output channels.
- Direct Core Audio HAL input capture; AVAudioEngine output to BlackHole.
- Linear resampling with small clock-drift correction between devices. Intended for calls, not high-end studio sample-rate conversion.
- Hard peak clamp at ±0.98 (about −0.18 dBFS). Lower levels to avoid audible clipping.
- Local readback meter for the BlackHole input.
- No built-in effects, echo cancellation, voice isolation, recording, or automatic destination-app configuration.
- The amp can bleed into the microphone; software mixing cannot eliminate that acoustic path.

## Privacy and distribution

TankBridge processes audio locally and sends the mix to the selected virtual audio device. It does not save recordings or upload audio itself. Your destination app controls any transmission or recording. Selected device identifiers are stored locally for the next launch. System default input/output settings are not changed.

BlackHole is a separate third-party driver and is **not bundled** in this repository or the app archive. The app is locally ad-hoc signed, not Apple Developer ID signed or notarized. macOS may restrict opening it; only open a build you trust, or build from source. Do not disable system security globally.

## Build from source

Install Apple's Command Line Tools (including Swift 5.9+), then:

```sh
git clone https://github.com/Frozzesav/TankBridge.git
cd TankBridge
./build.sh
```

The result is `dist/TankBridge.app`, built for the host architecture. The script uses SwiftPM's native build system and local caches. Development was validated with Apple Swift 6.4.2 on Apple Silicon; older toolchains and Intel hardware have not been verified.

List audio devices without starting routing:

```sh
dist/TankBridge.app/Contents/MacOS/TankBridge --devices
```

Run the offline DSP checks with AddressSanitizer and UndefinedBehaviorSanitizer:

```sh
./test.sh
```

The checks exercise 60 seconds of 44.1/48/96 kHz input resampled to 48 kHz, output frequency/RMS, mute, and peak limiting. They do not replace hardware or call testing. Both live input streams and nonzero BlackHole readback were verified on the original Mac; the user reported the setup was working.

## Project structure

| Path | Purpose |
| --- | --- |
| `Sources/TankBridge/App.swift` | SwiftUI interface and routing state |
| `Sources/TankBridge/Devices.swift` | Core Audio device discovery |
| `Sources/TankBridge/Audio.swift` | Input lifecycle, mixer output, BlackHole readback |
| `Sources/AudioRing/HALInput.c` | Direct HAL input capture |
| `Sources/AudioRing/AudioRing.c` | Ring buffers, resampling, gain, peak clamp |
| `build.sh` / `test.sh` | App packaging / offline DSP checks |

## References

- [BlackHole source and installation](https://github.com/ExistentialAudio/BlackHole)
- [Apple: AVAudioSourceNode](https://developer.apple.com/documentation/avfaudio/avaudiosourcenode)
- [Telemost: camera and audio settings](https://yandex.ru/support/yandex-360/business/telemost/web/ru/call/access)
