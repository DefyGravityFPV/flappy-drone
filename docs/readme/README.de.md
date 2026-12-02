<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <strong lang="de">Deutsch</strong> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>Für EdgeTX herunterladen</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Für Windows (x64) herunterladen</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">Alle Versionen</a></p>

<p align="center">Ein kostenloses FPV-Arcadespiel ohne Ende für EdgeTX-Fernsteuerungen mit Farbdisplay. Fliege durch Lücken zwischen Kupferrohren, während das Tempo steigt und die Durchflüge enger werden.</p>

<p align="center"><a href="#installation"><strong>Auf EdgeTX installieren</strong></a> · <a href="#unterstützte-fernsteuerungen"><strong>Unterstützte Fernsteuerungen</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Weitere Spiele</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="Eine türkisfarbene FPV-Drohne mit rotierenden roten Propellern fliegt im Sonnenuntergang zwischen Kupferrohren"><br>
  <em>Generierte Illustration für den Titelbildschirm</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="Eine türkisfarbene FPV-Drohne steht auf einer Landeplattform in einem bernsteinfarben beleuchteten Hangar"><br>
      <em>Generierte Hangar-Illustration</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="Eine türkisfarbene FPV-Drohne nähert sich einer Lücke zwischen Kupferrohren"></a><br>
      <em>Spielszene auf einer RadioMaster TX15 in EdgeTX Companion</em>
    </td>
  </tr>
</table>

## Unterstützte Fernsteuerungen

Voraussetzung ist eine EdgeTX-Fernsteuerung mit einem Farbdisplay von mindestens **320 × 240** Pixeln.

- **RadioMaster** TX15, TX16S MK3, GX15 und GX10, einschließlich der jeweiligen MAX-Modelle
- **Jumper** T15 Pro, T15-H7, T18-H7 und T22
- **FlySky** PA01 und ST16
- **Weitere Modelle** iFlight Commando 14, HelloRadioSky V12 und V15 sowie SenduWing H17

<details>
<summary>EdgeTX-Mindestversionen und getestete Modelle</summary>

- **2.12.3** für die meisten aufgeführten Modelle
- **2.12.4** für GX15 und GX15 MAX
- **2.12.5** für Jumper T15-H7 und T18-H7, HelloRadioSky V15 und SenduWing H17
- **2.12.6** für GX10 und GX10 MAX

Falls ein Update erforderlich ist, zeigt das Spiel die benötigte Version an. Mit **RTN** beendest du das Spiel.

In EdgeTX Companion wurden TX15, T15 Pro, ST16 und PA01 getestet. Die übrigen Profile wurden mit simulierten Eingaben geprüft. Tests auf echten Fernsteuerungen stehen noch aus. [EdgeTX-Hardwareübersicht](https://edgetx.org/supportedradios/)

</details>

## Installation

1. Lade [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) unter **Releases** herunter. Dieselbe ZIP-Datei funktioniert mit allen aufgeführten Fernsteuerungen.
2. Greife über **USB Storage** auf den internen Speicher oder die SD-Karte der Fernsteuerung zu. Für eine herausnehmbare SD-Karte kannst du auch einen Kartenleser verwenden. Entpacke die ZIP-Datei so, dass `SCRIPTS` im Stammverzeichnis liegt.
3. Stelle **Internal RF** und **External RF** in **Model Setup** auf **Off**. Öffne dann **Flappy Drone** unter **Tools** oder **Apps**.

Das Spiel prüft beim Start und während des Flugs, ob beide HF-Module ausgeschaltet sind. [Allgemeine Einrichtung für EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

In den Modi 1 bis 4 steuerst du die Flughöhe mit dem linken Knüppel. Mit **OK/Enter** oder dem angezeigten Schalter startest du einen Durchgang. Mit **RTN** pausierst oder beendest du das Spiel.

Das Spiel übernimmt die Menüsprache deiner Fernsteuerung und unterstützt 28 Sprachen, darunter vereinfachtes Chinesisch (简体中文) und traditionelles Chinesisch (繁體中文). [Sprachoptionen](../../CONTRIBUTING.md#radio-language)

## Bauen, erweitern und mitarbeiten

Die Anleitung erklärt, wie du das Spiel baust. Vergrößere als erste Änderung die Lücken zwischen den ersten Rohren und probiere das Ergebnis auf EdgeTX und am Arcade-Automaten aus. [Anleitung zum Mitmachen](../../CONTRIBUTING.md) · [Erste Änderung](../../CONTRIBUTING.md#make-a-first-change)

<details>
<summary>Windows-Version</summary>

Entpacke unter 64-Bit-Windows [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) aus **Releases** und öffne **FlappyDrone.exe**. Die Oberfläche ist auf Englisch und unterstützt Tastaturen, Xbox-Controller und USB-Fernsteuerungen. [USB-Fernsteuerung einrichten](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## Mitwirkende

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Inspiriert von *Flappy Bird* von Dong Nguyen.

Der Quellcode steht unter der Flappy Drone Free Distribution License 1.0 zur Verfügung. Das Spiel, die von der Lizenz erfassten Mods und die Downloads müssen kostenlos bleiben. [Flappy Drone Free Distribution License 1.0](../../LICENSE)
