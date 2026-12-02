<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <a href="README.it.md" lang="it">Italiano</a> · <strong lang="pt-BR">Português (Brasil)</strong><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>Baixar para EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Baixar para Windows (x64)</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">Todas as versões</a></p>

<p align="center">Um jogo arcade de FPV gratuito e sem fim para rádios EdgeTX com tela colorida. Voe entre tubos de cobre enquanto o ritmo acelera e as passagens ficam mais estreitas.</p>

<p align="center"><a href="#instalação"><strong>Instalar no EdgeTX</strong></a> · <a href="#rádios-compatíveis"><strong>Rádios compatíveis</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Mais jogos</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="Um drone FPV turquesa com hélices vermelhas girando voa entre tubos de cobre ao pôr do sol"><br>
  <em>Ilustração gerada para a tela de título</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="Um drone FPV turquesa está pousado em uma plataforma dentro de um hangar iluminado em tom âmbar"><br>
      <em>Ilustração gerada do hangar</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="Um drone FPV turquesa se aproxima de uma passagem entre tubos de cobre"></a><br>
      <em>Partida no RadioMaster TX15 pelo EdgeTX Companion</em>
    </td>
  </tr>
</table>

## Rádios compatíveis

Requer um rádio com EdgeTX e tela colorida de pelo menos **320 × 240** pixels.

- **RadioMaster** TX15, TX16S MK3, GX15 e GX10, incluindo as respectivas versões MAX
- **Jumper** T15 Pro, T15-H7, T18-H7 e T22
- **FlySky** PA01 e ST16
- **Outros modelos** iFlight Commando 14, HelloRadioSky V12 e V15 e SenduWing H17

<details>
<summary>Versões mínimas do EdgeTX e testes realizados</summary>

- **2.12.3** para a maioria dos modelos listados
- **2.12.4** para GX15 e GX15 MAX
- **2.12.5** para Jumper T15-H7 e T18-H7, HelloRadioSky V15 e SenduWing H17
- **2.12.6** para GX10 e GX10 MAX

Se precisar atualizar, o jogo mostra a versão exigida. Pressione **RTN** para sair.

TX15, T15 Pro, ST16 e PA01 passaram por testes no EdgeTX Companion. Os demais perfis foram verificados com comandos simulados. Os testes em rádios físicos ainda estão pendentes. [Rádios compatíveis com EdgeTX](https://edgetx.org/supportedradios/)

</details>

## Instalação

1. Baixe [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) na seção **Releases**. O mesmo ZIP serve para todos os rádios da lista.
2. Use **USB Storage** para acessar o armazenamento interno ou o cartão SD do rádio. Se o cartão for removível, você também pode usar um leitor. Extraia o ZIP de modo que a pasta `SCRIPTS` fique na raiz.
3. Em **Model Setup**, ajuste **Internal RF** e **External RF** para **Off**. Abra **Flappy Drone** em **Tools** ou **Apps**.

O jogo verifica se os dois módulos de RF estão desligados ao iniciar e durante o voo. [Guia de configuração do EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

Nos modos 1 a 4, o manche esquerdo controla a altitude. Pressione **OK/Enter** ou acione a chave indicada na tela para iniciar uma partida. Use **RTN** para pausar ou sair.

O jogo usa o idioma dos menus do rádio e oferece suporte a 28 idiomas, incluindo chinês simplificado (简体中文) e chinês tradicional (繁體中文). [Opções de idioma](../../CONTRIBUTING.md#radio-language)

## Compile, amplie e contribua

O guia explica como compilar o jogo. Para uma primeira alteração, aumente as passagens entre os primeiros tubos e experimente o resultado no EdgeTX e na máquina de arcade. [Guia de contribuição](../../CONTRIBUTING.md) · [Primeira alteração](../../CONTRIBUTING.md#make-a-first-change)

<details>
<summary>Versão para Windows</summary>

No Windows de 64 bits, extraia [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) da seção **Releases** e abra **FlappyDrone.exe**. A interface está em inglês. Você pode jogar com teclado, controle Xbox ou rádio USB. [Configurar um rádio USB](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## Créditos

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Inspirado em *Flappy Bird*, de Dong Nguyen.

O código-fonte está disponível sob a Flappy Drone Free Distribution License 1.0. O jogo, as modificações cobertas pela licença e os downloads devem continuar gratuitos. [Flappy Drone Free Distribution License 1.0](../../LICENSE)
