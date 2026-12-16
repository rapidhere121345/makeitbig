# Ranger combat HUD

The portrait and skill sheet were generated from text with OpenAI's built-in image_gen on 2026-12-15. The two 1254 × 1254 RGB PNGs in `art/production/p1/ui_hud_v01/` are the original generator output. The portable Godot import uses the accompanying lossless texture settings. There is no external packing step.

## Reproduce and verify

Keep the original PNGs with their import records. Text generation is nondeterministic. From the project root run the commands below to verify the exact retained bytes and exercise the runtime regions.

```bash
./scripts/with_env.sh sha256sum -c - <<'HASHES'
be3c4396031dbca191b23c3fb1f53ae97c7e616043f9fb91c9fd22e1bb447d30  art/production/p1/ui_hud_v01/ranger_hood.png
27cd0b6e65de1a4c693db54c292ca42dd180d64f13a69c646b41efda397ded40  art/production/p1/ui_hud_v01/skill_quartet.png
HASHES
./scripts/with_env.sh godot --headless --path . --import
./scripts/with_env.sh godot --headless --path . --script res://tests/test_arena_hud.gd
```

The health display maps the full portrait to a circle of radius 32 logical pixels in `src/presentation/arena_hud/hud_style.gd`. In `hud_skill_cells.gd` each source quadrant is inset by four pixels on every edge. These 619 × 619 regions render at 58 × 58 with linear filtering. Key bindings, names, cooldown masks and activity labels are drawn at runtime.

| Source origin | Action |
| --- | --- |
| 4, 4 | Piercing Arrow |
| 631, 4 | Hunter's Mark |
| 4, 631 | Dash |
| 631, 631 | Dodge |

The older small silhouettes remain in use on facility and contract screens.

## Ranger portrait prompt

> Generate an ORIGINAL 1:1 square game avatar icon. Extremely tight head and shoulders portrait of an adult fantasy Ranger, fair warm light skin, striking serious eyes with amber highlights and angular strong cheekbones in the visible face, in a deep petrol teal-blue hood edged with narrow fine golden trim, high collar of worn chestnut leather, gold brooch and ochre scarf. Their nose points slightly to the right in 3/4 view. Dark auburn tousled hair peeking from beneath the hood, strong orange rim from left. Aged deep blue gray graphic background. Luxurious meticulously hand-crafted dark fantasy pixel art with deliberate large clusters of pixels, like a 72 x 72 RPG portrait. Dynamic shadow, tactile warm and cool highlights, painterly pixel style, clear silhouette, strong contrast. Both eyes open and visible. Face fills frame, hood slightly cropped by edges, center face, composition suitable for a circular crop by our game engine, leave the image square full bleed. No text, no frame, no UI marks, no logo, no border, no typography, no watermark.

## Skill sheet prompt

> Square full bleed game asset sheet of exactly FOUR full bleed square skill icons arranged precisely on an even 2x2 grid of equal square quadrants. No frames, zero gutters, no outlines between cells. Each image fills its quadrant to the edges, no white. A premium dark fantasy pixel-art RPG. Each cell is a bold singular iconic symbol of magical energy centered on a rich dark midnight backdrop with just a few powerful bright sparks or motion streaks. A handful of chunky shapes clearly readable when shrunk to 50 pixels. Strong hand-pixelled highlights, bright edge light, jewel colors, darkest shadow corners. TOP LEFT quadrant depicts a single magical blazing GOLDEN YELLOW comet arrow with sharp radiant triangular arrowhead flying diagonally up-right leaving trailing gold speed streaks. TOP RIGHT depicts a frontal centered vivid RUBY RED supernatural glowing eye with a dark vertical cat pupil inside an ominous red circular reticle. BOTTOM LEFT depicts a surging bright CYAN magical feathered wing sweeping towards the right with windswept blue trails. BOTTOM RIGHT depicts an agile hooded humanoid silhouette in side profile in mid dash to the right shedding ghostly VIOLET purple afterimages and speedlines. All four emblems have distinct silhouette and color and each has the main subject centered precisely in its own cell. No typography, letters, runes, numbers, HUD, watermark, panels, no margins. The dividing point is the precise center of the whole square.
