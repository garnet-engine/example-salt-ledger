# The Salt Ledger

On Vellum Isle each household has a line on a brass drum. When the drum turns, a system of mountain sluices distributes the tide between tidal gardens, salt pans and the ferry channel. At dawn a blank line appears. By noon an entire street is knee-deep in seawater. Play one circuit from the last dry mail counter to the headworks, following the people whose signatures made the flood possible.

## Route and dramatic beats

|Chapter / place|Staging, people and landmark|Gate, encounter and consequence|
|---|---|---|
|1. Foldport|Tall blue pitched roofs, stacked slipways, gulls, copper address plates. The post office has a dry upper landing.|Courier Enna finds her mother's address erased. Inspect the office counter for the cancelled slip.|
|2. Wrack Steps|Amber beach under leaning black basalt ribs. Retired divers mend baskets by a tide stair.|Drain the stranded mail cage by defeating the Clamp Widow. Diver Pell joins to trace his missing salvage crew. Optional washed-up pay tin.|
|3. Sallow Weald|Pollarded trees, resin jars, layered olive canopy and sawdust trail.|Follow blue survey ribbons. Resin ticks guard a surveyor's cache. The embossed cancellation came from upriver.|
|4. Kilnwick|Umber kiln domes, white vents and ceramic gutters. Potters fire emergency drain tiles.|Inside the tally house, kiln accountant Issa admits she forged the order to save the furnaces. Joins to strike it out in person.|
|5. Pleat Fields|Gold terrace strips, linen wind vanes and vacant stilt granaries.|Defeat a Harrow Kite on the wind deck. Release the spillway to reopen the coast maintenance path.|
|6. Plumbrest|Slate survey towers, purple awnings, brass sighting vanes. Witnesses have barricaded the weighing room.|Deposed inspector Orro joins with the fourth counterseal. His former deputy is locking in a permanent flood easement.|
|7. Needle Rise|Indigo switchbacks, crystalline salt seams and suspended gauge weights.|The cracked survey cairn holds the last rest stop. Optional instrument case.|
|8. The Drumhouse|Floodlit revolving brass ledger and four intake throats.|Defeat the Writ Engine while its operator tries to finish the transfer. The four sign an equal rotation, losing a working shift apiece. Dawn mail reaches the flooded street by boat. Credits and return to title.|

## Party and economy

|Signature / silhouette|Field and battle role|Exclusive training choice|
|---|---|---|
|Enna / vermilion cape, rectangular mailbag|Courier, quick single-target strike, post a mark|Express doubles marked burst bonus / Bonded grants guard after posting|
|Pell / broad sea-green diving hood, weighted boots|Salvager, high HP, pressure strike|Ballast improves brace / Grapnel adds force|
|Issa / ochre apron, high white knot|Kiln clerk, heat spell and burn|Banked sustains heat / Glaze reduces incoming damage|
|Orro / narrow violet coat, forked staff|Surveyor, strong spell and ward|Plumb increases spell output / Level heals caster|

Fight a visible enemy on contact or confirmation. Show its next blow before committing a round. Each living ally chooses strike, stamp (2 MP), brace or salve. A brace against a declared heavy blow creates a shared countersign. Next strike spends it for +5 damage. A marked, burning or braced participant shows a distinct indicator. Retry restores the pre-fight roster. Unique clears prevent farming.

|Opponent|HP target|Tell cycle|First-clear pay / experience|
|---|---:|---|---|
|Clamp Widow|18|pinch, heavy clamp|8 / 4|
|Resin Tick|22|prick, heavy drop|6 / 4|
|Harrow Kite|46|slice, rake, heavy dive|12 / 8|
|Writ Engine|82|stamp, heavy levy, heavy levy|20 / 12|

Level every 8 shared experience. Initial purse 5, two salves. Salves heal 12, cost 3. Reinforced tools cost 7, raise strike by 2. Choose training after first clear. Rest freely in towns. No repeat fights required. Target a 20–35 minute first circuit including optional conversations and caches. Verify actual duration during native play.

## Art, sound and interface

Compose at a low oblique angle with readable ground contact. Town focal points are rooflines, a terracotta flue and a plumb tower respectively. Recede from saturated foreground detail to cool cliffs. Build roofs, walkways, pilasters, basins and water channels in world space. Dapple dirt, moss, hammered brass and weathered plank surfaces. Author a four-person raster sheet with fixed soles and hand-cleaned silhouettes, idle and walk poses. Separate enemy silhouettes by shell, wing and drum. Animate water highlights, wind vanes and encounter impacts. Reserve cream type and dark ink for menus. Use short original pitched stamp motifs and surf or furnace beds.

Place one speech bubble at the projected speaker, clamped to safe edges above the action bar. Show only the active speaker, advance with confirm and switch anchor for replies. Put immediate destination in journal, item count and price before purchase, exact branch effect before committing. Title offers New/Continue and controls. Pause exposes roster, tools, skills, inventory and journal. Versioned single-slot save uses temporary write and rename. Keep attacks and story changes behind the same commands for human and deterministic validation.

## Engineering checkpoints

1. Commit this plan alone on local main 0365b9d.
2. Traversal: named connected zones, walkable collision, return points and doors. Render real Garnet scene geometry, projected sprite feet and material lighting. Check exterior and interior captures.
3. Combat: deterministic action/tell loop, counter, status and defeat/retry specs.
4. Party: test gear, skill branches, item deductions, levels and resource bounds.
5. Campaign: normal route spec across four joins, bosses, optional discovery, saving and ending. Ship menus and speaker anchoring.
6. Polish: native play/captures, release specs, host frame measurements, portable bundle resources, strict local arm64 signature and playable README. Record actual coverage and limits.

Use Garnet engine scene transforms, normalized inputs, renderer mesh/sprite calls and audio. Keep campaign and battle independent of frame state. Build only in this example or temporary output. Aspirational references guide scale, material contrast and staging only. All content and layouts are original.

## Second campaign and scenery pass

Foldport should read as a working tidal port from Enna's eye line. Frame the
near quay with mooring hardware, silhouette a cargo hoist across the working
street and carry the dock line into the harbor. In Sallow Weald, arch split
limbs above the ford and show resin collection at the path edge. At Drumhouse
let suspended percussion and its supports dominate the approach to the engine.
Keep every solid foot outside the walk corridor or give it a matching footprint.
Give the other districts their own working structures and horizon profiles.
Judge spacing, color, contact and occlusion in the game's normal walking camera.

At battle scale, plant the feet during windup, identify the acting silhouette,
and resolve the impact before returning to stance. Carry each class's existing
specialization into a second tier bought with earned training points. Offer
equipment with clear defensive and magical consequences, alongside the tool.
Use one-time finds and existing route progression to fund experimentation.
Preserve legacy character choices on load and retain an untrained route to victory.

Record native field, combat and menu frames after each integrated pass. Check
the signed bundle from title through the epilogue, both optional rooms, purchases,
training and reload. Measure native presentation separately from image readback.
