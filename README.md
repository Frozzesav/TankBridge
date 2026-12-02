# TankBridge

**Your voice + your guitar. One microphone input for calls.**

[English](README.md) · [Русский](docs/README.ru.md) · [Downloads](https://github.com/Frozzesav/TankBridge/releases/latest) · [Platform guide](docs/PLATFORMS.md)

TankBridge mixes a physical microphone and a USB guitar processor/audio interface into one virtual microphone. Use the mix with any calling or recording app that can select an audio input. Your guitar can keep playing directly through the processor's OUT jack to an amplifier.

It is not limited to TANK-G or Yandex Telemost. Zoom, Discord, Telegram, OBS and browser meetings are potential destinations; settings and music processing differ. Only the original TANK-G / Apple Silicon setup has live hardware feedback so far. See verification limits below.

## Download and install

| Platform | Download | Virtual microphone |
|---|---|---|
| macOS 12 Monterey or newer, Intel + Apple Silicon | `TankBridge-2.0.0-macOS-universal.pkg` | **TankBridge Audio**, integrated driver built from GPL source |
| Windows 10 22H2 / Windows 11 x64 | `TankBridge-2.0.0-Windows-x64-Setup.exe` or portable ZIP | **VB-CABLE**, original vendor package already included |
| Linux | No build | Deferred; not currently implemented |

Get the files from [Releases](https://github.com/Frozzesav/TankBridge/releases/latest). **No separate driver download is needed.** Drivers still require system installation, administrator approval, and a restart.

**macOS:** run the package and restart. It installs the app and the virtual audio driver. Select `TankBridge Audio` in TankBridge and in the call app. Existing BlackHole 2ch remains supported and is not removed.

**Windows:** run setup or extract the portable ZIP. Open TankBridge; if CABLE Input is missing, click **Install virtual microphone / Установить драйвер**, complete the original VB-Audio setup with administrator approval, and restart. Choose **CABLE Input** as TankBridge's output and **CABLE Output** as the calling app's microphone.

VB-CABLE is donationware by [VB-Audio](https://vb-cable.com/); all participations are welcome. It is a separate proprietary component, bundled unchanged under the vendor's distribution conditions. See [third-party notices](THIRD_PARTY_NOTICES.md), especially for professional deployments.

**Signing and testing:** these community builds are not Developer ID / Authenticode signed or Apple notarized. System security may restrict them; do not disable security globally. Windows is a first port. CI builds and offline DSP tests are not a substitute for a real Windows USB/call test. macOS 12 / Intel are deployment targets, not a claim that they were tested on hardware. [Detailed platform status](docs/PLATFORMS.md).

## How it works

```text
Guitar → Processor ── OUT ────────────────────→ Amplifier
             │
             └─ USB → Guitar input ─┐
                                    ├─ TankBridge → Virtual microphone → Call / recorder
Physical microphone → Voice input ─┘

Call audio ─────────────────────────────────→ Headphones
```

The amplifier route is direct hardware monitoring. TankBridge sends the mix to the virtual microphone, not to your speakers or amp. It does not capture all desktop audio. An aggregate audio device is not required on Mac.

## Quick start

1. Connect the guitar to the processor's IN, OUT to the amplifier, and USB to the computer using a **data** cable. Start at low amp volume.
2. Select two different physical inputs: voice microphone and USB guitar. On Mac the processor may appear as `USB-Audio`.
3. Select the virtual output: **TankBridge Audio** (Mac), **BlackHole 2ch** (existing Mac setups), or **CABLE Input** (Windows).
4. Start routing and allow microphone access. Speak and play: the input meters should respond. If the guitar is silent, stop and try channel 2 or 1 + 2.
5. In the call/recording app, choose **TankBridge Audio / BlackHole 2ch** on Mac or **CABLE Output** on Windows as the microphone. Choose headphones as the listening output.
6. Disable speech noise suppression and automatic gain where possible; use a music/original-sound mode if provided. Keep TankBridge open during the call.

A running status or moving mixer meter does not prove the remote person can hear you. Confirm the destination app's input meter and check with the other person. Mac additionally reads the virtual device's input to detect a signal locally; Windows shows the local mixed output level, not remote readback.

### Russian interface labels

Mac UI is currently Russian. Windows controls are bilingual.

| Label | Meaning |
|---|---|
| Голос / Гитара | Voice input / guitar input |
| Канал 1 / 2 / 1 + 2 | First channel, second channel, or their average |
| Виртуальный микрофон | Virtual output |
| Начать передачу / Остановить | Start / stop routing |
| В ЭФИРЕ | Routing is running |
| Поток идёт / Нет данных | Input data arriving / no input data |
| Выход: есть звук / тишина | Mac virtual-input signal detected / currently silent |

## Troubleshooting

| Problem | Check |
|---|---|
| No virtual device | Complete driver installation and restart; reopen the call app and refresh devices. |
| Start is disabled / invalid inputs | Choose two different physical input devices and a supported virtual output. |
| No voice | Check microphone permission, selected device, level and mute. Windows: allow microphone access for desktop apps in Settings. |
| No guitar | Check processor power, USB data cable, tuner/preset mute and channel selection. Windows requires a shared-mode WASAPI endpoint; ASIO-only drivers are not supported. |
| Local signal, but silent call | Select the virtual microphone in the destination app/site, allow access and unmute. On Windows, Input/Output names are reversed between sender and receiver. |
| Guitar cuts out | Disable voice noise suppression / automatic gain or enable music mode in the call app. |
| Distortion | Lower source and mixer levels; the hard peak clamp cannot repair an already clipped source. |
| Doubled/roomy guitar | The microphone may pick up the amp as well as USB. Move the amp farther away or turn it down; use a closer voice mic. |
| Echo from other person | Listen through headphones, not speakers. |
| Device changed / disconnected | Stop, reconnect, refresh and start again. Automatic reconnection is not implemented. |
| No mix from speakers | Expected: the mix is sent to the virtual input. Monitor guitar through the processor/amp. |

## Build and tests

macOS, with Apple's Command Line Tools and Swift 5.9+:

```sh
./test.sh
./packaging/macos/build-installer.sh
```

Builds a universal app, custom-named driver and integrated .pkg in `dist/`. Full Xcode or a toolchain with both architecture runtimes is needed for universal app linking. On an Apple Silicon-only toolchain, use `TB_ARCHS=arm64 ./build.sh` for an app-only build; the CI installer is always checked for both architectures.

Windows, with .NET 10 SDK, PowerShell and Inno Setup 6:

```powershell
./packaging/windows/build.ps1
```

Builds a self-contained x64 ZIP and setup EXE. It downloads the original VB-CABLE archive from the vendor, verifies its pinned SHA-256, and includes it unchanged. No .NET runtime installation is needed by the end user. CI builds both platforms on pushes to `main`.

DSP tests exercise 60-second signals at 44.1/48/96 kHz → 48 kHz, frequency/RMS, mute and peak limiting. Corresponding source and build scripts are included in the release source archive. [More build and uninstall details](docs/PLATFORMS.md).

## Privacy and license

Audio is processed locally and routed to a virtual device. TankBridge does not save recordings or upload audio itself; the destination app controls any recording/transmission. System default input/output devices are not changed. Mac remembers selected device identifiers locally.

TankBridge application and Mac driver integration: **GPL-3.0-only** ([LICENSE](LICENSE)). The Mac driver derives from BlackHole by Existential Audio and uses its own name/identity; it is not an official BlackHole installer. NAudio is MIT-licensed. VB-CABLE is separately licensed donationware, not GPL. [Notices](THIRD_PARTY_NOTICES.md).

## Code layout

- `Sources/TankBridge/`: SwiftUI Mac app and Core Audio routing.
- `Sources/AudioRing/`: HAL input capture and C audio buffers.
- `vendor/blackhole/`: pinned GPL driver source and upstream notices.
- `windows/`: WinForms app, WASAPI routing, C# audio buffers/tests.
- `packaging/`: platform installers and pinned vendor-download checks.
- `.github/workflows/build.yml`: builds, tests and downloadable CI artifacts.
