<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <strong lang="ko">한국어</strong> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>EdgeTX용 다운로드</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Windows (x64)용 다운로드</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">모든 릴리스</a></p>

<p align="center">컬러 화면이 있는 EdgeTX 조종기에서 즐기는 무료 무한 FPV 아케이드 게임입니다. 구리 파이프 사이를 통과하세요. 코스가 진행될수록 속도가 빨라지고 틈은 좁아집니다.</p>

<p align="center"><a href="#설치"><strong>EdgeTX에 설치</strong></a> · <a href="#지원-조종기"><strong>지원 조종기</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">다른 게임</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="해 질 녘에 청록색 FPV 드론이 빨간 프로펠러를 돌리며 구리 파이프 사이를 날고 있는 모습"><br>
  <em>타이틀 화면용 생성 이미지</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="주황빛 조명이 비치는 격납고의 착륙대 위에 청록색 FPV 드론이 놓여 있는 모습"><br>
      <em>격납고 생성 이미지</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="청록색 FPV 드론이 구리 파이프 사이의 틈에 다가가는 모습"></a><br>
      <em>EdgeTX Companion에서 RadioMaster TX15로 플레이한 화면</em>
    </td>
  </tr>
</table>

## 지원 조종기

**320 × 240** 이상의 컬러 화면이 있는 EdgeTX 조종기가 필요합니다.

- **RadioMaster** TX15, TX16S MK3, GX15, GX10 및 각 모델의 MAX 버전
- **Jumper** T15 Pro, T15-H7, T18-H7, T22
- **FlySky** PA01, ST16
- **기타 지원 모델** iFlight Commando 14, HelloRadioSky V12 및 V15, SenduWing H17

<details>
<summary>최소 EdgeTX 버전과 테스트 범위</summary>

- **2.12.3** 대부분의 지원 조종기
- **2.12.4** GX15 및 GX15 MAX
- **2.12.5** Jumper T15-H7 및 T18-H7, HelloRadioSky V15, SenduWing H17
- **2.12.6** GX10 및 GX10 MAX

업데이트가 필요하면 게임에 필요한 버전이 표시됩니다. **RTN**을 누르면 종료할 수 있습니다.

TX15, T15 Pro, ST16, PA01은 EdgeTX Companion으로 테스트했습니다. 다른 조종기 프로필은 모의 입력으로 확인했습니다. 실제 조종기를 이용한 테스트는 아직 진행하지 않았습니다. [EdgeTX 하드웨어 안내](https://edgetx.org/supportedradios/)

</details>

## 설치

1. Releases에서 [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip)을 다운로드합니다. 모든 지원 조종기에 같은 ZIP 파일을 사용합니다.
2. **USB Storage**를 사용해 조종기의 내장 저장소나 SD 카드에 접근합니다. 분리할 수 있는 SD 카드는 카드 리더기로도 읽을 수 있습니다. ZIP의 압축을 풀 때 `SCRIPTS`가 최상위 폴더에 오도록 합니다.
3. **Model Setup**에서 **Internal RF**와 **External RF**를 모두 **Off**로 설정한 뒤 **Tools** 또는 **Apps**에서 **Flappy Drone**을 엽니다.

게임은 시작할 때와 비행 중에 두 RF 모듈이 모두 꺼져 있는지 확인합니다. [EdgeTX 공통 설정](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

조종 모드 1~4에서는 모두 왼쪽 스틱으로 고도를 조절합니다. **OK/Enter** 또는 화면에 표시된 스위치로 게임을 시작합니다. **RTN**으로 일시 정지하거나 종료할 수 있습니다.

게임은 조종기의 메뉴 언어를 따릅니다. 중국어 간체(简体中文)와 중국어 번체(繁體中文)를 포함해 28개 언어를 지원합니다. [언어 설정](../../CONTRIBUTING.md#radio-language)

## 빌드와 프로젝트 기여

[기여 안내서](../../CONTRIBUTING.md)에 따라 게임을 빌드할 수 있습니다. 처음에는 [초반 파이프의 틈을 넓혀 보고](../../CONTRIBUTING.md#make-a-first-change), 바꾼 결과를 EdgeTX와 아케이드 기기에서 각각 플레이해 보세요.

<details>
<summary>Windows 버전</summary>

64비트 Windows에서는 Releases의 [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip)을 다운로드해 압축을 풀고 **FlappyDrone.exe**를 엽니다. 인터페이스는 영어이며 키보드, Xbox 컨트롤러, USB로 연결한 조종기를 지원합니다. [USB 조종기 설정](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## 제작진

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Dong Nguyen의 *Flappy Bird*에서 영감을 받았습니다.

소스는 [Flappy Drone Free Distribution License 1.0](../../LICENSE)에 따라 공개됩니다. 게임, 이 라이선스가 적용되는 수정판, 다운로드는 모두 무료로 제공해야 합니다.
