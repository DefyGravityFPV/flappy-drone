<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <strong lang="hi">हिन्दी</strong> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>EdgeTX के लिए डाउनलोड करें</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Windows (x64) के लिए डाउनलोड करें</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">सभी रिलीज़</a></p>

<p align="center">रंगीन स्क्रीन वाले EdgeTX रेडियो के लिए एक मुफ़्त, अंतहीन FPV आर्केड गेम। जैसे-जैसे रफ़्तार बढ़े और रास्ते सँकरे हों, अपने ड्रोन को ताँबे के पाइपों के बीच से निकालें।</p>

<p align="center"><a href="#flappy-install"><strong>EdgeTX पर इंस्टॉल करें</strong></a> · <a href="#flappy-radios"><strong>संगत रेडियो</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">और गेम</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="घूमते लाल प्रोपेलर वाला फ़िरोज़ी FPV ड्रोन सूर्यास्त के समय ताँबे के पाइपों के बीच उड़ रहा है"><br>
  <em>जनरेट किया गया शीर्षक चित्र</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="फ़िरोज़ी FPV ड्रोन सुनहरी रोशनी वाले हैंगर के लैंडिंग पैड पर खड़ा है"><br>
      <em>जनरेट किया गया हैंगर का चित्र</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="फ़िरोज़ी FPV ड्रोन ताँबे के पाइपों के बीच बने रास्ते की ओर बढ़ रहा है"></a><br>
      <em>EdgeTX Companion में RadioMaster TX15 पर गेमप्ले</em>
    </td>
  </tr>
</table>

<a name="flappy-radios"></a>

## संगत रेडियो

कम-से-कम **320 × 240** की रंगीन स्क्रीन वाला EdgeTX रेडियो चाहिए।

- **RadioMaster** TX15, TX16S MK3, GX15 और GX10, उनके MAX संस्करणों समेत
- **Jumper** T15 Pro, T15-H7, T18-H7 और T22
- **FlySky** PA01 और ST16
- **अन्य संगत मॉडल** iFlight Commando 14, HelloRadioSky V12 और V15, और SenduWing H17

<details>
<summary>EdgeTX के न्यूनतम संस्करण और परीक्षण</summary>

- **2.12.3** सूची के ज़्यादातर रेडियो के लिए
- **2.12.4** GX15 और GX15 MAX के लिए
- **2.12.5** Jumper T15-H7 और T18-H7, HelloRadioSky V15, और SenduWing H17 के लिए
- **2.12.6** GX10 और GX10 MAX के लिए

अपडेट की ज़रूरत होने पर गेम ज़रूरी संस्करण दिखाता है। बाहर निकलने के लिए **RTN** दबाएँ।

EdgeTX Companion में TX15, T15 Pro, ST16 और PA01 का परीक्षण किया गया। बाकी रेडियो प्रोफ़ाइल की जाँच सिम्युलेटेड इनपुट से हुई। असली रेडियो पर परीक्षण अभी बाकी है। [EdgeTX हार्डवेयर संदर्भ](https://edgetx.org/supportedradios/)

</details>

<a name="flappy-install"></a>

## इंस्टॉल कैसे करें

1. **Releases** से [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) डाउनलोड करें। सूची के सभी रेडियो के लिए यही ZIP है।
2. रेडियो की अंदरूनी स्टोरेज या SD कार्ड खोलने के लिए **USB Storage** इस्तेमाल करें। निकाले जा सकने वाले SD कार्ड के लिए कार्ड रीडर भी चलेगा। ZIP की फ़ाइलें निकालें ताकि `SCRIPTS` फ़ोल्डर सबसे ऊपर हो।
3. **Model Setup** में **Internal RF** और **External RF** को **Off** करें। फिर **Tools** या **Apps** से **Flappy Drone** खोलें।

गेम शुरू होते समय और उड़ान के दौरान जाँचता है कि दोनों RF मॉड्यूल बंद हैं। [EdgeTX सेटअप गाइड](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

मोड 1–4 में बाईं स्टिक से ऊँचाई नियंत्रित होती है। उड़ान शुरू करने के लिए **OK/Enter** दबाएँ या स्क्रीन पर बताया गया स्विच इस्तेमाल करें। **RTN** से गेम रोकें या बाहर निकलें।

गेम रेडियो के मेनू की भाषा अपनाता है। इसमें 28 भाषाएँ हैं, जिनमें सरलीकृत चीनी (简体中文) और पारंपरिक चीनी (繁體中文) शामिल हैं। [भाषा के विकल्प](../../CONTRIBUTING.md#radio-language)

## गेम बनाएँ, उसे बढ़ाएँ और योगदान दें

गेम बनाने के लिए [योगदान गाइड](../../CONTRIBUTING.md) देखें। पहले बदलाव के तौर पर [शुरुआती पाइपों के बीच का रास्ता चौड़ा करें](../../CONTRIBUTING.md#make-a-first-change) और उसे EdgeTX और आर्केड कैबिनेट, दोनों में आज़माएँ।

<details>
<summary>Windows संस्करण</summary>

64-बिट Windows पर **Releases** से [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) की फ़ाइलें निकालें। फिर **FlappyDrone.exe** चलाएँ। इंटरफ़ेस अंग्रेज़ी में है। आप कीबोर्ड, Xbox कंट्रोलर या USB रेडियो इस्तेमाल कर सकते हैं। [USB रेडियो सेटअप](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## श्रेय

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** डोंग न्गुएन के *Flappy Bird* से प्रेरित।

सोर्स कोड [Flappy Drone Free Distribution License 1.0](../../LICENSE) के तहत उपलब्ध है। गेम, लाइसेंस के तहत आने वाले बदलाव और डाउनलोड मुफ़्त रहने चाहिए।
