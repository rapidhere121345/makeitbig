# Side-view environments

Generated with OpenAI image_gen on 2026-12-15 for Make It Big. The original PNGs are used directly from `art/production/p1/side_world_v01/`. No additional packing step is required. Keep the originals for byte-identical builds. Repeating a prompt can produce a different composition.

Godot imports these textures using the adjacent import files. The PLATES table in `src/presentation/side_art.gd` specifies each scenery cut and destination horizon. The upper region scrolls at 19% of camera speed in combat and 36% on the town street. The paving moves at full speed and mirrors at each join. The transparent stalls image contains six 512 px square cells in row order for contracts, equipment, forge, training, Auto and a lamp. Contact shadows, light and weather are drawn in the game.

| File | Pixels | SHA-256 |
| --- | --- | --- |
| hearth.png | 1672 x 941 | `eaeb6dab69db504707f1a96228385be1d33a5be942ddd3437c55841d01b853af` |
| road.png | 1672 x 941 | `ae71f0d8ca379d7eeabf6bfa016f685ce701f4e98a16890a1a9d3df12a305dff` |
| gate.png | 1672 x 941 | `12910a2c5f6b73cd44b0c109ec76a8a865a33b203a434332d0005d36e0684c2c` |
| village.png | 1672 x 941 | `dceb68e5a144119d98b6b4ca7df59862e5e3bc304179ca62b07a8d5b2cda237a` |
| river.png | 1672 x 941 | `7b04b6538ad953d0cf69400fda47935bed7475289b08d59b20bcf1af055c636e` |
| quarry.png | 1672 x 941 | `c6c708b70f8597fb70fdd6487422ec12d0a52f310a0d26a15fb01bb983f015cb` |
| stalls.png | 1536 x 1024 | `82aed536297bd950f7be90c50f0001df42a40f3374cbbece7055b8fb345e418e` |

## Lighting and scale

The canvas shader in `src/presentation/side_light.gdshader` identifies world textures by production sheet dimensions. Update those checks together with any replacement atlas. Scenery and stall texture samples are grouped in two-pixel cells, with the actor sheets retaining their original pixel grid. Each area uses a sky and key color. Lamp, forge and crystal pools move with the street. The shader leaves control nodes and glyphs outside those sheets alone.

## hearth.png

Wide 16:9 full bleed production background plate for a beautiful original dark fantasy 2D SIDE SCROLLING pixel art RPG. Strictly orthographic SIDE elevation, fixed horizontal camera like a stage, no isometric, no vanishing point road, no UI, no text, no people, no creatures. Deliberate clustered pixel art, authentic crisp clean square hand-pixelled edges and dithered limited palette as if painted at 640x360, luminous painterly atmosphere. A clear straight flat HORIZONTAL traversable path at exactly 74% height from top, runs edge to edge in front of everything. No clutter in this lane. Bottom quarter is dark side cutaway of layered stones and near-black foreground vegetation framing bottom corners, quiet dark area for later UI. Strong separation of distant silhouettes in mist and foreground detail. Hearthside, a cozy snowy medieval mountain hamlet at blue twilight. Warm glowing amber windows in snug half timber houses with steep snow laden roofs on either side of a small open village square. Distant clustered roofs and spires, a breathtaking luminous pale turquoise moonlit valley and snow peaked alps beyond. Garlands of small warm glowing lanterns overhead along the eaves. Deep indigo pine silhouettes, firelit snow, little chimney smoke. Elegant snow-flecked stone cobbles horizontally across the scene. No signs, no stalls.

## road.png

Wide 16:9 full bleed production background plate for a beautiful original dark fantasy 2D SIDE SCROLLING pixel art RPG. Strictly orthographic SIDE elevation, fixed horizontal camera like a stage, no isometric, no vanishing point road, no UI, no text, no people, no creatures. Deliberate clustered pixel art, authentic crisp clean square hand-pixelled edges and dithered limited palette as if painted at 640x360, luminous painterly atmosphere. A clear straight flat HORIZONTAL traversable path at exactly 74% height from top, runs edge to edge in front of everything. No clutter in this lane. Bottom quarter is dark side cutaway of layered stones and near-black foreground vegetation framing bottom corners, quiet dark area for later UI. Strong separation of distant silhouettes in mist and foreground detail. The Snowbound Road. A moody wilderness of enormous dark firs, snowdrifts and jagged ruins of ancient gothic arches at the outer edges. Behind them a luminous mountain lake, misty blue-white mountain spires, distant crumbling gothic fortress on a promontory catching warm orange light from a low apricot sun near right-hand third. Pale sky, long muted slate and petrol blue shadows and soft icy haze. Central area clear, light enough to silhouette dark characters. Thin band of snowy white on top edge of the straight flat layered rocky platform.

## gate.png

Wide 16:9 full bleed production background plate for a beautiful original dark fantasy 2D SIDE SCROLLING pixel art RPG. Strictly orthographic SIDE elevation, fixed horizontal camera like a stage, no isometric, no vanishing point road, no UI, no text, no people, no creatures. Deliberate clustered pixel art, authentic crisp clean square hand-pixelled edges and dithered limited palette as if painted at 640x360, luminous painterly atmosphere. A clear straight flat HORIZONTAL traversable path at exactly 74% height from top, runs edge to edge in front of everything. No clutter in this lane. Bottom quarter is dark side cutaway of layered stones and near-black foreground vegetation framing bottom corners, quiet dark area for later UI. Strong separation of distant silhouettes in mist and foreground detail. Threshold citadel. Colossal ruined gothic cathedral archways soaring up behind an ancient perfectly level stone bridge platform. A giant ominous orange eclipsed sun ring in the center of the sky framed by two immense distant dark stone sentinel statues in deep layered burnt umber mists. Ember-lit ruined citadel with long torn red banners high at the sides and glowing golden cracks in the deepest chasm, muted wine and deep midnight blue slate in shadows, dramatic, solemn, luminous dust. Broad platform has perfectly flat stone edge, quiet middle with lots of breathing space.

## village.png

Wide 16:9 full bleed production background plate for a beautiful original dark fantasy 2D SIDE SCROLLING pixel art RPG. Strictly orthographic SIDE elevation, fixed horizontal camera like a stage, no isometric, no vanishing point road, no UI, no text, no people, no creatures. Deliberate clustered pixel art, authentic crisp clean square hand-pixelled edges and dithered limited palette as if painted at 640x360, luminous painterly atmosphere. A clear straight flat HORIZONTAL traversable path at exactly 74% height from top, runs edge to edge in front of everything. No clutter in this lane. Bottom quarter is dark side cutaway of layered stones and near-black foreground vegetation framing bottom corners, quiet dark area for later UI. Strong separation of distant silhouettes in mist and foreground detail. A deserted medieval winter village at dusk after a fire. Jagged remains of half-timbered cottages with snow-covered roofs, old stone walls, distant clock tower silhouetted against hazy apricot light and billowing pink smoke, a few subtle orange embers in the air. A flat snowy cobbled platform lit by the last sun. Muted charcoal blues and dusty rose. Wide open space in middle with an atmospheric view across the pale foggy valley.

## river.png

Wide 16:9 full bleed production background plate for a beautiful original dark fantasy 2D SIDE SCROLLING pixel art RPG. Strictly orthographic SIDE elevation, fixed horizontal camera like a stage, no isometric, no vanishing point road, no UI, no text, no people, no creatures. Deliberate clustered pixel art, authentic crisp clean square hand-pixelled edges and dithered limited palette as if painted at 640x360, luminous painterly atmosphere. A clear straight flat HORIZONTAL traversable path at exactly 74% height from top, runs edge to edge in front of everything. No clutter in this lane. Bottom quarter is dark side cutaway of layered stones and near-black foreground vegetation framing bottom corners, quiet dark area for later UI. Strong separation of distant silhouettes in mist and foreground detail. The River Crossing, a long straight horizontal stone viaduct over an icy frozen river. Mossy stone arches descending into midnight blue water below the level walking surface. Backdrop shows an expansive turquoise glacier, immense tumbling waterfalls pouring into a misty gorge on both sides, distant castle, fir trees, drifting pale spray, serene shafts of sunlight. Ice blue, deep teal green, luminous white mist, no orange.

## quarry.png

Wide 16:9 full bleed production background plate for a beautiful original dark fantasy 2D SIDE SCROLLING pixel art RPG. Strictly orthographic SIDE elevation, fixed horizontal camera like a stage, no isometric, no vanishing point road, no UI, no text, no people, no creatures. Deliberate clustered pixel art, authentic crisp clean square hand-pixelled edges and dithered limited palette as if painted at 640x360, luminous painterly atmosphere. A clear straight flat HORIZONTAL traversable path at exactly 74% height from top, runs edge to edge in front of everything. No clutter in this lane. Bottom quarter is dark side cutaway of layered stones and near-black foreground vegetation framing bottom corners, quiet dark area for later UI. Strong separation of distant silhouettes in mist and foreground detail. An abandoned cavernous dwarven quarry at twilight. Background of soaring craggy rock masses in warm purple fog, distant hanging chains, broken scaffolding, steam, elegant large luminous amethyst crystals in the walls to the sides. A pale shaft of lavender light streaming down through an opening above. Small amber mine lanterns. Flat edge on rock platform, dark purple shadow below.

## stalls.png

A production sprite sheet, wide landscape aspect ratio 3:2, TRANSPARENT BACKGROUND. EXACTLY SIX ISOLATED objects on a strict even grid of 3 columns by 2 rows, each cell square. Each object centered in its own square, with wide transparent margins on every side. All items are front-facing STRAIGHT ON, seen from eye level in a side-scrolling 2D dark fantasy pixel art RPG town in winter, no isometric. Hand-crafted sharp chunky detailed 16-bit pixel art, crisp pixel clusters, rich dark outline, snow on the tops, cool blue moonlight and lantern light, warm honey glow. Top row from left to right: 1) freestanding timber bounty board with hanging lantern, pinned parchment wanted notices and snow-covered pitched mini roof; 2) a freestanding leather armorer display stall with teal fabric canopy, dark leather breastplate and quiver on a stand, satchels; 3) a chunky squat glowing orange stone blacksmith kiln with a chimney, iron anvil and coal. Bottom row left to right: 4) a large circular red and cream straw archery training target on wooden stand; 5) a mystic tall cyan crystal in a carved ancient stone plinth with gold-bronze gearwork; 6) a narrow wrought iron streetlamp with lit amber lantern and snow. No background, no people, no cast shadows, no flooring, no text or letters, no slot frames, no grid lines. Ensure consistent sizes and completely separate each object into the 3 by 2 grid.

## East Gate

Generated on 2026-12-16 using OpenAI image_gen with a transparent background. The original 1254 × 1254 RGBA PNG lives in `art/production/p1/side_world_v01/east_gate.png` and has SHA-256 `d6eab828952c1406873f3c10d09b44374fa47eb7368919c4327185c12a631fc8`. Import it with the adjacent Godot settings. The runtime draws the full image at 384 × 384 over the existing road texture, with separate contact shadow and lantern light. No offline processing is required.

### Generation prompt

Original transparent sprite for Make It Big, a premium dark-fantasy 2D pixel art side-scrolling loot RPG. Single asset isolated on fully transparent background, near-square canvas. A snowy medieval mountain village's modest OPEN town gate, front-facing 2D orthographic elevation, perfectly symmetrical horizontal floor, freestanding entrance with a snow-covered steep triangular gable, thick dark carved oak beams, medieval iron studs, blue-grey stone masonry piers, twin ornate lanterns hanging on the posts that glow warm golden amber and light up the timber. Two small muted-red hanging pennants, antler crest in gable. Full silhouette including peak and both stone footings with small snow caps, generous open archway between them for the player to walk through. Clear see-through alpha inside the arch and all around the gate. Large central arch at least half the gate width. No door blocking the way. No scenery, no road, no other houses, no text, no people, no border, no ground plane. Crisp and atmospheric handcrafted 16-bit pixel clusters, dark indigo outlines, cold blue moonlight with warm golden accents, snow lit by moon, rich contrast with dark recesses, an inviting lantern-lit passage. Large, centered and uncropped.

## Hearth Hall

The two closing Hearth Hall scenes in `src/presentation/spire_screen.gd` use
`art/production/p1/side_world_v01/hearth_hall.png` directly. The original
1983 × 793 RGB PNG is retained with its Godot lossless import settings.
Generated with OpenAI image_gen using the v1.0.0 side-view Hearthside street
at the starting position as the Ranger and Mira costume reference.

SHA-256 `af5ee9f52011768229b3db4c55b0009b087512586ac4ba14e565f75fbe131e48`

### Generation prompt

Create ONE original finished, dramatic, wide 2.5:1 horizontal 2D RPG pixel art ending illustration in the spirit of the attached gameplay shot, inside the timber house on the left of that street. Use attached screenshot only as palette and character reference. No interface, no words, no frames, no logos. Render as beautiful meticulous hand-placed 16-bit clusters, chunky pixels like 480x192, crisp jagged stair-steps, no blurry strokes. Intimate winter scene in Hearth Hall. This is the final scene after a long quest to bring back heat, unassuming and humane. IMPORTANT all key content in the middle horizontal strip of the image, top and bottom 20 percent will be cropped by the game. On the left, seated in profile facing right, a gracious elderly woman Mira silver hair in a bun wearing a burgundy dress, white fur collar and ivory apron matching the old woman in reference at x230. She sits warmed by a softly glowing iron heater. Center foreground low rustic wood table with two bowls of golden vegetable soup and clearly visible curling white pixel wisps of steam, a heel of bread, a stubby candle. On right seated in rear three-quarter view facing left towards Mira, the adult slim Ranger in their distinctive hooded dark teal cloak with elaborate gold edging and mustard gold scarf, matching archer at x375 in reference. Longbow and quiver propped aside. A small empty handmade wooden stool by the door, sliver of snow beneath. Behind the table leaded window, blue moonlit snowy village outside with golden lit windows under the mountains. Deep navy shadowed beams and rafters. Strong warm pools of copper, honey orange and gold local firelight against cold sapphire and moonlit cyan snow. Beautiful warm rim lighting on the two silhouettes. Focus on the moment of quiet relief. All horizontal composition, from a low, nearly side-on viewpoint.

### Road and town details

The deterministic brushes in `src/presentation/road_surface.gd` generate the
two-pixel paving, banks and debris once per route. The palettes, fixed seed
and wrap width live in that script. The lamp bases, silver fir standards,
pennants, workshop props and reflections are drawn by
`src/presentation/side_town/street_lights.gd`. Cloth, smoke and lamp movement
use the town clock. The impact brush in `src/presentation/side_combat_fx.gd`
uses the contact tick, target ID, direction and group size. The pickup arc
in `src/presentation/side_gear.gd` uses the original gear sheet. These effects
consume no combat randomness.
