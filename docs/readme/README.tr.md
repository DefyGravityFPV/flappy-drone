<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <strong lang="tr">Türkçe</strong> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>EdgeTX için indir</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Windows (x64) için indir</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">Tüm sürümler</a></p>

<p align="center">Renkli ekranlı EdgeTX kumandaları için ücretsiz, sonsuz bir FPV arcade oyunu. Parkur hızlanıp açıklıklar daralırken bakır boruların arasından uçun.</p>

<p align="center"><a href="#kurulum"><strong>EdgeTX'e yükle</strong></a> · <a href="#kumanda-uyumluluğu"><strong>Desteklenen kumandalar</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Diğer oyunlar</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="Dönen kırmızı pervaneleri olan turkuaz bir FPV dronu gün batımında bakır boruların arasından uçuyor"><br>
  <em>Oluşturulan başlık ekranı görseli</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="Turkuaz bir FPV dronu, kehribar rengi ışıkla aydınlatılmış bir hangarın iniş platformunda duruyor"><br>
      <em>Oluşturulan hangar görseli</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="Turkuaz bir FPV dronu bakır borular arasındaki açıklığa yaklaşıyor"></a><br>
      <em>EdgeTX Companion'da RadioMaster TX15 ile oynanış</em>
    </td>
  </tr>
</table>

## Kumanda uyumluluğu

En az **320 × 240** çözünürlüklü renkli ekrana sahip bir EdgeTX kumandası gerekir.

- **RadioMaster** TX15, TX16S MK3, GX15 ve GX10, MAX sürümleri dâhil
- **Jumper** T15 Pro, T15-H7, T18-H7 ve T22
- **FlySky** PA01 ve ST16
- **Diğer modeller** iFlight Commando 14, HelloRadioSky V12 ve V15, SenduWing H17

<details>
<summary>Gerekli EdgeTX sürümleri ve test kapsamı</summary>

- Listedeki çoğu kumanda için **2.12.3**
- GX15 ve GX15 MAX için **2.12.4**
- Jumper T15-H7 ve T18-H7, HelloRadioSky V15 ve SenduWing H17 için **2.12.5**
- GX10 ve GX10 MAX için **2.12.6**

Bir güncelleme gerekiyorsa oyun gerekli sürümü gösterir. Çıkmak için **RTN** tuşuna basın.

TX15, T15 Pro, ST16 ve PA01, EdgeTX Companion'da test edildi. Diğer profiller simüle edilmiş kumanda girdileriyle kontrol edildi. Fiziksel kumanda testleri sırada. [EdgeTX kumanda listesi](https://edgetx.org/supportedradios/)

</details>

## Kurulum

1. Releases bölümünden [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) dosyasını indirin. Listedeki tüm kumandalar aynı ZIP dosyasını kullanır.
2. **USB Storage** ile kumandanın dâhili belleğine veya SD kartına erişin. Çıkarılabilir SD kartlar için kart okuyucu da kullanabilirsiniz. ZIP dosyasını `SCRIPTS` klasörü kök dizinde kalacak şekilde açın.
3. **Model Setup** menüsünde **Internal RF** ve **External RF** ayarlarını **Off** yapın. Ardından **Flappy Drone** oyununu **Tools** veya **Apps** menüsünden açın.

Oyun, başlangıçta ve uçuş sırasında her iki RF modülünün de kapalı olduğunu kontrol eder. [Oyunlar için EdgeTX kurulumu](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

Kumanda modu 1–4 arasında hangisi olursa olsun, irtifayı sol çubukla ayarlayın. Oyunu başlatmak için **OK/Enter** tuşuna basın veya ekranda gösterilen anahtarı kullanın. **RTN** oyunu duraklatır veya oyundan çıkarır.

Oyun kumandanın menü dilini kullanır. Basitleştirilmiş Çince (简体中文) ve Geleneksel Çince (繁體中文) dâhil 28 dili destekler. [Dil seçenekleri](../../CONTRIBUTING.md#radio-language)

## Derleme, geliştirme ve katkı

Oyunu [katkı kılavuzunu](../../CONTRIBUTING.md) izleyerek derleyin. İlk oynanabilir değişiklik olarak [başlangıçtaki boru açıklıklarını genişletin](../../CONTRIBUTING.md#make-a-first-change) ve sonucu EdgeTX'te ve arcade kabininde deneyin.

<details>
<summary>Windows sürümü</summary>

64 bit Windows'ta Releases bölümünden indirdiğiniz [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) dosyasını açın ve **FlappyDrone.exe** dosyasını çalıştırın. İngilizce arayüz klavye, Xbox kumandası ve USB üzerinden bağlanan radyo kumandasını destekler. [USB kumanda kurulumu](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## Yapımcılar

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Dong Nguyen'in *Flappy Bird* oyunundan esinlenilmiştir.

Kaynak kodu [Flappy Drone Free Distribution License 1.0](../../LICENSE) kapsamında erişime açıktır. Oyun, lisans kapsamındaki modlar ve indirilebilir dosyalar ücretsiz kalmalıdır.
