# Side-view cast and equipment

The built-in imagegen tool produced the eleven original transparent PNGs in [source](source/). The visual reference was the approved concept C, created for Make It Big from text. Each later sheet used that single reference. The concept also supplies four standing poses directly. Its speculative relics gave way to the eight actual items in `content/early_items.json`.

The retained PNGs are the inputs for a reproducible build. Repeating generation can change pixels. [SHA256SUMS](SHA256SUMS) identifies the original bytes. The runtime uses only the three new packed textures for these sprites. The previous actor and equipment packs remain available to their existing consumers.

## Rebuild from the project root

Run each command in order with the pinned Godot 4.7.2 toolchain. The packing step replaces the three output PNGs.

```sh
./scripts/with_env.sh bash -c 'cd docs/art-production/side-cast-v01/source && sha256sum -c ../SHA256SUMS'
./scripts/with_env.sh bash -c 'timeout --foreground --kill-after=5s 60s "$GODOT_BIN" --headless --path . --script res://tools/art_pipeline/side_cast_v01/pack.gd'
./scripts/with_env.sh bash -c 'timeout --foreground --kill-after=5s 110s "$GODOT_BIN" --headless --editor --path . --import'
./scripts/with_env.sh bash -c 'sha256sum art/production/p1/side_cast_v01/*.png'
./scripts/with_env.sh bash -c 'timeout --foreground --kill-after=5s 60s "$GODOT_BIN" --headless --path . --script res://tests/test_side_cast.gd'
```

Expected PNG hashes in `art/production/p1/side_cast_v01/`

```text
0aa292f65cc2c8ea4f0679f022a1d60aa83afb5e2430332a6b196e963f687e0a  cast.png
d625c1870e5a29a00055e3da1f8a280f72c0c53b0f013dcd2712d368fb2a1695  colossus.png
20d8076fef0dd9017b1862136989526f955aaa01157c114314f61fa0e2613fbe  gear.png
```

## Atlas layout

[The packer](../../../tools/art_pipeline/side_cast_v01/pack.gd) defines crop windows, pivots and pose heights in pixels. It trims to alpha above 0.5, repairs color edges, reduces each sprite with trilinear sampling and restores binary alpha at 0.43. The bottom center is the horizontal anchor. Feet sit eight pixels above the cell base, with four extra pixels of lift in alternate running poses. Gear fits a 60 pixel square inside the cell.

Indices run from zero across each row. The cast uses eight columns of 224 × 160, the Colossus uses four columns of 544 × 352 and gear uses four columns of 64 × 64.

| Sheet | Cells | Original | Poses or objects |
| --- | --- | --- | --- |
| Cast | 0–11 | ranger | Walk, run, town rest, close guard |
| Cast | 12–23 | archery | Draw, release, dodge, hurt and fall |
| Cast | 24–32 | pursuer | Melee Pursuer |
| Cast | 33–41 | raider | Charging Raider |
| Cast | 42–50 | caster | Fan Ranged |
| Cast | 51–62 | keepers | Mira, Leia, Oren |
| Cast | 63–68 | watch | Taren, Iven |
| Cast | 69–71 | concept | Ranger, Mira and Pursuer at rest |
| Colossus | 0–8 | boss | First phase |
| Colossus | 9–17 | awakened | Second phase and collapse |
| Colossus | 18 | concept | First phase at rest |
| Gear | 0–3 | gear | Ash Longbow, Swiftstring Recurve, Lineage Quiver, Farwatch Quiver |
| Gear | 4–7 | gear | Guiding Fletch Gloves, Piercestring Gloves, Hawkeye Ring, Vitality Ring |

[SideActors](../../../src/presentation/side_actors.gd) selects poses with signed times relative to strikes. [SideGear](../../../src/presentation/side_gear.gd) maps base item IDs to shared icon regions. The game uses those regions on the road, in the loadout and on the reward screen. The Ranger's outfit stays the same when the player changes equipment.

## Generation record

All calls used transparent backgrounds. The two parts below formed the original concept prompt. The following sections record the animation direction and individual sheet requests. Quoted prompts preserve their wording.

### Concept

```text
Original pixel art sprite sheet for a 2D horizontal dark fantasy video game called Make It Big. Wide landscape 3:2 canvas. Entirely TRANSPARENT background. A production-ready collection of exactly SEVEN distinct cut-out sprites in two rows like a game atlas, with ample CLEAR GAPS. Zero text or labels, zero lines between cells, zero shadows on the ground, no scenery, no platforms, no floating particles. Keep every part of every pose inside its own area. Side scroller lateral view, feet visible. All subjects have deliberate stepped square pixels and crisp opaque pixel clusters at native low resolution, restrained color ramps, cold indigo in shadows and warm top edge highlights. No smooth painted texture or soft gradients.

TOP HALF: three full-body standing game sprites, equal height with comfortable gaps, feet level.
Top LEFT the hero, a lean young adult Ranger, profile facing RIGHT in a taut bent-knee poised stance. Deep petrol teal hood and windswept split teal half-cape, one distinctive golden saffron scarf streaming to the left, brown leather outfit, high boots, quiver fletching at shoulder, holding a large curved golden wooden bow vertically in front on right, eyes visible under hood. Clear space between bow and body.
Top MIDDLE a town keeper called Mira facing LEFT, a mature woman with white hair pinned up in a bun, full length warm garnet wool dress and ivory sheepskin collar, apron and keys. She carries a glowing amber lantern in front. Warm, sturdy, memorable.
Top RIGHT a dangerous bestial melee pursuer monster facing LEFT, snarling red-eyed long wolf skull mask, iron ridge down its hunched back, bone claws in front of lean crouched body, ragged rust vermilion cloth and exposed charcoal fur. No props.

BOTTOM HALF: one boss on the LEFT and three separated individual loot objects on the RIGHT.
Bottom left half contains the whole Threshold Colossus boss sprite, facing slightly LEFT in 3/4 view. A huge squat ancient walking cathedral guardian, weighty broken blackened stone pauldrons, old gold inlaid masonry, tiny crowned visor, giant articulated gauntlet fists to either side, two grounded thick legs, strong negative space between limbs. A focal bright faceted violet glowing diamond embedded in a gold arch at center chest.
Bottom RIGHT half is a single horizontal row of THREE separate large distinct treasure icons side by side equally spaced with completely clear gaps. 1) a leaning oval antique brass medallion with turquoise cut gem, 2) an ivory scroll tied with crimson wax seal, 3) a violet geode relic set into a dark gold base. All icons solid 3D pixel art objects resting on an invisible surface, no background tiles, frames or aura.

Art direction C: premium sumptuous hand-crafted high-detail pixel art, cinematic dark fantasy, six-head-tall hero. Combine immediately readable striking silhouettes and strong color blocking with opulent carefully placed jewel-like detail in focal areas only. Rich peacock teal cloak and vivid amber scarf clearly separated, warm lit faces, ink-dark outlines relieved with sharp icy rim pixels, elegant crescent and pointed arch motifs, gilded embroidery, dramatic cloth in motion. Boss like an ornate ruined gothic cathedral brought to life. Beautiful polished bespoke sprites with luminous contrasting accents, clear at thumbnail size. Large intentional clusters of clean hard-edged square pixels.
```

### Shared direction

```text
Use the attached original game cast as the visual and character reference only. Draw a fresh professional pixel art ANIMATION SPRITE SHEET for this side-view dark-fantasy RPG. Transparent PNG, no scenery or floor, no cast shadows, no text, no dividers or guides or borders. No unrelated objects, no icons, no ghost images, no action streaks or trails. Precise regular grid, consistent side-scrolling camera and pixel scale. All sprites are full body, every limb and piece of clothing fits within its own cell. Wide transparent gutters between rows and columns are essential. Never touch or overlap. Preserve recognizable pixel clusters, broken dark outlines and bold color blocking, fine highlights and rich dark forms. Match the reference's proportions, design and exact colors across frames. Draw each pose independently, with clear anatomical changes in stance and gesture.
```

### ranger.png

```text
Landscape canvas 4:3 aspect. Exactly 12 sprites, four columns and three rows of equal square cells. Only the adult Ranger from the upper left, green-teal hood and gold crescent embroidered cloak, long saffron scarf, quiver, leather boots, slender gold bow. Always profile facing RIGHT. One figure centered in each cell with feet level.
Row 1: walking right, 4 key poses: left leg forward, legs passing right knee raised, right leg forward, legs passing left knee raised. Arm holds bow low in front in all 4 poses, long scarf trails behind and waves.
Row 2: running RIGHT, 4 distinct exaggerated sprint poses. Long flying split stride with right leg far ahead, compression with both legs beneath, split stride with opposite leg ahead, pushing off on toe. Lean forward, fluttering cloak.
Row 3: relaxed peaceful standing in town with bow slung over back, hands at belt, scarf drapes down. Same relaxed town pose looking up a little, hand touching hood. Then TWO distinct defensive combat guard poses, bow held compactly across torso, elbows bent tucked in, first standing then crouched on bent knees. Do not raise bow forward for the last two. Keep every sprite separate.
```

### archery.png

```text
Landscape canvas, 4 columns by 3 rows, exactly 12 poses of ONLY the upper left adult Ranger. Profile facing RIGHT throughout. Teal hood, embroidered gold crescent on teal cape, flying yellow scarf, gold bow.
Row 1: Four successive distinct poses in one archery shot. From ready to lifting bow to pulling string halfway to arrow fully drawn, horizontal shaft pointing RIGHT at shoulder height, archer hand touching cheek.
Row 2: Four distinct poses, first release facing right bow arm extended and empty bowstring, then follow through lowered bow, then two fast evasive moves with knees bent very low, back nearly parallel to ground, scarf streaming behind in a low dash.
Row 3: recoil backward from a hit, crumpling onto one knee, then fallen exhausted crouched low, then defeated lying horizontally on ground. Keep each wholly in its own space. No blood.
```

### pursuer.png

```text
Square atlas of exactly 9 sprites, 3 columns and 3 rows, one figure per square cell. ONLY the skeletal wolf-skull masked MELEE PURSUER monster from upper right. Always facing LEFT, tall gaunt hunched biped with ivory skull, iron spines, blood-red cloth and long claws.
Row one THREE distinct running poses, sprint with left leg ahead, contracted passing pose, long right leg ahead.
Row two: 1) hunch low gathering strength 2) stand tall winding back both claws then 3) spring low to the LEFT slashing with outstretched claws, torso tilted to horizontal.
Row three: crouched resting growl, recoil staggering backward from a hit, collapsed inert on ground. No blood.
```

### raider.png

```text
Square atlas of exactly 9 sprites, 3 columns and 3 rows. ONE new monster type, the same beast in all nine cells. The CHARGING RAIDER, a hulking dark-furred quadrupedal stone-armored charging boar with huge pointed ivory tusks, orange eyes and ochre yellow tattered pennant on its back. Ancient gold and iron plate motifs echo the colossus. Heavy, low, readable silhouette, red ember cracks. Always side profile facing LEFT.
Row one: THREE distinct sprint poses, long outstretched forelegs, tucked short stride and then leaping forward legs stretched, full quadruped gallop.
Row two: 1) digs heels in to gather strength 2) rears up on hind legs 3) rams forward low toward the LEFT with head lowered and tusks thrust forward.
Row three: standing idle bristling, recoil from hit, crumpled dead on its side. No blood.
```

### caster.png

```text
Square atlas of exactly 9 sprites in a 3-column and 3-row regular grid. One new enemy, the same curse-casting fan mage in every cell. Tall gaunt upright wraith wearing a billowing midnight indigo split robe with gold embroidery, birdlike bone plague mask with two swept horns, turquoise glowing eyes, one hand holds tall crescent staff with a turquoise crystal at the top. Other hand expressive. Always side profile facing LEFT.
Row one: THREE distinct stalking walk poses, long left stride, raised right knee passing step, long right stride.
Row two: 1) leaning back drawing power to chest 2) arms and staff raised above head 3) lunging forward pointing staff horizontally towards LEFT, casting magic. No projectiles.
Row three: standing idle, recoil from hit, then collapsed in heap. No blood.
```

### boss.png

```text
Square 3 x 3 grid, EXACTLY 9 sprites. ONLY the lower left stone and gold walking cathedral boss Threshold Colossus with spires on shoulders, gold trim, two pillars for legs, two hanging fists, one violet diamond on chest and frayed deep red cloth. Always facing slightly to the viewer's LEFT in three quarters view, massive armor. Cool pale steel rim on spires. No particles.
Row 1: three DIFFERENT stages of walking left (left foot raised high forward, plodding feet side by side, right foot raised forward).
Row 2: overhead slam attack, consecutive windup (two fists high over head), IMPACT POSE (kneeling low, BOTH fists down touching ground), aftermath (hunched with fists on knees).
Row 3: horizontal sweep attack. First one arm drawn BACK shoulder twisting, then thrust an enormous closed fist straight out to the LEFT at chest height, then a rounded recovering stance. Preserve full body in each cell, no cropped parts.
```

### awakened.png

```text
Square 3 x 3 grid, EXACTLY 9 sprites. ONLY the lower left colossal stone and gold walking cathedral boss from reference. Always facing slightly towards viewer's LEFT in three quarters view, vast heavy gauntlets, twin narrow towers each shoulder, ochre-gold plate. This is its awakened form. Show bright violet fissures in black stone, glowing amethyst vents at its fists and glowing violet eye slit, brilliant white-lavender diamond at center chest surrounded by gold pointed arch. Ivory cool highlights on spires. No particles or scenery.
Row 1: 1) standing idle fists lowered 2) wide stance throws arms to sides charging magic 3) arms reach forwards to cast spell.
Row 2: 1) fists high overhead in windup 2) one fist thrown to the LEFT in a long sweeping punch 3) both closed fists slammed down to ground, crouched low.
Row 3: going inert, loses power: 1) staggers, 2) sinks onto knees, 3) collapsed on ground as a pile of rubble, no light in core. Keep each in its own space, all parts visible.
```

### keepers.png

```text
Landscape 4 columns x 3 rows grid. EXACTLY TWELVE distinct poses, four per row. Only the people described, no boss or other figures. All townsfolk stand with feet level facing LEFT in profile or slight 3/4. Same perspective and scale, slim adult proportions. No ground, no props outside hands. Each row a different NPC.
Row 1: MIRA from top center of reference with silver bun, ivory fur collar, burgundy dress, apron, keys and gold lantern. Four successive poses: holding lantern low, raising it to chest, peering into it, turning head up holding lantern slightly outward.
Row 2: LEIA, a young adult woman apprentice with a long chestnut braid, pale sky blue wool hood pushed back, navy tunic, brown tall boots, holding a glowing small brass dial in her hands. Four poses: looking ahead, glancing down, checking dial close to face, adjusting it.
Row 3: OREN the burly middle-aged smith with short ginger beard, brown leather apron, rolled cream sleeves, brass rectangular belt buckle, big boots holding a smithing hammer. Four poses: hammer at side, lifting it, inspecting its head, hammer resting on shoulder.
```

### watch.png

```text
Landscape 3 columns by 2 rows with exactly SIX sprites. One man per row, three consecutive poses each, feet level facing LEFT. No other characters or monsters. Keep them visually distinct.
Top row: TAREN, wiry middle aged athletic archery instructor, brown skin, short dark beard, short cropped salt and pepper hair, forest-green and ochre quilted shoulder mantle, rust trousers, tall leather boots. Holds a long slender yew bow. Three poses: relaxed standing, looks down turning bow slightly across body to inspect it, then looking up resting hand on hip.
Bottom row: IVEN the traveler and record keeper, older lean man with trimmed white moustache, midnight blue hooded wool cloak, red tartan scarf, large leather satchel, brass compass and an open cream-page chronicle. Three poses: looking at road holding book, looking down reading, turning page. Feet level. Same detailed but readable pixel style as reference Mira. No furniture.
```

### gear.png

```text
This sheet is ONLY equipment icons, no character sprites. Landscape 4 columns by 2 rows. EXACTLY EIGHT big inventory icons, one item per evenly spaced square cell. Match the style and scale of the bottom right relics in reference image. Crisp substantial silhouettes with bright edge highlights, dark outline. Diagonally angled items, large enough to read at 36 pixels. No panels, no decorations outside objects. Fully transparent. No magic smoke. Keep large gaps.
Row 1 left to right: (1) graceful warm amber ashwood longbow with gold center grip, thick gold tips and visible taut string. (2) dark teal-blue recurved bow with ivory hooked tips and visible taut string. (3) burgundy leather cylindrical quiver with gold trim and red fletched arrows poking out. (4) black midnight blue quiver with silver rim and tall ivory fletched arrows poking out.
Row 2 left to right: (1) single brown leather glove with teal feather on cuff (2) single dark steel gauntlet with golden studs and red cuff (3) an antique gold ring with large brilliant emerald-green inset gem (4) a heavy silver ring with a large red ruby inset gem. Exactly these eight only.
```
