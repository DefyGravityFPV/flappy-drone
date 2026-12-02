<p align="center">
  <strong lang="en">English</strong> · <a href="docs/readme/README.es.md" lang="es">Español</a> · <a href="docs/readme/README.fr.md" lang="fr">Français</a> · <a href="docs/readme/README.de.md" lang="de">Deutsch</a> · <a href="docs/readme/README.it.md" lang="it">Italiano</a> · <a href="docs/readme/README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="docs/readme/README.nl.md" lang="nl">Nederlands</a> · <a href="docs/readme/README.pl.md" lang="pl">Polski</a> · <a href="docs/readme/README.tr.md" lang="tr">Türkçe</a> · <a href="docs/readme/README.uk.md" lang="uk">Українська</a> · <a href="docs/readme/README.ru.md" lang="ru">Русский</a> · <a href="docs/readme/README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="docs/readme/README.hi.md" lang="hi">हिन्दी</a> · <a href="docs/readme/README.ja.md" lang="ja">日本語</a> · <a href="docs/readme/README.ko.md" lang="ko">한국어</a> · <a href="docs/readme/README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="docs/readme/README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>Download for EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Download for Windows (x64)</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">All releases</a></p>

<p align="center">A free, endless FPV arcade game for color EdgeTX radios. Fly through copper pipes as the gaps tighten and the course speeds up.</p>

<p align="center"><a href="#install"><strong>Install on EdgeTX</strong></a> · <a href="#radio-compatibility"><strong>Supported radios</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">More games</a></p>

<p align="center">
  <img src="assets/menu.png" width="680" alt="A teal FPV drone with spinning red propellers flies between copper pipes at sunset"><br>
  <em>Generated title art</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="assets/gameplay/rf-lock.png" width="300" height="240" alt="A teal FPV drone resting on a landing pad in an amber-lit hangar"><br>
      <em>Generated hangar art</em>
    </td>
    <td align="center">
      <a href="docs/media/FlappyDrone-TX15.png"><img src="docs/media/FlappyDrone-TX15.png" width="360" height="240" alt="A teal FPV drone approaching a gap between copper pipes"></a><br>
      <em>RadioMaster TX15 gameplay in EdgeTX Companion</em>
    </td>
  </tr>
</table>

## Radio compatibility

Requires a color EdgeTX radio with a screen of at least **320 × 240**.

- **RadioMaster** TX15, TX16S MK3, GX15, and GX10, including their MAX versions
- **Jumper** T15 Pro, T15-H7, T18-H7, and T22
- **FlySky** PA01 and ST16
- **Also supported** iFlight Commando 14, HelloRadioSky V12 and V15, and SenduWing H17

<details>
<summary>Minimum EdgeTX versions and test coverage</summary>

- **2.12.3** for most listed radios
- **2.12.4** for GX15 and GX15 MAX
- **2.12.5** for Jumper T15-H7 and T18-H7, HelloRadioSky V15, and SenduWing H17
- **2.12.6** for GX10 and GX10 MAX

If an update is needed, the game shows the required version. Press **RTN** to exit.

Companion tests covered TX15, T15 Pro, ST16, and PA01. Other profiles were checked with modeled inputs. Hands-on radio testing is pending. [EdgeTX hardware reference](https://edgetx.org/supportedradios/)

</details>

## Install

1. Download [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip). All listed radios use the same ZIP.
2. Use **USB Storage** to access the radio’s built-in storage or SD card. For a removable SD card, a card reader also works. Extract the ZIP so `SCRIPTS` is at the top level.
3. Set **Internal RF** and **External RF** to **Off** in **Model Setup**, then open **Flappy Drone** from **Tools** or **Apps**.

The game checks that both RF modules are off at startup and during flight. [Shared EdgeTX setup](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

The game maps the left stick to height in modes 1–4. **OK/Enter** or the switch shown on screen starts a run. **RTN** pauses or exits.

The game follows your radio’s menu language and supports 28 languages, including Simplified Chinese (简体中文) and Traditional Chinese (繁體中文). [Language options](CONTRIBUTING.md#radio-language)

## Build, extend, and contribute

Build the game with the [contributor guide](CONTRIBUTING.md). For a first playable change, [widen the opening pipe gaps](CONTRIBUTING.md#make-a-first-change) and try the result on EdgeTX and in the arcade cabinet.

<details>
<summary>Windows version</summary>

On 64-bit Windows, extract [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) and open **FlappyDrone.exe**. The English interface supports a keyboard, Xbox controller, or USB radio. [USB radio setup](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## Credits

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Inspired by Dong Nguyen’s *Flappy Bird*.

The source is available under the [Flappy Drone Free Distribution License 1.0](LICENSE). The game, covered mods, and downloads must stay free.
