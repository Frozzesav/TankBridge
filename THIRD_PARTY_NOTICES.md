# Third-party components / Сторонние компоненты

TankBridge application and its Mac audio-driver build are distributed under GPL-3.0-only; see LICENSE. Original TankBridge code © 2026 TankBridge contributors.

## macOS: TankBridge Audio (derived from BlackHole)

BlackHole source © 2019–2026 Existential Audio Inc., GPL-3.0. Unmodified source and its notices: vendor/blackhole/. Exact upstream revision: 6008d295ff00c8b57412a23564619963f4ecbeac (0.7.1).
Build-time names and bundle ID are changed. No official BlackHole installer, binary, logo, or icon is bundled. TankBridge Audio is an unofficial build, not endorsed by Existential Audio. Complete corresponding source and build scripts are in this repository and in each release's source archive.

## Windows: NAudio 2.2.1

NAudio is used under the MIT license. Copyright Mark Heath and contributors. Source: https://github.com/naudio/NAudio/tree/v2.2.1 . Its license is included in the Windows package (NAudio-LICENSE.txt).

## Windows: .NET runtime

The self-contained Windows distribution includes Microsoft .NET 10 runtime components. The runtime MIT license and third-party notices are included as DOTNET-LICENSE.txt and DOTNET-THIRD-PARTY-NOTICES.txt. Source: https://github.com/dotnet/runtime .

## Windows: VB-CABLE (separate proprietary component)

The original VBCABLE_Driver_Pack46.zip is included AS IS as a separate component under VB-Audio's distribution rules. It is NOT GPL-licensed and is NOT part of TankBridge's GPL source. Installation is optional and uses the original vendor installer with Windows administrator approval.

VB-CABLE is by VB-Audio: https://vb-cable.com/ / https://vb-audio.com/Cable/ .
**VB-CABLE is donationware; all participations are welcome.** Support / licenses: https://shop.vb-audio.com/ .
Distribution conditions: https://vb-audio.com/Services/licensing.htm# . Professional deployments in organizations where users cannot identify/support VB-CABLE independently require the appropriate VB-Audio licenses. Other VB-CABLE variants (A+B, C+D) are not bundled. Vendor copyright, installer, and notices remain unchanged.

Original download: https://download.vb-audio.com/Download_CABLE/VBCABLE_Driver_Pack46.zip
SHA-256: bc44e8974191a5a2427d6c979e2dab08dbb09925f3f435dfa2f0ba3e45b6eb90

The driver is not installed silently. You can use an existing installation instead.

## Русский

Исходники TankBridge и Mac-драйвера — GPL-3.0. Для Mac включена собственная сборка исходников BlackHole с отдельным именем TankBridge Audio; официальные бинарники и оформление BlackHole не распространяются. Для Windows включён отдельный неизменённый официальный пакет VB-CABLE по условиям автора. Это donationware VB-Audio, поддержка автора приветствуется; для профессионального развёртывания в организациях действуют условия лицензирования VB-Audio. Наличие VB-CABLE в архиве не делает его GPL-компонентом. Установка требует отдельного действия пользователя и прав администратора.
