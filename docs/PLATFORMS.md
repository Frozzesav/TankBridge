# Platforms and verification / Платформы и проверки

| Platform | Build target | Included virtual input | Verification |
|---|---|---|---|
| macOS | macOS 12 Monterey+, Intel x86_64 + Apple Silicon arm64 | TankBridge Audio, own GPL source build derived from BlackHole | Universal compilation, offline DSP tests, bundle/package inspection. v1 hardware path was tested on Apple Silicon with BlackHole. The new driver installer and macOS 12 / Intel require real-device testing. |
| Windows | Windows 10 22H2 / Windows 11, x64 | Original VB-CABLE Pack46, bundled as separate donationware component | Windows CI compilation, self-contained packaging and offline DSP tests. First Windows port: WASAPI hardware and calls need real-PC testing. |
| Linux | Not shipped | — | Deferred: no Linux implementation or binary is claimed. |

The minimum macOS version is a **deployment target**, not a claim that every supported OS/hardware combination was tested. macOS 11 and older are not supported. Windows 7/8 and native Windows ARM64 builds are not supported. The Windows app does not capture ASIO-only inputs; they must be exposed as shared-mode Windows audio devices (WASAPI).

**Signing:** the Mac app/driver have local ad-hoc signatures; the .pkg is unsigned and not notarized. Windows app/setup are not Authenticode signed. Vendor VB-CABLE signatures are unchanged. Apple Developer ID / installer certificates and Windows code-signing credentials are not in the repository. For a public polished release, sign/notarize with your developer accounts; do not lower system security to bypass protection.

## Install / Установка

### macOS

Download `TankBridge-2.0.0-macOS-universal.pkg`. It installs `/Applications/TankBridge.app` and `/Library/Audio/Plug-Ins/HAL/TankBridgeAudio.driver`. Complete administrator approval and restart the Mac. Select **TankBridge Audio** as TankBridge's output and as the call app's microphone. Existing BlackHole installations are left in place and can still be selected instead.

Скачай общий .pkg: приложение и драйвер устанавливаются вместе, BlackHole скачивать отдельно не нужно. Подтверди установку и перезагрузи Mac. В TankBridge и в созвоне выбери **TankBridge Audio**. Старый BlackHole не удаляется.

### Windows

Download `TankBridge-2.0.0-Windows-x64-Setup.exe` (or unzip the portable ZIP). Run TankBridge. If **CABLE Input** is missing, click **Install virtual microphone / Установить драйвер**. The bundled original VB-Audio installer opens with a UAC request. Click Install Driver, finish and restart Windows. No separate download is needed.

Select physical microphone + USB guitar inputs in TankBridge. Select **CABLE Input** as its **output**. In the call app select **CABLE Output** as the **microphone**. These counterintuitive names are the vendor's: Input is where the mixer sends audio; Output is where the call reads it. Hear the call through headphones.

На Windows в TankBridge выбирай выход **CABLE Input**, а в приложении созвона — микрофон **CABLE Output**. Если кабеля ещё нет, установи его кнопкой внутри приложения и перезагрузи Windows. Пакет уже включён; отдельно скачивать его не нужно. VB-CABLE — donationware VB-Audio, поддержка автора приветствуется: https://vb-cable.com/ .

Both systems: guitar → processor → OUT → amplifier is the direct monitoring path; USB → computer provides the call signal. Disable call noise suppression/automatic gain for music where possible. TankBridge does not play the mixed microphone signal through the amp or speakers. No full desktop/system-audio capture is implemented.

## Build / Сборка

macOS with Command Line Tools (or full Xcode):

```sh
./test.sh
./packaging/macos/build-installer.sh
```

Builds app, driver and installer for both architectures. To build only the app for one architecture: `TB_ARCHS=arm64 ./build.sh`. You still need an installed virtual driver for routing.

Windows with .NET 10 SDK, PowerShell and Inno Setup 6:

```powershell
./packaging/windows/build.ps1
```

This downloads the pinned original VB-CABLE ZIP from the vendor and verifies its SHA-256; it is kept outside Git. NAudio 2.2.1 is restored from NuGet. Build outputs include a self-contained portable ZIP and setup EXE. CI builds both platforms on each push to main. Corresponding source is provided in the release's source archive.

## License / Лицензия

TankBridge app + Mac-driver integration: GPL-3.0-only, source in this repository. Vendor BlackHole source retains its copyright and license. VB-CABLE remains a separate proprietary donationware component, bundled unmodified under its redistribution conditions. See [third-party notices](../THIRD_PARTY_NOTICES.md).

## Uninstall / Удаление

Stop routing before uninstalling. On Mac, remove TankBridge.app and, only if you no longer need it, the **TankBridgeAudio.driver** bundle above using administrator approval, then restart. Do not remove other audio drivers. On Windows uninstall TankBridge through Apps; the shared VB-CABLE driver is intentionally retained. To remove it, use the original VB-CABLE setup's Remove Driver action as administrator and restart. Other applications may rely on that driver.
