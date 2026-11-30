# Art and sound provenance

All character, enemy, effect, cartographic and surface illustrations were generated specifically for The Salt Ledger using built-in ImageGen. The following are the production prompt subjects and cleanup operations. No reference-game imagery, models, audio or maps are included.

|Runtime assets|Prompt subject and preparation|
|---|---|
|crew.png, portraits.png|Four isolated three-quarter figures, a vermilion courier with mailbag, broad sea-green diving hood, high-knotted kiln clerk in ochre and slim violet surveyor with fork staff. An additional four-column pose sheet specifies forward stride, passing stride and rear pose for the same costume silhouettes. Trimmed each source individually, normalized class-specific heights, quantized each crew pose to 224 colors, cleaned alpha, aligned to row 191, mirrored for opposing headings and extracted portrait busts from the larger originals.|
|residents.png|Eight island workers on transparent cells, including mail sorter, divers, woodland workers, potter, linen worker and survey staff. Each is individually trimmed and aligned on a 160-pixel cell.|
|enemies.png|Asymmetrical barnacle crustacean, amber parasite, linen-winged harrow kite and piston-armed brass ledger automaton. The separate Underweir prompt described a pearl-shelled nautilus wrapped around a salvage bell. Extracted connected silhouettes and normalized them to 320-pixel cells.|
|stamps.png|Four transparent impact illustrations, a shattered red wax seal, turquoise pressure spiral, kiln ember plume and violet brass compass star. Cropped and registered in four 256-pixel cells; opacity and expansion follow the cast in the world.|
|chart.jpg|Original engraved and hand-tinted chart of a temperate coastal island with a harbor, clay district, wet forest, wind terraces and winding mountain sluices. Reduced to a portable menu texture.|
|wall-*.jpg|Orthographic elevations for the mail, timber, ceramic and survey districts, followed by nine variations of maritime workshops, warehouses and guild premises. Cropped per building; gables, eaves, shutters, chimneys, galleries, awnings and foundations are separate 3D pieces. The drumhouse uses the industrial surface from the second set.|
|stock-*.jpg, tile-*.jpg|Atlases of worn timber, ceramics, slate, copper, iron, linen and cordage, plus pavers, moss, sand, clay, straw and mountain stone. Cropped into individual reusable albedos.|
|ground-*.jpg|Original overhead transition swatches of salt cobbles in grass and gravel, forest litter and moss, broken pottery in clay, and slate in alpine scree. Weathering masks combine these with the base tiles at several orientations and scales. Each of eight exteriors has an authored path, verge and water or soil treatment, including broad material overlap around building entrances and ground darkening under placed props. Four additional surfaces cover the civic interiors and Underweir.|
|ridge-*.jpg|Eight slope textures baked from the original turf, crop, clay and rock swatches. Curved field strips, kiln clay, drainage seams and scree vary with the watershed. Wind-shaped ash crowns grow in small nested stands attached to selected saddles of the real 3D ridge.|
|leaf-*.png, shade.png|Two beech sprays, wheat and asters for the canopy and ground; a second generated four-cell sheet supplies asymmetric fern, sea lavender, oats and juniper. Cropped with alpha and grounded at the soles of their stems. Scene assemblies combine multiple sprays with solid rocks, stems and roots. A soft procedural contact mask anchors feet to the terrain.|

The game constructs original meshes with Garnet's box, loft, tube and revolve APIs. Scene documents assemble individual fittings, shutters, ironwork, pipes, wheel teeth and rotors into larger mechanisms. The coastal arch follows a continuous eroded cross section. The sky and water fragment shaders follow the district lighting and tidal shelf. The bell score, surf, kiln breath and footfall waveforms are synthesized by the game and mixed with Garnet Audio.

The second crew sheets are original ImageGen variations of the four existing
party designs. The gait atlas has right and mirrored left contact/passing
frames, plus alternating rear and approaching steps. The action atlas contains
attack, cast, brace and recoil poses. Every trimmed figure sits on the same
192-pixel-cell baseline. The four rite familiars are an original wax swift,
salvage turtle, kiln fox and compass moth, cropped into 256-pixel cells.
Walking phase comes from distance traveled along the party's actual foot trail.

The second surface pass reduces fine contrast and saturation on the facade
and stock images, and mixes cool regional shadows with warm highlights in
the ground bake. The static solid meshes, cloth and leaves still receive the
district lighting. The Night Dial is modeled geometry with a rotating hand.
