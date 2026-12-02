<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <strong lang="ja">日本語</strong> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>EdgeTX 版をダウンロード</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Windows (x64) 版をダウンロード</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">すべてのリリース</a></p>

<p align="center">カラー画面付きの EdgeTX 送信機で遊べる、無料のエンドレス FPV アーケードゲームです。進むほどスピードが上がり、銅パイプの隙間はどんどん狭くなります。</p>

<p align="center"><a href="#インストール"><strong>EdgeTX にインストール</strong></a> · <a href="#対応送信機"><strong>対応送信機</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">ほかのゲーム</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="青緑色のFPVドローンが赤いプロペラを回しながら、夕暮れの銅パイプの間を飛んでいる"><br>
  <em>タイトル画面の生成イラスト</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="琥珀色の照明に照らされた格納庫で、青緑色のFPVドローンが着陸台に止まっている"><br>
      <em>格納庫の生成イラスト</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="青緑色のFPVドローンが銅パイプの隙間に近づいている"></a><br>
      <em>RadioMaster TX15 のプレイ画面（EdgeTX Companion）</em>
    </td>
  </tr>
</table>

## 対応送信機

**320 × 240** 以上のカラー画面を搭載した EdgeTX 送信機が必要です。

- **RadioMaster** TX15、TX16S MK3、GX15、GX10（各 MAX 版を含む）
- **Jumper** T15 Pro、T15-H7、T18-H7、T22
- **FlySky** PA01、ST16
- **その他** iFlight Commando 14、HelloRadioSky V12・V15、SenduWing H17

<details>
<summary>EdgeTX の最低バージョンと動作確認</summary>

- **2.12.3** が一覧のほとんどの機種の最低バージョンです
- **2.12.4** は GX15 と GX15 MAX に必要です
- **2.12.5** は Jumper T15-H7 と T18-H7、HelloRadioSky V15、SenduWing H17 に必要です
- **2.12.6** は GX10 と GX10 MAX に必要です

更新が必要な場合は、ゲームに必要なバージョンが表示されます。**RTN** を押すと終了できます。

TX15、T15 Pro、ST16、PA01 は EdgeTX Companion で動作確認済みです。その他の機種プロファイルは模擬入力で確認しました。実機での動作確認は未実施です。[EdgeTX の対応ハードウェア](https://edgetx.org/supportedradios/)

</details>

## インストール

1. Releases から [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) をダウンロードします。対応送信機にはすべて同じ ZIP を使用します。
2. **USB Storage** を使い、送信機の内蔵ストレージまたは SD カードにアクセスします。取り外せる SD カードにはカードリーダーも使えます。ZIP を展開し、`SCRIPTS` が一番上の階層に来るようにします。
3. **Model Setup** で **Internal RF** と **External RF** を **Off** に設定し、**Tools** または **Apps** から **Flappy Drone** を開きます。

ゲームの起動時と飛行中に、両方の RF モジュールがオフであることを確認します。[EdgeTX 共通セットアップ](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

モード 1～4 では、いずれも左スティックで高度を操作します。**OK/Enter** または画面に表示されたスイッチで開始します。**RTN** で一時停止または終了します。

ゲームの表示は送信機のメニュー言語に従います。簡体字中国語（简体中文）と繁体字中国語（繁體中文）を含む 28 言語に対応しています。[言語設定](../../CONTRIBUTING.md#radio-language)

## ビルドと開発への参加

[開発ガイド](../../CONTRIBUTING.md)に従ってゲームをビルドできます。最初の変更として[序盤のパイプの隙間を広げ](../../CONTRIBUTING.md#make-a-first-change)、EdgeTX とアーケード筐体の両方で試してみましょう。

<details>
<summary>Windows 版</summary>

64 ビット版 Windows では、Releases から [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) を取得して展開し、**FlappyDrone.exe** を開きます。画面表示は英語です。キーボード、Xbox コントローラー、または USB 接続の送信機を使えます。[USB 送信機の設定](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## クレジット

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Dong Nguyen の *Flappy Bird* に着想を得ています。

ソースコードは [Flappy Drone Free Distribution License 1.0](../../LICENSE) のもとで公開されています。ゲーム、このライセンスが適用される改変版、およびダウンロードは、いずれも無償で提供する必要があります。
