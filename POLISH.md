# The Salt Ledger native review

The signed Apple Silicon package uses `a4eb61b8ab989d14e16ec639cb11167b69d0286c` on `feat/salt-ledger-polish-depth`. The original package and its source branch remain available. The executable SHA-256 is `49fdba4c615b5c090f95eefe89bec98ef0cb018a3437fab1dde567faa0e6b478`. [New app](</private/tmp/garnet-salt-ledger-a4eb61b/The Salt Ledger.app>) · [Native gallery](/private/tmp/garnet-salt-ledger-a4eb61b/Review.html) · [Signature and linked libraries](/private/tmp/garnet-salt-ledger-a4eb61b/signature.log)

## Foldport and ordinary input

I played the preserved release with keyboard events delivered to its native window. Reading the rack, speaking to the central sorter and pressing the interaction key at the east road did reach Wrack Steps. I could reproduce the difficulty finding the prerequisite from the street. The sign-consuming-input hypothesis did not reproduce on that route. [Original office and exit frames](/private/tmp/garnet-salt-ledger-a4eb61b/keyboard-original)

In the new package I began a fresh delivery, followed the red-striped awning, read pigeonhole eleven, took the slip to the sorter, left through the south door and walked east with the movement key held. Wrack Steps appeared without an interaction press. I walked into the rock bank and held forward again, opened the pause menu, returned to title, continued a quartet slot, walked in several directions, then selected Quit game. The application exited with status 0. The keyboard run used a temporary slot. A framebuffer observer captured frames on demand and sampled the walking sequence. [Road open](/private/tmp/garnet-salt-ledger-a4eb61b/keyboard/road-open.jpg) · [Crossing](/private/tmp/garnet-salt-ledger-a4eb61b/keyboard/automatic-crossing.jpg) · [Bank contact](/private/tmp/garnet-salt-ledger-a4eb61b/keyboard/ledge-contact.jpg) · [Held against bank](/private/tmp/garnet-salt-ledger-a4eb61b/keyboard/ledge-held.jpg) · [Quit](/private/tmp/garnet-salt-ledger-a4eb61b/keyboard/title-quit.jpg)

## Changes evaluated in play

|Pass|Observation and change|Native evidence|
|---|---|---|
|Regional depth|The original dock, forest and finale lacked distinctive middle-distance silhouettes. Added the cargo hoist and rigging, woodland works, kiln and portico details, distinct shelf and slate forms, raised bell frame and district lighting. Moved outdoor obstacle clusters with the curved route.|[First district pass](/private/tmp/garnet-salt-ledger-a4eb61b/passes/01-districts.jpg)|
|Staging and progression|Added planted and passing walk frames, distance-based phase and follower spacing, crew attack/cast/brace/hit poses, four familiar casts, updated battle camera and the three-tier class and equipment choices. Reviewed the district and combat views together.|[Field and combat pass](/private/tmp/garnet-salt-ledger-a4eb61b/passes/02-districts-combat.jpg) · [Summons pass](/private/tmp/garnet-salt-ledger-a4eb61b/passes/03-rites.jpg)|
|Route and collision|Expanded solid footprints and tested continuous movement past them. The first packaged tour found a blocked gap by the Pleat Fields witness. Moved the bench to reopen the gap and verified the route again at `719c72a`. Added explicit Foldport directions and automatic east crossing.|[Failed walk](/private/tmp/garnet-salt-ledger-a4eb61b/passes/pleat-blocked.log) · [Regression](/private/tmp/garnet-salt-ledger-a4eb61b/passes/pleat-green.log) · [Keyboard gait sequence](/private/tmp/garnet-salt-ledger-a4eb61b/Gait.jpg)|
|Material scale|Painted nine coordinated surfaces, projected them in world units, rebaked ground at about 110 pixels per metre, and used about 128 pixels per metre for new static scenery. Ridge surfaces share shore pigments. Replaced the Night Dial's blank face with enamel and preserved its moving hand. Restored the red office stripes after review revealed that the initial tint masked the landmark.|[Original and final views](/private/tmp/garnet-salt-ledger-a4eb61b/Materials.jpg) · [Eight final districts](/private/tmp/garnet-salt-ledger-a4eb61b/Districts.jpg)|
|Renderer|Packed fixed geometry by material and location and reused the visible title dock for the first delivery. Added frame-scoped reuse of scene, shadow and composite RGBA8 textures in the GL backend. The 95 native frame files before and after the GPU target change matched byte for byte.|[Pixel comparison](/private/tmp/garnet-salt-ledger-a4eb61b/passes/pixel-parity.txt) · [Renderer tests](/private/tmp/garnet-salt-ledger-a4eb61b/renderer-spec.log)|

## Campaign and saves

The signed native tour used campaign walking and menu actions with a route solver. It completed eight districts, eight pay tins, the town interiors, skiff, Underweir, four survey dockets, both optional fights, main finale, epilogue and a fresh delivery from the title. It trained and equipped a party, saved, restored and checked the active liner, tool, discipline and rite. Each member reached the focus capstone in the late-game route. Release suites passed 37 game, 23 model and scene-data, and 9 native GL examples. The game suite includes the earlier save format. [Walkthrough](/private/tmp/garnet-salt-ledger-a4eb61b/walkthrough.log) · [Gameplay tests](/private/tmp/garnet-salt-ledger-a4eb61b/game-spec.log) · [Engine tests](/private/tmp/garnet-salt-ledger-a4eb61b/engine-spec.log) · [Combat footage](</private/tmp/garnet-salt-ledger-a4eb61b/Night Watch.mp4>) · [Keyboard walking footage](</private/tmp/garnet-salt-ledger-a4eb61b/Keyboard walk.mp4>)

## Rendering and frame time

The game asks Garnet to extract the world, light and shadow views and to submit the scene, UI and presentation. A sample of the original at Wrack Steps found 1,001 of 1,505 main-thread samples in allocation while growing the shadow draw list. The new district batches keep static meshes and image resources resident across frames. The CPU still extracts visible geometry, updates moving objects and submits draw calls. The GL driver still handles framebuffer bindings and draw state. [Original process sample](/private/tmp/garnet-salt-ledger-a4eb61b/original-profile.txt)

|Final warm view|Scene draws|Present and swap median / p95|Render and synchronous readback median / p95|
|---|---:|---:|---:|
|Foldport|137|8.34 / 9.34 ms|51.88 / 55.81 ms|
|Sallow Weald|157|14.84 / 22.66 ms|52.92 / 59.61 ms|

Each group has 24 timed frames after warmup. The scene and UI render at 1536 × 960 and present to a 1920 × 1200 framebuffer. These are CPU wall times. A separate 720-frame visible Foldport run took 12.53 seconds for the original, 7.93 seconds immediately before GPU target reuse and 6.68 seconds in the final package. Another original game process was active on the machine during the comparison. The forest's short warm sample was slightly slower with pooling. These timings cover this host and these views. [Original 720 frames](/private/tmp/garnet-salt-ledger-a4eb61b/old-host.log) · [Before pooling](/private/tmp/garnet-salt-ledger-a4eb61b/passes/before-frame-reuse.log) · [Final 720 frames](/private/tmp/garnet-salt-ledger-a4eb61b/host.log)

## Limits and next check

The first title capture took 1.20 seconds including readback. First visits to the seven subsequent exterior districts took 0.66–0.87 seconds including synchronous capture. The visible run recorded 3,842 audio underrun frames. Next performance work should separate first-use mesh packing, texture decode, upload and audio refill on an ordinary district crossing.

Storefronts still use painted elevations, distant ridges repeat a common profile, diagonal headings share gait art and party members can overlap on narrow paths. A fresh player navigating the office unaided is the next check for discoverability. The 20–35 minute playtime is a design estimate. Physical gamepad play and first-time completion time remain unmeasured.
