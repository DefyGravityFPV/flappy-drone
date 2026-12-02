<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <strong lang="uk">Українська</strong> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>Завантажити для EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Завантажити для Windows (x64)</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">Усі випуски</a></p>

<p align="center">Безкоштовна FPV-аркада для пультів EdgeTX із кольоровим екраном. Летіть нескінченною трасою між мідними трубами. Що далі, то вужчі проміжки й вища швидкість.</p>

<p align="center"><a href="#установлення"><strong>Установити на EdgeTX</strong></a> · <a href="#сумісні-пульти"><strong>Сумісні пульти</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio/blob/main/docs/readme/README.uk.md">Інші ігри</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="Бірюзовий FPV-дрон із червоними пропелерами, що обертаються, летить між мідними трубами на заході сонця"><br>
  <em>Згенерована ілюстрація для титульного екрана</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="Бірюзовий FPV-дрон стоїть на посадковому майданчику в ангарі з бурштиновим освітленням"><br>
      <em>Згенерована ілюстрація ангара</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="Бірюзовий FPV-дрон наближається до проміжку між мідними трубами"></a><br>
      <em>Гра на RadioMaster TX15 в EdgeTX Companion</em>
    </td>
  </tr>
</table>

## Сумісні пульти

Потрібен пульт на EdgeTX із кольоровим екраном із роздільною здатністю щонайменше **320 × 240**.

- **RadioMaster** TX15, TX16S MK3, GX15 і GX10, зокрема їхні версії MAX
- **Jumper** T15 Pro, T15-H7, T18-H7 і T22
- **FlySky** PA01 і ST16
- **Інші моделі** iFlight Commando 14, HelloRadioSky V12 і V15, а також SenduWing H17

<details>
<summary>Мінімальні версії EdgeTX і результати перевірок</summary>

- **2.12.3** для більшості моделей зі списку
- **2.12.4** для GX15 і GX15 MAX
- **2.12.5** для Jumper T15-H7 і T18-H7, HelloRadioSky V15 і SenduWing H17
- **2.12.6** для GX10 і GX10 MAX

Якщо потрібно оновити прошивку, гра покаже потрібну версію. Для виходу натисніть **RTN**.

У EdgeTX Companion перевірили TX15, T15 Pro, ST16 і PA01. Інші профілі перевірили за допомогою імітації сигналів керування. Випробування на фізичних пультах ще попереду. [Перелік пультів EdgeTX](https://edgetx.org/supportedradios/)

</details>

## Установлення

1. Завантажте [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) із розділу Releases. Один архів підходить для всіх пультів зі списку.
2. У режимі **USB Storage** відкрийте внутрішню пам’ять або SD-картку пульта. Для знімної SD-картки також можна скористатися кардридером. Розпакуйте архів так, щоб папка `SCRIPTS` опинилася в кореневому каталозі.
3. У **Model Setup** установіть для **Internal RF** і **External RF** значення **Off**, а тоді запустіть **Flappy Drone** з меню **Tools** або **Apps**.

Під час запуску й польоту гра перевіряє, чи вимкнено обидва радіомодулі. [Налаштування EdgeTX для ігор](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.uk.md)

У режимах 1–4 за висоту відповідає лівий стік. Натисніть **OK/Enter** або скористайтеся перемикачем, вказаним на екрані, щоб почати гру. Кнопка **RTN** ставить гру на паузу або дає змогу вийти.

Гра використовує мову меню пульта й підтримує 28 мов, зокрема спрощену китайську (简体中文) і традиційну китайську (繁體中文). [Вибір мови](../../CONTRIBUTING.md#radio-language)

## Збірка, розвиток і участь у проєкті

Зберіть гру за [посібником для учасників проєкту](../../CONTRIBUTING.md). Для першої зміни [збільште проміжки між трубами на початку траси](../../CONTRIBUTING.md#make-a-first-change) й випробуйте результат на EdgeTX і у версії для аркадного автомата.

<details>
<summary>Версія для Windows</summary>

У 64-розрядній Windows розпакуйте [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) із розділу Releases й запустіть **FlappyDrone.exe**. Англомовний інтерфейс підтримує клавіатуру, контролер Xbox і пульт, під’єднаний через USB. [Налаштування підключення пульта через USB](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/docs/readme/README.uk.md#play-over-usb-on-windows)

</details>

## Автори

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Джерелом натхнення стала гра *Flappy Bird* Донга Нгуєна.

Вихідний код доступний на умовах [Flappy Drone Free Distribution License 1.0](../../LICENSE). Гра, модифікації, на які поширюється ліцензія, і файли для завантаження мають залишатися безкоштовними.
