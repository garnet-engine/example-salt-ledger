# The Salt Ledger frame and audio measurements

The signed arm64 release was built from `d07e92316b046615ad145d8d1a722b87dc6cd03e` on `perf/salt-ledger-audio-district-loading`. Its packaged executable SHA-256 is `32670f3099693bdc2c28b3d40c876c716e89217accdd978b84a8b1ee6ab4feb2`. The test host was an Apple M5 Max running macOS 26.6.2. The application passes deep, strict ad-hoc signature verification. [Application](</private/tmp/garnet-salt-ledger-d07e923/The Salt Ledger.app>) · [Signature](/private/tmp/garnet-salt-ledger-d07e923/signature.log)

## GPU-completed throughput

Each pair ran sequentially with a visible GLFW window, scene and HUD at 1536 × 960, the existing 1024² directional shadow and a 1920 × 1200 framebuffer. Swap interval was zero for this table. Frame intervals include simulation, rendering, swap and a `glFinish` every 16 frames. The windows start and end on drained batches. FPS is completed frames divided by elapsed wall time. These measurements do not count physical display refreshes. Player mode retains the original swap-interval request of one.

| Warm view | Before p50 / p95 / p99 (ms) | After p50 / p95 / p99 (ms) | FPS before → after |
|---|---:|---:|---:|
| Foldport, fresh field | 4.13 / 11.31 / 13.72 | 2.37 / 3.93 / 4.29 | 205 → 399 |
| Dead Letter Office | 3.66 / 8.45 / 10.52 | 1.07 / 1.45 / 1.50 | 241 → 913 |
| Wrack Steps | 4.59 / 12.58 / 13.63 | 1.99 / 2.94 / 7.79 | 194 → 462 |
| Clamp Widow, three strikes | 5.42 / 38.65 / 42.77 | 2.30 / 3.68 / 7.41 | 78 → 382 |
| Sallow Weald, authored view | 6.63 / 9.64 / 32.41 | 4.54 / 7.23 / 7.93 | 134 → 211 |
| Night Watch, four companions | 4.22 / 41.06 / 45.83 | 1.66 / 2.77 / 4.60 | 84 → 542 |

Foldport and Night Watch used the two **exact packaged executables**, real keyboard events and an external swap timer. The 3.5-second dock window contained 688 and 1,392 completed frames. The late fight used identical staged quartet saves and six inputs covering strike, stamp, rite and brace. The measured windows contained 560 and 3,632 completed frames over about 6.7 seconds each. Both runs cleared docket seven and wrote byte-identical normal saves. One new Night Watch frame still took 68.7 ms. [Swap measurements](/private/tmp/garnet-salt-ledger-d07e923/night-statistics.txt) · [Keyboard harness and fixture construction](/private/tmp/garnet-salt-ledger-d07e923/evidence/night.py)

The other rows compare an instrumented build of the a4eb61b game source at its report descendant against the signed candidate's `SALT_PROFILE=1 SALT_UNCAPPED=1` mode. Both route probes walk to interaction points and exercise ordinary campaign gates, including the automatic east crossing. The windows contain 80 office, 80 Wrack, 208 Clamp Widow and 384 forest frames. A repeat delivered 213 fps in the forest with 8.18 ms p99 and 357 fps in the fight with 8.28 ms p99. Wrack's repeat p99 reached 11.07 ms. Host load, driver scheduling and CPU frequency can affect these short runs. [All frame distributions and spans](/private/tmp/garnet-salt-ledger-d07e923/frame-statistics.txt) · [Before trace](/private/tmp/garnet-salt-ledger-d07e923/before-uncapped.log) · [After trace](/private/tmp/garnet-salt-ledger-d07e923/after-uncapped.log)

### Forest-center median CPU spans

| Work (ms) | Before | After |
|---|---:|---:|
| Input, simulation and owner-thread service | 0.02 | 0.02 |
| Field update and scene extraction, including shadow casters | 1.44 | 1.46 |
| 3D GL submission, including shadow rendering | 2.74 | 2.57 |
| HUD recording or layout | 0.01 | <0.01 |
| HUD/composite GL submission | 1.99 | <0.01 |
| Window presentation submission | 0.03 | 0.05 |
| Swap | 0.38 | 0.42 |
| Completion wait on every sixteenth frame | 2.99 | 2.73 |

The GL spans are CPU wall time, which includes driver backpressure. The completion wait covers outstanding GPU commands. The benchmark does not assign GPU execution times to individual passes. The largest steady CPU saving came from reusing the rasterized HUD. The live presenter blends the world, animated strike marks and transparent HUD into the window. The retained HUD owns its texture outside the frame-target scope and shares label geometry between successive layouts. Two reusable depth extents cover the alternating shadow and scene passes. Static mesh and texture descriptors continue to use the renderer's existing device cache.

## First use and sound

These values use normal player swap settings, a fresh process and no readback. File cache state was uncontrolled. A crossing includes walking to the interaction point in the probe, the campaign transition and the first visible swap. The initial field-motion frame includes first gait use.

| Event | Before (ms) | After (ms) | Audio underrun delta before → after (48 kHz frames) |
|---|---:|---:|---:|
| Process launch to first visible title swap | 1,420 | 789 | Device starts after title |
| First walking animation | 169 | 5.5 | 4,283 → 0 |
| Enter Dead Letter Office | 466 | 12.4 | 3,618 → 0 |
| Foldport east road to Wrack Steps | 552 | 32.9 | 8,028 → 0 |
| Wrack east road to Sallow Weald | 657 | 78.9 | 12,879 → 0 |

The full 1,200-frame route recorded **29,122 → 0 underrun frames**. Both uncapped candidate runs also recorded zero. Peak resident memory for the normal route fell from **1,654 to 500 MiB**, and peak process footprint fell from **1,973 to 942 MiB**. The title still takes substantial startup work. First audio stats arrived about 912 ms after process launch in the new normal run. The standalone signed 720-frame repro took 1.78 seconds with zero underruns. Its synthetic movement lasts a fixed number of frames, so it covers a shorter walking distance on the faster build. [Before](/private/tmp/garnet-salt-ledger-d07e923/before-live.log) · [After](/private/tmp/garnet-salt-ledger-d07e923/after-live.log) · [720 frames](/private/tmp/garnet-salt-ledger-d07e923/host-720.log)

At the original forest entry, scene instantiation took 8.2 ms and scenery construction took 57.7 ms, including 52.1 ms packing furniture. Ground texture preparation alone took 424 ms, including 212 ms in the decoder. The image and mesh paths now bulk-copy contiguous scalar data. The content loader decodes predicted grounds, ridges, foliage and opening animation atlases on one worker. The GL owner publishes at most one ready texture per frame. Prediction uses the existing cache and revision checks. Entry still works synchronously if an asset is needed before it is ready.

At the new forest crossing the input/transition span was 11.0 ms, field build and extraction 31.8 ms, HUD preparation 4.7 ms and 3D submission 27.5 ms. District instantiation, batching and first-use GL work can still exceed the 10 ms budget. First Clamp Widow entry took 50.5 ms and its first strike took 32.4 ms.

A separate owner now creates, pumps and closes both mixer and audio device. Gameplay publishes a value snapshot of the listener, movement, combat and sound settings. The producer checks the snapshot on a 10 ms cadence and targets 3,072 queued frames (64 ms), replacing 4,096 steady and 18,432 transition frames (85 and 384 ms). End-to-end speaker latency was unmeasured. A native probe held the gameplay thread idle for 750 ms. Before, 19,755 frames were consumed with 17,730 missed. After, 36,603 were consumed with zero missed. [Before stall](/private/tmp/garnet-salt-ledger-d07e923/audio-stall-red.log) · [After stall](/private/tmp/garnet-salt-ledger-d07e923/audio-stall-green.log)

## Release verification

- All 95 scripted captures from the signed full campaign, including combat, matched the earlier package byte for byte. The tour completed the districts, interiors, optional encounters, finale, epilogue, save/load and title restart. [Pixel hashes](/private/tmp/garnet-salt-ledger-d07e923/capture-parity.log) · [Walkthrough](/private/tmp/garnet-salt-ledger-d07e923/walkthrough.log)
- A separate live-window comparison rendered both presentation paths against the same scene. At most 838 of 2,304,000 pixels differed by more than three RGB code values in the six views. The largest difference was on animated strike edges. Separate window blending and resampling introduce small edge differences. Readback comparisons were excluded from all speed samples. [Layer comparisons](/private/tmp/garnet-salt-ledger-d07e923/layer-parity.log)
- Keyboard play began a fresh delivery, navigated around the quay obstacle, entered the office, obtained the slip, unlocked the road, left by the south door, crossed east by holding D and quit with status zero. Positions and progress were read from saves made through the pause menu. An initial straight-line navigation attempt stopped at a blocker, so the successful run used collision-aware waypoints. [Keyboard run](/private/tmp/garnet-salt-ledger-d07e923/keyboard-route.log) · [First approach](/private/tmp/garnet-salt-ledger-d07e923/keyboard.log)
- Independent release suites passed 38 gameplay, 33 graphics, 23 model/scene-data and 11 native GL examples. The baseline failed the single-buffer allocation tests and the alternating-depth attachment test. [Gameplay](/private/tmp/garnet-salt-ledger-d07e923/game-final.log) · [Graphics](/private/tmp/garnet-salt-ledger-d07e923/graphics-final.log) · [Model and scene data](/private/tmp/garnet-salt-ledger-d07e923/engine-spec.log) · [Native GL](/private/tmp/garnet-salt-ledger-d07e923/renderer-spec.log)
