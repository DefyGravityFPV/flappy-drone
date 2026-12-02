<!-- Source README.md SHA256: 4a13e65936aea861f0901d6313ebe075e29e4740988dd340d4b3eda58dff908f -->

<p align="center">
  <a href="../../README.md" lang="en">English</a> · <a href="README.es.md" lang="es">Español</a> · <a href="README.fr.md" lang="fr">Français</a> · <a href="README.de.md" lang="de">Deutsch</a> · <strong lang="it">Italiano</strong> · <a href="README.pt-BR.md" lang="pt-BR">Português (Brasil)</a><br>
  <a href="README.nl.md" lang="nl">Nederlands</a> · <a href="README.pl.md" lang="pl">Polski</a> · <a href="README.tr.md" lang="tr">Türkçe</a> · <a href="README.uk.md" lang="uk">Українська</a> · <a href="README.ru.md" lang="ru">Русский</a> · <a href="README.ar.md" lang="ar" dir="rtl">العربية</a><br>
  <a href="README.hi.md" lang="hi">हिन्दी</a> · <a href="README.ja.md" lang="ja">日本語</a> · <a href="README.ko.md" lang="ko">한국어</a> · <a href="README.zh-CN.md" lang="zh-CN">简体中文</a> · <a href="README.zh-TW.md" lang="zh-TW">繁體中文</a>
</p>

<h1 align="center">Flappy Drone</h1>

<p align="center"><a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip"><strong>Scarica per EdgeTX</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip"><strong>Scarica per Windows (x64)</strong></a> · <a href="https://github.com/DefyGravityFPV/flappy-drone/releases">Tutte le versioni</a></p>

<p align="center">Un gioco arcade FPV gratuito e senza fine per radiocomandi EdgeTX con schermo a colori. Vola tra tubi di rame mentre il ritmo aumenta e i varchi si restringono.</p>

<p align="center"><a href="#installazione"><strong>Installa su EdgeTX</strong></a> · <a href="#radiocomandi-compatibili"><strong>Radiocomandi compatibili</strong></a> · <a href="https://github.com/DefyGravityFPV/game-portfolio">Altri giochi</a></p>

<p align="center">
  <img src="../../assets/menu.png" width="680" alt="Un drone FPV turchese con eliche rosse in rotazione vola tra tubi di rame al tramonto"><br>
  <em>Illustrazione generata per la schermata del titolo</em>
</p>

<table align="center">
  <tr>
    <td align="center">
      <img src="../../assets/gameplay/rf-lock.png" width="300" height="240" alt="Un drone FPV turchese è fermo su una piattaforma di atterraggio in un hangar illuminato da una luce ambrata"><br>
      <em>Illustrazione generata dell’hangar</em>
    </td>
    <td align="center">
      <a href="../media/FlappyDrone-TX15.png"><img src="../media/FlappyDrone-TX15.png" width="360" height="240" alt="Un drone FPV turchese si avvicina a un varco tra tubi di rame"></a><br>
      <em>Partita su RadioMaster TX15 in EdgeTX Companion</em>
    </td>
  </tr>
</table>

## Radiocomandi compatibili

Serve un radiocomando EdgeTX con schermo a colori di almeno **320 × 240** pixel.

- **RadioMaster** TX15, TX16S MK3, GX15 e GX10, comprese le relative versioni MAX
- **Jumper** T15 Pro, T15-H7, T18-H7 e T22
- **FlySky** PA01 e ST16
- **Altri modelli** iFlight Commando 14, HelloRadioSky V12 e V15, e SenduWing H17

<details>
<summary>Versioni minime di EdgeTX e test eseguiti</summary>

- **2.12.3** per la maggior parte dei modelli elencati
- **2.12.4** per GX15 e GX15 MAX
- **2.12.5** per Jumper T15-H7 e T18-H7, HelloRadioSky V15 e SenduWing H17
- **2.12.6** per GX10 e GX10 MAX

Se serve un aggiornamento, il gioco mostra la versione richiesta. Premi **RTN** per uscire.

TX15, T15 Pro, ST16 e PA01 sono stati provati in EdgeTX Companion. Gli altri profili sono stati verificati con comandi simulati. I test sui radiocomandi fisici sono ancora da fare. [Radiocomandi supportati da EdgeTX](https://edgetx.org/supportedradios/)

</details>

## Installazione

1. Scarica [`FlappyDrone-EdgeTX.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-EdgeTX.zip) dalla sezione **Releases**. Lo stesso archivio vale per tutti i radiocomandi elencati.
2. Usa **USB Storage** per accedere alla memoria interna o alla scheda SD del radiocomando. Se la scheda è rimovibile, puoi usare anche un lettore. Estrai lo ZIP in modo che `SCRIPTS` si trovi nella cartella principale.
3. In **Model Setup**, imposta **Internal RF** ed **External RF** su **Off**. Poi apri **Flappy Drone** dal menu **Tools** o **Apps**.

Il gioco verifica all’avvio e durante il volo che entrambi i moduli RF siano spenti. [Guida alla configurazione di EdgeTX](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md)

Nelle modalità da 1 a 4, lo stick sinistro regola la quota. Per iniziare una partita, premi **OK/Enter** oppure usa l’interruttore indicato sullo schermo. **RTN** mette in pausa o fa uscire dal gioco.

Il gioco usa la lingua dei menu del radiocomando e supporta 28 lingue, tra cui il cinese semplificato (简体中文) e il cinese tradizionale (繁體中文). [Opzioni di lingua](../../CONTRIBUTING.md#radio-language)

## Compila, amplia e contribuisci

La guida spiega come compilare il gioco. Come prima modifica, allarga i varchi tra i primi tubi e prova il risultato su EdgeTX e sul cabinato arcade. [Guida per contribuire](../../CONTRIBUTING.md) · [Prima modifica](../../CONTRIBUTING.md#make-a-first-change)

<details>
<summary>Versione per Windows</summary>

Su Windows a 64 bit, estrai [`FlappyDrone-Windows-x64.zip`](https://github.com/DefyGravityFPV/flappy-drone/releases/latest/download/FlappyDrone-Windows-x64.zip) dalla sezione **Releases** e apri **FlappyDrone.exe**. L’interfaccia è in inglese e supporta tastiera, controller Xbox e radiocomandi USB. [Configurare un radiocomando USB](https://github.com/DefyGravityFPV/game-portfolio/blob/main/edgetx/README.md#play-over-usb-on-windows)

</details>

## Crediti

**Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.** Ispirato a *Flappy Bird* di Dong Nguyen.

Il codice sorgente è disponibile secondo i termini della Flappy Drone Free Distribution License 1.0. Il gioco, le mod coperte dalla licenza e i download devono rimanere gratuiti. [Flappy Drone Free Distribution License 1.0](../../LICENSE)
