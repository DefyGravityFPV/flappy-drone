# Media provenance

[`FlappyDrone-TX15.png`](FlappyDrone-TX15.png) is a 480 × 320 screenshot of the packaged Flappy Drone game in the TX-15 simulator from EdgeTX Companion 3.0.0 (`22b948b2`). The simulator launched the Tools entry from an isolated SD copy. The screenshot is the `play-dense.bmp` framebuffer from the [native replay](../../tools/native-tx15/run.ps1), after the first pipe clear. It was converted losslessly to RGB PNG at its original size.

[`assets/menu.png`](../../assets/menu.png) is the project's original title illustration, created with OpenAI image generation for Flappy Drone. The [menu builder](../../tools/build-menu.ps1) uses it to produce twenty 480 × 16 menu bands in [`sd/SCRIPTS/FlappyDrone/`](../../sd/SCRIPTS/FlappyDrone/).

[`point.wav`](../../sd/SCRIPTS/FlappyDrone/point.wav) is the game's original pipe-clear cue. It uses seeded noise shaped into a 120 ms filtered whoosh. Both standalone and cabinet packages use the same 32 kHz mono PCM file.

## Gameplay art

The [skyline](../../assets/gameplay/skyline.png) and [copper texture](../../assets/gameplay/copper.png) were created with OpenAI image generation for Flappy Drone. The [art builder](../../tools/build-gameplay-art.ps1) converts the skyline to the 480 × 232 playfield bitmap and samples the copper into shared pipe colors. The [renderer](../../sd/SCRIPTS/FlappyDrone/scene.lua) draws animated props and a tilting canopy within the drone's fixed 29 × 19 footprint.

The [RF lockout illustration](../../assets/gameplay/rf-lock.png) was created with OpenAI image generation. The art builder renders it as six 120 × 16 bands, starting at [`rf-lock-1.bmp`](../../sd/SCRIPTS/FlappyDrone/rf-lock-1.bmp). The launcher draws the reason and instructions live.
