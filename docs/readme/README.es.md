<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <strong lang="es">Español</strong> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>Descargar para EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Descargar para Windows (x64)</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">Todas las versiones</a></p>

<p align="center">Un juego arcade gratuito y sin fin para emisoras EdgeTX con pantalla en color. Pilota un dron FPV entre tuberías de cobre mientras el recorrido se acelera y los huecos se estrechan.</p>

<p align="center"><a href="#instalación"><strong>Instalar en EdgeTX</strong></a> · <a href="#emisoras-compatibles"><strong>Emisoras compatibles</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Más juegos</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="Un dron FPV turquesa con hélices rojas vuela entre tuberías de cobre al atardecer"><br>
  <em>Ilustración generada para la pantalla de título</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="Un dron FPV turquesa descansa sobre una plataforma en un hangar con luz ámbar"><br>
      <em>Ilustración generada del hangar</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="Un dron FPV turquesa se acerca a un hueco entre tuberías de cobre"></a><br>
      <em>Partida con una RadioMaster TX15 en EdgeTX Companion</em>
    </td>
  </tr>
</table>

## Emisoras compatibles

Emisoras EdgeTX con pantalla en color de **320 × 240** píxeles o más.

- **RadioMaster** TX15, TX16S MK3, GX15 y GX10, incluidas sus versiones MAX.
- **Jumper** T15 Pro, T15-H7, T18-H7 y T22.
- **FlySky** PA01 y ST16.
- **Otros modelos** iFlight Commando 14, HelloRadioSky V12 y V15, y SenduWing H17.

<details>
<summary>Versión mínima de EdgeTX y pruebas</summary>

- **2.12.3** para los demás modelos de la lista.
- **2.12.4** para GX15 y GX15 MAX.
- **2.12.5** para Jumper T15-H7 y T18-H7, HelloRadioSky V15 y SenduWing H17.
- **2.12.6** para GX10 y GX10 MAX.

Si hace falta actualizar, el juego indica la versión necesaria. Pulsa **RTN** para salir.

TX15, T15 Pro, ST16 y PA01 se probaron en EdgeTX Companion. Los demás perfiles se comprobaron con entradas simuladas. Las pruebas con emisoras físicas siguen pendientes. [Referencia de hardware de EdgeTX](https://edgetx.org/supportedradios/)

</details>

## Instalación

1. Descarga [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) desde **Releases**. El mismo archivo sirve para todas las emisoras compatibles.
2. Accede a la SD o a la memoria interna con **USB Storage**, o usa un lector para una SD extraíble. Descomprime el ZIP para que `SCRIPTS` quede en la raíz.
3. En **Model Setup**, pon **Internal RF** y **External RF** en **Off**. Abre **Flappy Drone** en **Tools** o **Apps**.

Flappy Drone comprueba que ambos módulos de RF estén apagados al arrancar y durante el vuelo. [Configuración común de EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

En los modos 1 a 4, la palanca izquierda controla la altura, **OK/Enter** o el interruptor indicado inicia la partida y **RTN** sirve para pausar o salir.

El juego sigue el idioma del menú de la emisora. Admite 28 idiomas, incluidos el chino simplificado (简体中文) y el chino tradicional (繁體中文). [Opciones de idioma](../../CONTRIBUTING.md#radio-language)

## Compila, amplía el juego y contribuye

Compila el juego con la [guía de contribución](../../CONTRIBUTING.md). Como primer cambio, [ensancha los huecos de las primeras tuberías](../../CONTRIBUTING.md#make-a-first-change) y prueba el resultado en EdgeTX y en la máquina recreativa.

<details>
<summary>Versión para Windows</summary>

En Windows de 64 bits, descomprime [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) de **Releases** y abre **FlappyDrone.exe**. La interfaz está en inglés y admite teclado, mando Xbox o emisora USB. [Configurar la emisora por USB](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## Créditos

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Inspirado en *Flappy Bird*, de Dong Nguyen.

El código fuente está disponible bajo la [Flappy Drone Free Distribution License 1.0](../../LICENSE). El juego, las modificaciones cubiertas por la licencia y las descargas deben seguir siendo gratuitos.
