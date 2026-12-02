<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <strong lang="zh-CN">简体中文</strong> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>下载 EdgeTX 版</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>下载 Windows（x64）版</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">所有版本</a></p>

<p align="center">一款为彩屏 EdgeTX 遥控器打造的免费无尽 FPV 街机游戏。飞行速度逐渐加快，铜管间隙不断缩小，试试看你能飞多远。</p>

<p align="center"><a href="#安装"><strong>安装到 EdgeTX</strong></a> · <a href="#支持的遥控器"><strong>支持的遥控器</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">更多游戏</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="夕阳下，一架青绿色 FPV 无人机转动红色螺旋桨，从铜管之间飞过"><br>
  <em>生成的标题画面插图</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="一架青绿色 FPV 无人机停在机库的降落平台上，周围亮着琥珀色的灯"><br>
      <em>生成的机库插图</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="一架青绿色 FPV 无人机正飞向铜管之间的空隙"></a><br>
      <em>EdgeTX Companion 中的 RadioMaster TX15 游戏画面</em>
    </td>
  </tr>
</table>

## 支持的遥控器

需要配备 **320 × 240** 或更高分辨率彩屏的 EdgeTX 遥控器。

- **RadioMaster** TX15、TX16S MK3、GX15 和 GX10，包括各款 MAX 版本
- **Jumper** T15 Pro、T15-H7、T18-H7 和 T22
- **FlySky** PA01 和 ST16
- **其他支持型号** iFlight Commando 14、HelloRadioSky V12 和 V15、SenduWing H17

<details>
<summary>EdgeTX 最低版本和测试范围</summary>

- **2.12.3** 适用于列表中的大多数遥控器
- **2.12.4** 适用于 GX15 和 GX15 MAX
- **2.12.5** 适用于 Jumper T15-H7 和 T18-H7、HelloRadioSky V15、SenduWing H17
- **2.12.6** 适用于 GX10 和 GX10 MAX

如果需要更新，游戏会显示所需版本。按 **RTN** 退出。

TX15、T15 Pro、ST16 和 PA01 已在 EdgeTX Companion 中测试。其他机型配置通过模拟输入进行了检查。实机测试尚未进行。[EdgeTX 硬件参考](https://edgetx.org/supportedradios/)

</details>

## 安装

1. 从 Releases 下载 [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip)。所有支持的遥控器都使用同一个 ZIP 文件。
2. 通过 **USB Storage** 访问遥控器的内置存储或 SD 卡。可拆卸的 SD 卡也可以用读卡器读取。解压 ZIP，使 `SCRIPTS` 位于根目录。
3. 在 **Model Setup** 中将 **Internal RF** 和 **External RF** 都设为 **Off**，然后在 **Tools** 或 **Apps** 中打开 **Flappy Drone**。

游戏会在启动和飞行过程中检查两个射频模块是否都已关闭。[EdgeTX 通用设置](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

遥控器使用模式 1 至 4 时，游戏均由左摇杆控制飞行高度。按 **OK/Enter** 或拨动屏幕提示的开关即可开始。按 **RTN** 暂停或退出。

游戏界面采用遥控器的菜单语言，支持 28 种语言，包括简体中文和繁体中文（繁體中文）。[语言设置](../../CONTRIBUTING.md#radio-language)

## 构建和参与贡献

按[贡献指南](../../CONTRIBUTING.md)构建游戏。想试着修改游戏，可以先[加宽开局的铜管间隙](../../CONTRIBUTING.md#make-a-first-change)，然后在 EdgeTX 和街机设备上试玩修改后的版本。

<details>
<summary>Windows 版</summary>

在 64 位 Windows 上，从 Releases 下载并解压 [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip)，然后打开 **FlappyDrone.exe**。界面为英语，支持键盘、Xbox 手柄和通过 USB 连接的遥控器。[USB 遥控器设置](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## 制作人员

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** 灵感来自 Dong Nguyen 的 *Flappy Bird*。

源代码依据 [Flappy Drone Free Distribution License 1.0](../../LICENSE) 提供。游戏、受该许可约束的修改版和下载内容均须免费提供。
