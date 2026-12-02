<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <strong lang="fr">Français</strong> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>Télécharger pour EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Télécharger pour Windows (x64)</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">Toutes les versions</a></p>

<p align="center">Un jeu d’arcade gratuit et sans fin pour radiocommandes EdgeTX à écran couleur. Pilotez un drone FPV entre des tuyaux de cuivre tandis que le défilement s’accélère et que les passages se resserrent.</p>

<p align="center"><a href="#installation"><strong>Installer sur EdgeTX</strong></a> · <a href="#radiocommandes-compatibles"><strong>Radiocommandes compatibles</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Plus de jeux</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="Un drone FPV turquoise aux hélices rouges vole entre des tuyaux de cuivre au coucher du soleil"><br>
  <em>Illustration générée pour l’écran titre</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="Un drone FPV turquoise posé sur une plateforme dans un hangar éclairé de lampes ambrées"><br>
      <em>Illustration générée du hangar</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="Un drone FPV turquoise s’approche d’une ouverture entre des tuyaux de cuivre"></a><br>
      <em>Partie sur une RadioMaster TX15 dans EdgeTX Companion</em>
    </td>
  </tr>
</table>

## Radiocommandes compatibles

Radiocommandes EdgeTX avec un écran couleur d’au moins **320 × 240** pixels.

- **RadioMaster** TX15, TX16S MK3, GX15 et GX10, versions MAX comprises.
- **Jumper** T15 Pro, T15-H7, T18-H7 et T22.
- **FlySky** PA01 et ST16.
- **Autres modèles** iFlight Commando 14, HelloRadioSky V12 et V15, et SenduWing H17.

<details>
<summary>Version minimale d’EdgeTX et essais</summary>

- **2.12.3** pour les autres modèles de la liste.
- **2.12.4** pour les GX15 et GX15 MAX.
- **2.12.5** pour les Jumper T15-H7 et T18-H7, la HelloRadioSky V15 et la SenduWing H17.
- **2.12.6** pour les GX10 et GX10 MAX.

Si une mise à jour est nécessaire, le jeu affiche la version requise. Appuyez sur **RTN** pour quitter.

Les TX15, T15 Pro, ST16 et PA01 ont été testées dans EdgeTX Companion. Les autres profils ont été vérifiés avec des entrées simulées. Les essais sur des radiocommandes physiques restent à faire. [Référence matérielle d’EdgeTX](https://edgetx.org/supportedradios/)

</details>

## Installation

1. Téléchargez [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) dans **Releases**. La même archive convient à tous les modèles compatibles.
2. Accédez à la carte SD ou à la mémoire interne avec **USB Storage**. Pour une carte amovible, un lecteur convient aussi. Extrayez l’archive pour placer `SCRIPTS` à la racine.
3. Dans **Model Setup**, réglez **Internal RF** et **External RF** sur **Off**. Ouvrez **Flappy Drone** dans **Tools** ou **Apps**.

Flappy Drone vérifie que les deux modules RF sont désactivés au démarrage et en vol. [Configuration commune EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

Dans les modes 1 à 4, le manche gauche règle l’altitude, **OK/Enter** ou l’interrupteur indiqué lance la partie et **RTN** permet de faire une pause ou de quitter.

Le jeu suit la langue des menus de votre radiocommande. Il prend en charge 28 langues, dont le chinois simplifié (简体中文) et le chinois traditionnel (繁體中文). [Options de langue](../../CONTRIBUTING.md#radio-language)

## Compiler, enrichir le jeu et contribuer

Compilez le jeu à l’aide du [guide de contribution](../../CONTRIBUTING.md). Pour une première modification, [élargissez les ouvertures entre les premiers tuyaux](../../CONTRIBUTING.md#make-a-first-change), puis essayez le résultat sous EdgeTX et sur la borne d’arcade.

<details>
<summary>Version Windows</summary>

Sous Windows 64 bits, extrayez [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) depuis **Releases** et ouvrez **FlappyDrone.exe**. L’interface est en anglais. Vous pouvez jouer au clavier, avec une manette Xbox ou avec une radiocommande USB. [Configurer une radiocommande en USB](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## Crédits

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Inspiré de *Flappy Bird*, de Dong Nguyen.

Le code source est disponible sous la [Flappy Drone Free Distribution License 1.0](../../LICENSE). Le jeu, les versions modifiées couvertes par la licence et les téléchargements doivent rester gratuits.
