<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <strong lang="zh-TW">繁體中文</strong>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>下載 EdgeTX 版</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>下載 Windows（x64）版</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">所有版本</a></p>

<p align="center">一款專為彩色螢幕 EdgeTX 遙控器打造的免費無盡 FPV 街機遊戲。飛行速度逐漸加快，銅管間隙越來越窄，試試你能飛多遠。</p>

<p align="center"><a href="#安裝"><strong>安裝到 EdgeTX</strong></a> · <a href="#支援的遙控器"><strong>支援的遙控器</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">更多遊戲</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="夕陽下，一架青綠色 FPV 無人機的紅色螺旋槳正在旋轉，機身從銅管之間飛過"><br>
  <em>生成的標題畫面插圖</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="一架青綠色 FPV 無人機停在機庫的降落平台上，周圍亮著琥珀色的燈"><br>
      <em>生成的機庫插圖</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="一架青綠色 FPV 無人機正飛向銅管之間的空隙"></a><br>
      <em>EdgeTX Companion 中的 RadioMaster TX15 遊戲畫面</em>
    </td>
  </tr>
</table>

## 支援的遙控器

需要配備 **320 × 240** 或更高解析度彩色螢幕的 EdgeTX 遙控器。

- **RadioMaster** TX15、TX16S MK3、GX15 和 GX10，含各款 MAX 版本
- **Jumper** T15 Pro、T15-H7、T18-H7 和 T22
- **FlySky** PA01 和 ST16
- **其他支援機型** iFlight Commando 14、HelloRadioSky V12 和 V15、SenduWing H17

<details>
<summary>EdgeTX 最低版本及測試範圍</summary>

- **2.12.3** 適用於清單中的大多數遙控器
- **2.12.4** 適用於 GX15 和 GX15 MAX
- **2.12.5** 適用於 Jumper T15-H7 和 T18-H7、HelloRadioSky V15、SenduWing H17
- **2.12.6** 適用於 GX10 和 GX10 MAX

若需要更新，遊戲會顯示所需版本。按 **RTN** 離開。

TX15、T15 Pro、ST16 和 PA01 已在 EdgeTX Companion 中測試。其他機型設定透過模擬輸入驗證。實機測試尚未進行。[EdgeTX 硬體參考](https://edgetx.org/supportedradios/)

</details>

## 安裝

1. 從 Releases 下載 [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip)。所有支援的遙控器都使用同一個 ZIP 檔。
2. 透過 **USB Storage** 存取遙控器的內建儲存空間或 SD 卡。可取出的 SD 卡也可以用讀卡機讀取。解壓縮 ZIP，讓 `SCRIPTS` 位於根目錄。
3. 在 **Model Setup** 中將 **Internal RF** 和 **External RF** 都設為 **Off**，再從 **Tools** 或 **Apps** 開啟 **Flappy Drone**。

遊戲在啟動時及飛行途中都會確認兩個射頻模組已關閉。[EdgeTX 通用設定](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

遙控器使用模式 1 至 4 時，遊戲都由左搖桿控制飛行高度。按 **OK/Enter** 或撥動畫面提示的開關即可開始。按 **RTN** 暫停或離開。

遊戲會依照遙控器的選單語言顯示，支援 28 種語言，包括簡體中文（简体中文）和繁體中文。[語言設定](../../CONTRIBUTING.md#radio-language)

## 建置與參與開發

依照[貢獻指南](../../CONTRIBUTING.md)建置遊戲。第一次修改可以先[加寬前幾組銅管的間隙](../../CONTRIBUTING.md#make-a-first-change)，再到 EdgeTX 和街機機台上試玩修改後的版本。

<details>
<summary>Windows 版本</summary>

在 64 位元 Windows 上，從 Releases 下載並解壓縮 [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip)，再開啟 **FlappyDrone.exe**。介面為英文，支援鍵盤、Xbox 控制器和透過 USB 連接的遙控器。[設定 USB 遙控器](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## 製作人員

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** 靈感來自 Dong Nguyen 的 *Flappy Bird*。

原始碼依 [Flappy Drone Free Distribution License 1.0](../../LICENSE) 提供。遊戲、該授權條款所涵蓋的修改版及下載內容均須免費提供。
