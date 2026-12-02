<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <strong lang="nl">Nederlands</strong> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>Download voor EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Download voor Windows (x64)</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">Alle releases</a></p>

<p align="center">Een gratis, eindeloos FPV-arcadespel voor EdgeTX-zenders met een kleurenscherm. Vlieg tussen koperen buizen door terwijl het tempo stijgt en de doorgangen smaller worden.</p>

<p align="center"><a href="#installatie"><strong>Installeren op EdgeTX</strong></a> · <a href="#ondersteunde-zenders"><strong>Ondersteunde zenders</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Meer spellen</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="Een turquoise FPV-drone met draaiende rode propellers vliegt bij zonsondergang tussen koperen buizen door"><br>
  <em>Gegenereerde illustratie voor het titelscherm</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="Een turquoise FPV-drone staat op een landingsplatform in een amberkleurig verlichte hangar"><br>
      <em>Gegenereerde illustratie van de hangar</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="Een turquoise FPV-drone nadert een opening tussen koperen buizen"></a><br>
      <em>Een spelronde op de RadioMaster TX15 in EdgeTX Companion</em>
    </td>
  </tr>
</table>

## Ondersteunde zenders

Je hebt een EdgeTX-zender nodig met een kleurenscherm van minstens **320 × 240** pixels.

- **RadioMaster** TX15, TX16S MK3, GX15 en GX10, inclusief de bijbehorende MAX-versies
- **Jumper** T15 Pro, T15-H7, T18-H7 en T22
- **FlySky** PA01 en ST16
- **Andere modellen** iFlight Commando 14, HelloRadioSky V12 en V15 en SenduWing H17

<details>
<summary>Minimale EdgeTX-versies en uitgevoerde tests</summary>

- **2.12.3** voor de meeste genoemde zenders
- **2.12.4** voor GX15 en GX15 MAX
- **2.12.5** voor Jumper T15-H7 en T18-H7, HelloRadioSky V15 en SenduWing H17
- **2.12.6** voor GX10 en GX10 MAX

Als je moet bijwerken, toont het spel de vereiste versie. Druk op **RTN** om af te sluiten.

De TX15, T15 Pro, ST16 en PA01 zijn getest in EdgeTX Companion. De overige profielen zijn gecontroleerd met gesimuleerde invoer. Tests op fysieke zenders moeten nog plaatsvinden. [EdgeTX-hardwareoverzicht](https://edgetx.org/supportedradios/)

</details>

## Installatie

1. Download [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) bij **Releases**. Je gebruikt hetzelfde ZIP-bestand voor alle genoemde zenders.
2. Open het interne geheugen of de SD-kaart van de zender via **USB Storage**. Voor een uitneembare SD-kaart kun je ook een kaartlezer gebruiken. Pak het ZIP-bestand uit zodat `SCRIPTS` in de hoofdmap staat.
3. Zet **Internal RF** en **External RF** op **Off** in **Model Setup**. Open daarna **Flappy Drone** via **Tools** of **Apps**.

Bij het starten en tijdens het vliegen controleert het spel of beide RF-modules zijn uitgeschakeld. [Handleiding voor het instellen van EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

In modus 1 tot en met 4 regel je de hoogte met de linkerknuppel. Met **OK/Enter** of de schakelaar die op het scherm staat begin je een ronde. **RTN** pauzeert of sluit het spel af.

Het spel volgt de menutaal van je zender en ondersteunt 28 talen, waaronder vereenvoudigd Chinees (简体中文) en traditioneel Chinees (繁體中文). [Taalopties](../../CONTRIBUTING.md#radio-language)

## Bouwen, uitbreiden en bijdragen

In de handleiding lees je hoe je het spel bouwt. Maak als eerste wijziging de doorgangen tussen de eerste buizen breder en probeer het resultaat op EdgeTX en op de arcadekast. [Handleiding voor bijdragers](../../CONTRIBUTING.md) · [Eerste wijziging](../../CONTRIBUTING.md#make-a-first-change)

<details>
<summary>Windows-versie</summary>

Op 64-bits Windows pak je [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) uit de sectie **Releases** uit. Open daarna **FlappyDrone.exe**. De interface is Engelstalig en werkt met een toetsenbord, Xbox-controller of USB-zender. [USB-zender instellen](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## Credits

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Geïnspireerd door *Flappy Bird* van Dong Nguyen.

De broncode is beschikbaar onder de Flappy Drone Free Distribution License 1.0. Het spel, de mods die onder de licentie vallen en downloads moeten gratis blijven. [Flappy Drone Free Distribution License 1.0](../../LICENSE)
