<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <strong lang="ar" dir="rtl">العربية</strong><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>تنزيل نسخة EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>تنزيل نسخة Windows (x64)</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">كل الإصدارات</a></p>

<p align="center" dir="rtl">لعبة أركيد مجانية بلا نهاية لطائرات FPV على أجهزة تحكم EdgeTX ذات الشاشات الملونة. حلّق بين الأنابيب النحاسية بينما تضيق الممرات وتزداد سرعة المسار.</p>

<p align="center" dir="rtl"><a href="#flappy-install"><strong>التثبيت على EdgeTX</strong></a> · <a href="#flappy-radios"><strong>أجهزة التحكم المدعومة</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">المزيد من الألعاب</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="طائرة FPV بلون فيروزي ومراوح حمراء تدور، تحلّق بين أنابيب نحاسية عند الغروب"><br>
  <em>رسم مولّد لشاشة العنوان</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="طائرة FPV فيروزية تستقر على منصة هبوط في حظيرة مضاءة بلون كهرماني"><br>
      <em>رسم مولّد للحظيرة</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="طائرة FPV فيروزية تقترب من ممر بين أنبوبين نحاسيين"></a><br>
      <em>لقطة لعب على RadioMaster TX15 في محاكي EdgeTX Companion</em>
    </td>
  </tr>
</table>

<div dir="rtl">

<a name="flappy-radios"></a>

## أجهزة التحكم المدعومة

تحتاج اللعبة إلى جهاز تحكم يعمل بنظام EdgeTX، بشاشة ملونة بدقة **320 × 240** على الأقل.

- **RadioMaster** طرازات TX15 وTX16S MK3 وGX15 وGX10، بما فيها إصدارات MAX
- **Jumper** طرازات T15 Pro وT15-H7 وT18-H7 وT22
- **FlySky** طرازا PA01 وST16
- **طرازات أخرى** iFlight Commando 14 وHelloRadioSky V12 وV15 وSenduWing H17

<details>
<summary>الحد الأدنى لإصدار EdgeTX والأجهزة التي اختُبرت</summary>

- **2.12.3** لمعظم الأجهزة المدرجة
- **2.12.4** لطرازي GX15 وGX15 MAX
- **2.12.5** لطرازات Jumper T15-H7 وT18-H7 وHelloRadioSky V15 وSenduWing H17
- **2.12.6** لطرازي GX10 وGX10 MAX

إذا احتجت إلى تحديث، يعرض لك التطبيق الإصدار المطلوب. اضغط **RTN** للخروج.

اختُبرت أجهزة TX15 وT15 Pro وST16 وPA01 في محاكي EdgeTX Companion. جرى التحقق من بقية ملفات تعريف الأجهزة باستخدام مدخلات محاكاة. لا تزال الاختبارات على أجهزة فعلية قيد الانتظار. [مرجع أجهزة EdgeTX](https://edgetx.org/supportedradios/)

</details>

<a name="flappy-install"></a>

## التثبيت

1. نزّل [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) من قسم **Releases**. تستخدم جميع الأجهزة المدرجة الملف نفسه.
2. استخدم **USB Storage** للوصول إلى ذاكرة جهاز التحكم الداخلية أو بطاقة SD. يمكنك أيضًا استخدام قارئ بطاقات إذا كانت بطاقة SD قابلة للإزالة. فكّ ضغط الملف بحيث يظهر المجلد `SCRIPTS` في المستوى الأعلى من وحدة التخزين.
3. اضبط **Internal RF** و**External RF** على **Off** في **Model Setup**، ثم افتح **Flappy Drone** من **Tools** أو **Apps**.

تتحقق اللعبة من إيقاف وحدتَي الإرسال اللاسلكي عند بدء التشغيل وأثناء الطيران. [دليل إعداد EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

في الأوضاع من 1 إلى 4، تتحكم عصا التحكم اليسرى في الارتفاع. اضغط **OK/Enter** أو استخدم المفتاح المشار إليه على الشاشة لبدء اللعب. اضغط **RTN** للإيقاف المؤقت أو الخروج.

تتبع اللعبة لغة قوائم جهاز التحكم وتدعم 28 لغة، منها الصينية المبسطة (简体中文) والصينية التقليدية (繁體中文). [خيارات اللغة](../../CONTRIBUTING.md#radio-language)

## بناء اللعبة وتطويرها والمساهمة فيها

اتّبع [دليل المساهمة](../../CONTRIBUTING.md) لبناء اللعبة. كتعديل أول يمكنك تجربته، [وسّع الممرات بين الأنابيب الأولى](../../CONTRIBUTING.md#make-a-first-change)، ثم جرّب النتيجة على EdgeTX وعلى جهاز الأركيد.

<details>
<summary>إصدار Windows</summary>

على Windows بإصدار 64 بت، فكّ ضغط [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) من قسم **Releases** وافتح **FlappyDrone.exe**. الواجهة باللغة الإنجليزية وتدعم لوحة المفاتيح ووحدة تحكم Xbox وجهاز تحكم لاسلكي متصل عبر USB. [إعداد جهاز التحكم عبر USB](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## الشكر والحقوق

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** اللعبة مستوحاة من *Flappy Bird* التي ابتكرها دونغ نغوين.

الشيفرة المصدرية متاحة بموجب [Flappy Drone Free Distribution License 1.0](../../LICENSE). يجب أن تظل اللعبة والتعديلات المشمولة بالترخيص والتنزيلات مجانية.

</div>
