# Ranger workshop and expedition rewards

Generated on 2026-12-15 with OpenAI's built-in image_gen. Each scene was generated separately from text. The RGB originals are the exact runtime PNGs in `art/production/p1/ui_loot_v01/`. Both are 1672 × 941. No additional packing, cropping, recoloring or resizing is needed on disk. Godot imports them with lossless compression and no mipmaps using the adjacent `.png.import` files.

The Loadout preview layers the existing Ranger on the empty workshop floor. The Battle Report crops its illustration to the available space. The chest and map sit near the center to keep them visible on short screens.

## Reproduction

Keep these originals and import settings together. Regenerating from the prompts can yield different pixels. From the project root, verify the retained inputs and rebuild the imported textures with the pinned engine.

```bash
./scripts/with_env.sh sha256sum -c - <<'HASHES'
d5e0d706835c17eef30ef0c03e77513111d20de2a12017c7dd88c6e1292481b7  art/production/p1/ui_loot_v01/ranger.png
df7192166b6a6b98ddfff0cf48fa282a969d8754dc5bc8bed70f93d548b4eebe  art/production/p1/ui_loot_v01/rewards.png
HASHES
./scripts/with_env.sh godot --headless --path . --import
```

## Workshop prompt for ranger.png

> Generate a 16:9 LANDSCAPE full-bleed illustrated game asset, authentic detailed hand-placed pixel art for a dark fantasy RPG. A snowbound ranger's rustic timber workshop at twilight. A luminous pale blue arch window looking out at snow-tipped firs and mountains in the MIDDLE framed by an impressive wooden beam, warm storm lantern hanging on LEFT, beautiful curved yew longbow and quiver of arrows with white fletching leaning against timber post on RIGHT, cloth and journal on table. Empty center stage with clear wood floor reserved for an animated character added later. Shadowed corners. Crisp chunky pixel clusters at about 360x200 logical pixels, limited palette, deep blue-black shadow, atmospheric icy teal moonlight contrasted with warm orange pools of light, beautiful deliberate lighting and expert pixel shading. Strong precise pixel edges. No characters, text, letters, logos, panels, border, UI or watermark. No photographic detail, no gradients, no blur.

## Chest prompt for rewards.png

> Generate a 16:9 LANDSCAPE full-bleed illustrated game asset, authentic detailed hand-placed pixel art for a dark fantasy RPG. A beautiful small open ironbound wooden treasure chest on the center of a dark wooden table with glinting amber gold coins and a rolled parchment map, warm lantern on left, a few flecks of gold dust, snow and fir trees seen through a dark blue cabin window behind. Strong silhouette. Celebrate returning from an expedition. Crisp chunky pixel clusters at about 360x200 logical pixels, limited palette, deep blue-black shadow, atmospheric icy teal moonlight contrasted with warm orange pools of light, beautiful deliberate lighting and expert pixel shading. Strong precise pixel edges. No characters, text, letters, logos, panels, border, UI or watermark. No photographic detail, no gradients, no blur.
