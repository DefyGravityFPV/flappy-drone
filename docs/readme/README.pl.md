<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <strong lang="pl">Polski</strong> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>Pobierz na EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Pobierz na Windows (x64)</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">Wszystkie wydania</a></p>

<p align="center">Darmowa gra zręcznościowa FPV z niekończącą się trasą na aparatury EdgeTX z kolorowym ekranem. Przelatuj między miedzianymi rurami. Z czasem prześwity się zwężają, a tempo rośnie.</p>

<p align="center"><a href="#instalacja"><strong>Zainstaluj na EdgeTX</strong></a> · <a href="#zgodność-z-aparaturą"><strong>Obsługiwane aparatury</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Więcej gier</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="Turkusowy dron FPV z wirującymi czerwonymi śmigłami przelatuje między miedzianymi rurami o zachodzie słońca"><br>
  <em>Wygenerowana grafika ekranu tytułowego</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="Turkusowy dron FPV stoi na lądowisku w hangarze oświetlonym bursztynowym światłem"><br>
      <em>Wygenerowana grafika hangaru</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="Turkusowy dron FPV zbliża się do prześwitu między miedzianymi rurami"></a><br>
      <em>Rozgrywka na RadioMaster TX15 w EdgeTX Companion</em>
    </td>
  </tr>
</table>

## Zgodność z aparaturą

Gra wymaga aparatury EdgeTX z kolorowym ekranem o rozdzielczości co najmniej **320 × 240**.

- **RadioMaster** TX15, TX16S MK3, GX15 i GX10, również w wersjach MAX
- **Jumper** T15 Pro, T15-H7, T18-H7 i T22
- **FlySky** PA01 i ST16
- **Pozostałe modele** iFlight Commando 14, HelloRadioSky V12 i V15 oraz SenduWing H17

<details>
<summary>Minimalne wersje EdgeTX i zakres testów</summary>

- **2.12.3** dla większości modeli z listy
- **2.12.4** dla GX15 i GX15 MAX
- **2.12.5** dla Jumper T15-H7 i T18-H7, HelloRadioSky V15 oraz SenduWing H17
- **2.12.6** dla GX10 i GX10 MAX

Jeśli potrzebna jest aktualizacja, gra wyświetli wymaganą wersję. Naciśnij **RTN**, aby wyjść.

W EdgeTX Companion sprawdzono TX15, T15 Pro, ST16 i PA01. Pozostałe profile sprawdzono z symulowanymi sygnałami sterowania. Testy na fizycznych aparaturach są jeszcze przed nami. [Dokumentacja sprzętu EdgeTX](https://edgetx.org/supportedradios/)

</details>

## Instalacja

1. Pobierz [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) z sekcji Releases. Wszystkie wymienione aparatury korzystają z tego samego archiwum.
2. Użyj **USB Storage**, aby uzyskać dostęp do pamięci wewnętrznej lub karty SD aparatury. Czytnik kart też się nadaje, jeśli kartę SD można wyjąć. Rozpakuj archiwum tak, aby folder `SCRIPTS` znalazł się w katalogu głównym.
3. W **Model Setup** ustaw **Internal RF** i **External RF** na **Off**, a następnie uruchom **Flappy Drone** z menu **Tools** lub **Apps**.

Przy uruchomieniu i podczas lotu gra sprawdza, czy oba moduły RF są wyłączone. [Konfiguracja EdgeTX dla gier](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

W trybach 1–4 za wysokość odpowiada lewy drążek. Aby wystartować, naciśnij **OK/Enter** lub użyj przełącznika wskazanego na ekranie. **RTN** wstrzymuje grę lub pozwala wyjść.

Gra korzysta z języka menu aparatury i obsługuje 28 języków, w tym chiński uproszczony (简体中文) i tradycyjny (繁體中文). [Wersje językowe](../../CONTRIBUTING.md#radio-language)

## Kompilowanie, rozwijanie i współtworzenie gry

Zbuduj grę zgodnie z [przewodnikiem dla współtwórców](../../CONTRIBUTING.md). Na początek [poszerz pierwsze prześwity między rurami](../../CONTRIBUTING.md#make-a-first-change) i sprawdź efekt na EdgeTX oraz w wersji na automat.

<details>
<summary>Wersja dla Windows</summary>

W 64-bitowym systemie Windows rozpakuj [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) z sekcji Releases i uruchom **FlappyDrone.exe**. Angielski interfejs obsługuje klawiaturę, kontroler Xbox lub aparaturę podłączoną przez USB. [Konfiguracja aparatury przez USB](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## Twórcy

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Inspiracją była gra *Flappy Bird* stworzona przez Donga Nguyena.

Kod źródłowy jest dostępny na zasadach [Flappy Drone Free Distribution License 1.0](../../LICENSE). Gra, mody objęte tą licencją i pliki do pobrania muszą pozostać bezpłatne.
