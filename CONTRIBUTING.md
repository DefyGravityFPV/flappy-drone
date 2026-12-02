# Contribute to Flappy Drone

[Game overview](README.md) · [Install on EdgeTX](README.md#install) · [Build and test](#build-and-test) · [Make a first change](#make-a-first-change)

## Start a contribution

From a clean clone, update `main` with a fast-forward and start a scoped branch. If you use a fork, fetch and merge from `upstream` and push to your fork's `origin`.

```powershell
git status --short
git fetch --prune origin
git switch main
git merge --ff-only origin/main
git switch -c codex/wider-opening
```

After making and checking the [example change](#make-a-first-change), review and stage only the files you intend to share.

```powershell
git diff --check
git diff -- sd/SCRIPTS/FlappyDrone/flight.lua
git add -- sd/SCRIPTS/FlappyDrone/flight.lua
git diff --cached --check
git diff --cached
git commit -m "Give first-time pilots more room"
git push --set-upstream origin HEAD
```

Open a GitHub pull request against the project's `main` and report the checks you ran. GitHub runs the [Windows contribution check](#windows-contribution-check) on the pull request. Keep packages, simulator captures and logs in ignored local folders.

## Build and test

- Install PowerShell 7.4 or later and a Lua 5.3 command-line interpreter. The replay was verified with Lua 5.3.6. The test discovers `lua5.3` on `PATH` by default. If your executable is `lua` or lives elsewhere, pass `-LuaPath lua` or `-LuaPath <full path>`. [PowerShell installation](https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-windows) · [Lua 5.3 releases](https://www.lua.org/ftp/)
- For a gameplay video or the native play check, use 64-bit Windows with the verified TX-15 simulator from Companion 3.0.0 (`22b948b2`). The recorder checks the simulator DLL hashes. Install `ffmpeg` with `libx264` and `ffprobe` on `PATH` for recording. For a different install directory, pass `-CompanionBin` to the package or native runner. [FFmpeg downloads](https://ffmpeg.org/download.html)
- Use Windows PowerShell 5.1 to regenerate the menu artwork or to run the Windows `.cmd` SD installer. A normal ZIP build uses the bitmap bands already in the checkout.

From the repository root, run the build followed by the full smoke test.

```powershell
pwsh -NoProfile -File tools/package.ps1
pwsh -NoProfile -File tools/test.ps1
```

The build writes the verified game ZIP to `dist/FlappyDrone-EdgeTX.zip`, a native simulator playthrough with game audio to `dist/FlappyDrone-Playthrough.mp4`, and the cabinet files to `dist/arcade-cabinet/flappy-drone/`. The simulator SD and raw test logs live under `.build/`. The full test exercises the packaged launcher with simulated EdgeTX APIs, RF lockout, all four stick modes, retry, score recovery, and cabinet parity. It also runs the modeled radio matrix in [controller-test.lua](tools/controller-test.lua). Its pilot results come from a model. Add `-Quick` to `tools/test.ps1` for the flight-only replay.

The [difficulty benchmark](tools/human-flight.lua) reports clears at 10, 30, and 50. It uses visible gaps sampled at 20 Hz, bounded stick travel, rounded aim, and reaction delay. The slower and delayed-turn profiles leave less time for each turn. The full test also checks that the cabinet clears and crashes in the same places under the same inputs.

### Windows contribution check

GitHub builds the EdgeTX and Windows players, exports the cabinet, and runs smoke tests and the translation check from a clean checkout. Run the EdgeTX and cabinet checks from the repository root with PowerShell and Lua on `PATH`. Replace `lua5.3` with the full path to your Lua executable if needed. See the [Windows player checks](#windows-player) below.

```powershell
pwsh -NoProfile -NonInteractive -File tools/package.ps1 -SkipPlaythrough
pwsh -NoProfile -NonInteractive -File tools/test.ps1 -LuaPath lua5.3
pwsh -NoProfile -NonInteractive -File tools/check-readme-translations.ps1 -Strict
```

This package-only check uses isolated fixtures and runs without Companion, video tools, or a physical radio.

### Windows player

Use 64-bit PowerShell 7, the Windows .NET Framework C# compiler, and the MSVC x64 build tools and Windows SDK. Run these commands from the repository root.

```powershell
pwsh -NoProfile -File tools/package-windows.ps1
pwsh -NoProfile -File tools/test-windows.ps1
```

On its first run, the build downloads and verifies the pinned Lua 5.3.6 source archive. For an offline build, use `-LuaArchive <path-to-lua-5.3.6.tar.gz>`. To reuse a trusted x64 Lua 5.3 DLL and skip the MSVC step, use `-LuaDll <path-to-lua53.dll>`. [Official Lua downloads and checksums](https://www.lua.org/ftp/)

Extract `dist/FlappyDrone-Windows-x64.zip` to a disposable folder and launch **FlappyDrone.exe**. Confirm that **Enter** starts a run and **Esc** pauses it. Open **Controls** with **C**. Check that an XInput controller's triggers change altitude and that **Capture low** and **Capture high** identify the axis and its direction for an attached USB joystick. The build writes an expanded test copy under `.build/` and generates the cabinet from the same source used by the radio package.

The automated Windows replay runs the built Lua engine with modeled controls and disposable score files. It exercises trigger release, reversed USB calibration, ambiguous axes, and a scored gap. Connect physical devices to check their Windows enumeration and input reports.

With FFmpeg and FFprobe on `PATH`, run `pwsh -NoProfile -File tools/record-windows.ps1` for a scripted playthrough with game audio. The recorder uses the packaged renderer and stores the MP4 in `dist/FlappyDrone-Windows-Playthrough.mp4`.

### Radio verification

- Windows Companion 3.0.0 (`22b948b2`) verified flight, retry, score saving, and Credits through the packaged Tools entry on the TX-15, Jumper T15 Pro, FlySky ST16, and 320 × 240 FlySky PA01. A separate TX-15 simulator based on stock EdgeTX 2.12.6 passed an earlier flight replay.
- The Lua tests exercise all 14 radio profiles, including TX16S MK3 and GX15. They test launch at the documented minimum, lockout one patch below it, and unverifiable firmware. RF tests cover both modules Off, either module On, unreadable state, a change during flight, unavailable artwork, and RTN. The profiles also cover stick modes 1–4, both stick types, and an OK-only profile. The remaining models still need Companion runs. Physical handset checks are pending.
- Score tests use disposable fixtures for normal save and reload, legacy or edited records, missing or wrong keys, recovery from a verified backup, and interrupted writes. Keep the SD score files out of packaged fixtures.

## Make a first change

Give new pilots more room in the opening pipes. In [flight.lua](sd/SCRIPTS/FlappyDrone/flight.lua), find `gapByScore` and change its first entry from `{0, 82}` to `{0, 90}`. The opening gap grows by eight pixels, and the game tapers to the next gap size by score three. The [standalone Tools launcher](sd/SCRIPTS/TOOLS/Flappy%20Drone.lua) and [cabinet adapter](arcade/adapter.lua) both use this table. Keep the one-point-per-gap rule in `flight.step`.

Run the [Windows contribution check](#windows-contribution-check) to rebuild the SD ZIP and cabinet export. The smoke test drives the shipped cabinet through `new`, `draw`, and `step` and compares its flight outcomes with the packaged standalone using the same inputs. It checks that neutral throttle clears the opening pipe for one point. Verify the standalone package with a disposable Windows SD folder.

```powershell
$fixturePath = Join-Path $PWD ('.build/install-sd-' + [guid]::NewGuid().ToString('N'))
$fixture = New-Item -ItemType Directory -Path $fixturePath -Force
'2.12.6' | Set-Content -LiteralPath (Join-Path $fixture.FullName 'edgetx.sdcard.version')
& '.\tools\install-edgetx.cmd' -SdRoot $fixture.FullName -NoEject
```

The installer reports the number of verified files. The fixture contains `SCRIPTS/TOOLS/Flappy Drone.lua` and the `SCRIPTS/FlappyDrone/` runtime folder. To exercise the installed ZIP through a native TX-15 simulator and save framebuffer captures, run the following from the repository root.

```powershell
pwsh -NoProfile -File tools/native-tx15/run.ps1
```

Compare `play-dense.bmp` with an unmodified run to see the wider early gaps. The stock launcher replay clears the first pipe, retries and checks that reopening the game preserves the best score. Confirm the score still advances by one when the drone clears a gap.

To test the on-radio reset, add `-ScoreReset` to the native command. It seeds an unsigned score in the disposable simulator SD, drives the two OK holds and RTN cancel, and checks that the old file is archived before a fresh score can be saved.

If you replace [menu.png](assets/menu.png), regenerate the twenty 480 × 16 bitmap bands before packaging. Run this from the repository root on Windows.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/build-menu.ps1
```

After changing the [skyline, copper, or RF lockout artwork](docs/media/README.md#gameplay-art), rebuild the runtime art before packaging. The title and RF lockout paint at most one 16-row band per callback after checking the decoded footprint plus a 12 KiB reserve. If a band fails, the launcher uses drawn artwork and keeps the instructions visible. Results use live drawing. The native 480 × 320 layout reuses one decoded playfield background if memory permits. The drawn playfield uses the same pipe and drone art on other layouts and in the cabinet.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/build-gameplay-art.ps1
```

## Arcade Cabinet Integration

The standard package command exports Cabinet API v1 under `dist/arcade-cabinet/flappy-drone/`. To build the cabinet alone, run this from the root of the checkout or a clean export of the selected Git tree. The build runs offline with PowerShell 7.4 or later and the committed source and media.

```powershell
pwsh -NoProfile -NonInteractive -File tools/export-arcade.ps1
Get-FileHash -Algorithm SHA256 dist/arcade-cabinet/flappy-drone/arcade.lua
```

To pin the cabinet source for a host, record the selected tag and its Git tree ID. With the selected tag checked out, run `git rev-parse 'HEAD^{tree}'`. Build from that tree and use the Lua hash to identify the exact export or pair a developer pilot with it.

The [adapter](arcade/adapter.lua) uses the same flight and rendering source as standalone. The export includes `arcade.lua`, three WAV cues, and the [project license and retained notices](LICENSE). The host owns its input routing, session lifecycle, records, and venue branding. On a radio, the host's entry point owns firmware and RF checks. Cabinet level and score both count cleared gaps.

The optional `credits` table supplies `title`, `creator`, and the complete `attribution` line for the host’s credits screen. Standalone players open Credits from the title with **PAGE>** on the TX-15 or by holding **OK / Enter** on the other supported radios.

### Run the test pilot

After building the cabinet, run these commands from the repository root with Lua 5.3 available. Use the same interpreter name or path you used for the standalone smoke test.

```powershell
pwsh -NoProfile -File tools/export-pilot.ps1
lua5.3 tools/pilot-test.lua
```

The opt-in script writes `dist/arcade-cabinet/flappy-drone/test/pilot.lua` with the SHA-256 of that export's exact `arcade.lua` bytes. For a separate fixture, pass `-ArcadeRoot <cabinet folder>` to the exporter and the same folder as the first argument to the Lua test. Regenerate the pilot after building a different cabinet revision. The test checks the pilot's representative seed and 32 additional courses.

A development host with Lua's `debug.getupvalue` available to its test loader passes the matching live session and seed to `pilot.new(run, seed)`. The returned policy observes visible gaps and returns a control sample at 20 Hz. Hold each sample over three 60 Hz simulation steps. The host runs the game, draws frames and saves records. Ship only the runtime cabinet files in player packages.

## Radio language

The standalone game reads the radio’s menu language on launch. If the radio reports no menu language, the game checks the voice language. Unknown languages and unavailable text resources fall back to English. Firmware lockout uses the built-in English text before it can safely load any SD resources. Cabinet API v1 retains its English labels.

| Languages | Codes |
| --- | --- |
| English, Spanish, French, German, Italian, Brazilian Portuguese, Dutch | `en`, `es`, `fr`, `de`, `it`, `pt_br`, `nl` |
| Danish, Swedish, Finnish, Czech, Slovak, Polish, Hungarian, Romanian | `da`, `sv`, `fi`, `cs`, `sk`, `pl`, `hu`, `ro` |
| Russian, Ukrainian, Turkish, Hebrew, Arabic, Hindi | `ru`, `uk`, `tr`, `he`, `ar`, `hi` |
| Indonesian, Vietnamese, Thai, Japanese, Korean | `id`, `vi`, `th`, `ja`, `ko` |
| Simplified Chinese, Traditional Chinese | `zh_cn`, `zh_tw` |

If your firmware offers fewer menu languages, put one code in `SCRIPTS/FlappyDrone/language.txt` on your SD card and reopen the game. Remove that file to return to auto-detection. For example, `zh_tw` always selects Traditional Chinese. Keep this local file with your SD card settings.

Edit [the message catalog](tools/locale-strings.lua) to change a translation. Preserve the format placeholders. To rebuild the radio text packs, use Windows PowerShell 5.1 or later, Lua 5.3, and FFmpeg with `drawtext` and text shaping. Use `-Download` to populate the local cache with the [pinned Noto fonts](tools/radio-fonts.tsv). The normal package build uses the committed packs. [Font notices](sd/SCRIPTS/FlappyDrone/FONT-LICENSES.txt)

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/build-radio-fonts.ps1 -LuaPath lua5.3 -Download
```

## README translations

Edit [README.md](README.md) as the English source. Keep the installation steps, radio compatibility, artwork and alt text, and links in sync in the editions listed at the top of that file.

Place translations in `docs/readme/` and use a language tag in the filename, such as `README.pt-BR.md`. Add each new edition to the selector in every README using its native language name. Bold the current edition and link to the others.

After reviewing a translation against the current English README, put the SHA-256 printed by the first command in its `Source README.md SHA256` comment. The second command checks the language selectors and flags stale editions.

```powershell
pwsh -NoProfile -File tools/check-readme-translations.ps1 -SourceHash
pwsh -NoProfile -File tools/check-readme-translations.ps1 -Strict
```
