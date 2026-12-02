<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <strong lang="ru">Русский</strong> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>Скачать для EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Скачать для Windows (x64)</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">Все выпуски</a></p>

<p align="center">Бесплатная FPV-аркада для пультов EdgeTX с цветным экраном. Летите по бесконечной трассе между медными трубами. Чем дальше, тем уже просветы и выше скорость.</p>

<p align="center"><a href="#установка"><strong>Установить на EdgeTX</strong></a> · <a href="#совместимые-пульты"><strong>Совместимые пульты</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Другие игры</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="Бирюзовый FPV-дрон с вращающимися красными пропеллерами летит между медными трубами на закате"><br>
  <em>Сгенерированная иллюстрация для титульного экрана</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="Бирюзовый FPV-дрон стоит на посадочной площадке в ангаре с янтарным освещением"><br>
      <em>Сгенерированная иллюстрация ангара</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="Бирюзовый FPV-дрон приближается к просвету между медными трубами"></a><br>
      <em>Игра на RadioMaster TX15 в EdgeTX Companion</em>
    </td>
  </tr>
</table>

## Совместимые пульты

Нужен пульт на EdgeTX с цветным экраном разрешением не ниже **320 × 240**.

- **RadioMaster** TX15, TX16S MK3, GX15 и GX10, включая их версии MAX
- **Jumper** T15 Pro, T15-H7, T18-H7 и T22
- **FlySky** PA01 и ST16
- **Другие модели** iFlight Commando 14, HelloRadioSky V12 и V15, а также SenduWing H17

<details>
<summary>Минимальные версии EdgeTX и результаты проверок</summary>

- **2.12.3** для большинства моделей из списка
- **2.12.4** для GX15 и GX15 MAX
- **2.12.5** для Jumper T15-H7 и T18-H7, HelloRadioSky V15 и SenduWing H17
- **2.12.6** для GX10 и GX10 MAX

Если нужно обновить прошивку, игра покажет требуемую версию. Для выхода нажмите **RTN**.

В EdgeTX Companion проверены TX15, T15 Pro, ST16 и PA01. Остальные профили проверены с имитацией сигналов управления. Испытания на реальных пультах ещё предстоят. [Список пультов EdgeTX](https://edgetx.org/supportedradios/)

</details>

## Установка

1. Скачайте [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) в разделе Releases. Один архив подходит для всех пультов из списка.
2. В режиме **USB Storage** откройте внутреннюю память или SD-карту пульта. Для съёмной SD-карты подойдёт и картридер. Распакуйте архив так, чтобы папка `SCRIPTS` оказалась в корне.
3. В **Model Setup** установите **Internal RF** и **External RF** в положение **Off**, затем запустите **Flappy Drone** из меню **Tools** или **Apps**.

При запуске и во время полёта игра проверяет, что оба радиомодуля выключены. [Настройка EdgeTX для игр](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

В режимах 1–4 высота управляется левым стиком. Для старта нажмите **OK/Enter** или используйте переключатель, указанный на экране. Кнопка **RTN** служит для паузы или выхода.

Игра использует язык меню пульта и поддерживает 28 языков, в том числе упрощённый китайский (简体中文) и традиционный китайский (繁體中文). [Языковые настройки](../../CONTRIBUTING.md#radio-language)

## Сборка, развитие и участие

Соберите игру по [руководству для участников](../../CONTRIBUTING.md). В качестве первого изменения [расширьте просветы между трубами в начале трассы](../../CONTRIBUTING.md#make-a-first-change) и испытайте результат на EdgeTX и в версии для аркадного автомата.

<details>
<summary>Версия для Windows</summary>

В 64-разрядной Windows распакуйте [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) из раздела Releases и запустите **FlappyDrone.exe**. Интерфейс на английском языке поддерживает клавиатуру, контроллер Xbox и пульт, подключённый по USB. [Настройка пульта по USB](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## Авторы

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Игра вдохновлена *Flappy Bird* Донга Нгуена.

Исходный код доступен на условиях [Flappy Drone Free Distribution License 1.0](../../LICENSE). Игра, модификации, на которые распространяется лицензия, и файлы для скачивания должны оставаться бесплатными.
