# Prompt Google AI Studio — đợt 3: vật thể thế giới + chu kỳ chạy (paste thẳng)

Mỗi khối code bên dưới là **một prompt hoàn chỉnh**, không còn chỗ trống phải điền — copy cả khối, dán vào AI Studio.
Đợt 1 (quái, boss, UI, nền) và đợt 2 (Snuffer parry, Taper sheet 2, tileset HD) đã giao + import xong → xem `AI_STUDIO_PROMPTS_ARCHIVE.md`.

## Vì sao đợt này
Trong game hiện tại các vật thể này vẫn là **hình đa giác code vẽ tạm** (Polygon2D) trong khi nhân vật/quái/nền/tile đã là art HD: bàn thờ Votive (điểm lưu), cần gạt, tường vỡ, cổng, thang quan tài, thuyền tang, vật phẩm nhặt, đồng Obol, 4 NPC, đạn/sóng xung kích. Thêm chu kỳ chạy 8 frame cho Taper (4 frame hiện tại bị giật).

## Cách làm (áp dụng cho mọi mục)
1. Chọn model sinh ảnh có hỗ trợ đính kèm ảnh tham chiếu. **Một chat riêng cho mỗi mục E1…E5.**
2. Đính kèm đúng ảnh ghi ở mục đó, chọn đúng **Aspect Ratio**, dán prompt.
3. Kiểm tra trước khi tải: nét mực đen đậm + gạch bóng ngang kiểu khắc gỗ; nền xanh phẳng `#00FF00`; không chữ/watermark; mỗi vật nằm trong ô riêng, **không chạm nhau, không chạm mép ảnh**; đúng thứ tự như đã ghi.
4. Lệch → dán câu sửa ở cuối file vào **cùng chat**, đừng mở chat mới.
5. Lưu PNG, đúng tên + đúng thư mục (không resize/nén), rồi nhắn mình: **"đã bỏ ảnh <tên>"**.

**Ảnh đính kèm dùng chung:**
- Style anchor: `art-inbox/00_style_anchor/3d0fb387-8392-40ad-883b-61c10f7f38f7.jpg`
- Taper sheet 2: `art-inbox/01_taper/taper_sheet2_v1.jpg`
- Một tile đá R0 để lấy chất liệu: `art-inbox/06_tiles/r0_stone_top_v1.jpg`

| Mục | Việc | Ảnh | Ưu tiên |
|---|---|---|---|
| E1 | ~~Taper — 4 pose chạy xen kẽ~~ **ĐÃ GIAO + IMPORT (D-093)** | 1 | xong |
| E2 | Vật thể tương tác (bàn thờ, cần gạt, tường vỡ, cổng, thang quan tài, thuyền) — 8 ô | 1 | 2 |
| E3 | Vật phẩm nhặt + Obol — 8 ô | 1 | 3 |
| E4 | 4 NPC — 4 ô | 1 | 4 |
| E5 | Đạn, sóng xung kích, tàn tích — 8 ô | 1 | 5 |

---

## E1. Taper — 4 pose chạy xen kẽ (làm lại, lần 2)
**Lần 1 (`taper_run8_v1`) KHÔNG DÙNG ĐƯỢC:** model vẽ 10 pose lẫn lộn (leo tường, chém lên/xuống, chết, quỳ…) thay vì chu kỳ chạy, và pose 5 chạm mép phải. Lần này chỉ xin **4 pose xen kẽ** (down/up của hai chân) để ghép với 4 pose chạy đã có thành vòng 8 frame; tất cả phải **khớp đúng pose chạy trong ảnh đính kèm**.
- **Đính kèm 2 ảnh:** `01_taper/cf7c2e83-0c0f-4b0a-87b5-1d01e8f5073c.jpg` (có run_contact + run_passing) và `01_taper/taper_sheet2_v1.jpg` (có run contact B + passing B) · **Aspect Ratio:** `1:1`
- **Lưu:** `art-inbox/01_taper/taper_run_mid_v1.png`

```text
Match the attached references exactly: same character (a candle-bodied hero with a black wick, drip-melted ivory wax body, grey tattered cloak, a thin thorned iron "pricket" dagger), same proportions, same line weight, same palette, same size on canvas as the RUN poses in the attached sheets. No flame on the wick (drawn separately). Strict orthographic side view, ALL poses facing RIGHT. These are IN-BETWEEN frames of a running animation, so every pose must look like a sprint step, not a fight or climbing pose.

Draw a SQUARE sheet with exactly 4 poses in a 2 columns x 2 rows grid, equal cells, identical character scale and ground baseline in each row, at least 12% empty green margin around every pose so nothing touches a neighbour or the image border (the pricket tip and the cloak must stay fully inside their cell). Order, left to right, top row then bottom row:
1) Run "down" A: the frame right after the first contact pose: front foot now flat on the ground, body at its lowest, back leg starting to lift, torso leaning forward, pricket held low and forward in the front hand, cloak streaming behind.
2) Run "up" A: the frame right after the passing pose: pushing off the toe of the back leg, front leg reaching forward, body rising, same lean, same pricket and cloak position as the run poses.
3) Run "down" B: the same as 1 but with the OPPOSITE leg in front.
4) Run "up" B: the same as 2 but with the OPPOSITE leg pushing off.
In all four: the head and torso stay at about the same horizontal position as in the attached run poses (the body must not shift left or right), only legs, arms, cloak ripple and a small vertical bob change. Do NOT draw any wall, sword raised overhead, falling, kneeling or spellcasting pose.

Background MUST be perfectly flat solid pure green (#00FF00), no ground line, no cast shadow, no gradient, no grid lines, no boxes, no numbers, no text, no watermark.
```

---

## E2. Vật thể tương tác — 8 ô (4×2)
Kích thước trong game (tham khảo tỉ lệ, 1 ô lưới = 16 đơn vị; Taper cao ~39): bàn thờ 28×28, cần gạt 12×16, tường vỡ 16×32, cổng 16×32, thang quan tài 44×12, thuyền tang 44×22.
- **Đính kèm 3 ảnh:** style anchor + Taper sheet 2 (làm thước tỉ lệ) + tile đá R0 · **Aspect Ratio:** `16:9`
- **Lưu:** `art-inbox/07_props/props_interactables_v1.png`

```text
Match the woodcut ink style of the attached references exactly (bold black ink outlines, horizontal engraved hatching for shading, muted desaturated palette: weathered grey stone, dark iron, ivory beeswax, dull bronze, faded green moss). Strict orthographic SIDE view, flat 2D, no perspective. Use the small hero in the attached sheet only as a SCALE reference — do NOT draw him.

Draw a wide 16:9 sheet of 8 separate props in a 4 columns x 2 rows grid, each prop in its own cell with generous green margin, all sitting on the same ground baseline within a row, NOT touching each other. Order, left to right, top row then bottom row:
1) Votive altar (checkpoint): a small squat grey stone altar block with a worn carved candle-flame motif on the front, three unlit ivory beeswax candles standing on top with black wicks, no flames, melted wax drips down the stone. About 1.3x the height of the hero.
2) Lever, OFF position: a small stone base with a rusted iron lever whose handle tilts to the LEFT, ring-shaped grip, about half the hero's height.
3) Lever, ON position: the identical lever, handle tilted to the RIGHT.
4) Breakable wall, intact: a section of crumbling stone wall made of rough bricks, 1 unit wide and 2 units tall (twice the hero's height), slightly different, paler and more cracked bricks than normal wall so it reads as weak.
5) Breakable wall, cracked: the same wall with a big zig-zag crack and a few loose bricks, about to fall.
6) Iron gate (closed): a tall narrow wrought-iron portcullis in a stone frame, pointed bars, a heavy chain lock in the middle, about twice the hero's height and a quarter as wide.
7) Coffin lift platform: a wide flat horizontal coffin lid used as an elevator platform, dark wood with iron corner brackets and two hanging iron chains going straight UP out of the top edge of the image cell, about 3x the hero's width and a third of his height.
8) Funeral barge dock: a small narrow black funeral boat moored at its stern, high curved prow, a short iron lantern post at the front with an UNLIT lantern, dark water line not drawn, about 3x the hero's width.

No fire, no flames, no glowing lights anywhere (they are added by the game). Background MUST be perfectly flat solid pure green (#00FF00), no ground line, no cast shadow, no gradient, no grid lines, no boxes, no numbers, no text, no watermark.
```

---

## E3. Vật phẩm nhặt + Obol — 8 ô (4×2)
Vật phẩm nhỏ (~12 đơn vị = 1/3 chiều cao Taper), phải đọc được ngay trên nền tối: cho phép **viền sáng ngà/vàng nhạt** và ánh sáng hơi ấm (đây là đồ tốt, không phải quái).
- **Đính kèm 2 ảnh:** style anchor + Taper sheet 2 · **Aspect Ratio:** `16:9`
- **Lưu:** `art-inbox/07_props/props_items_v1.png`

```text
Match the woodcut ink style of the attached references exactly (bold black outlines, horizontal engraved hatching). These are small collectible items floating in the air, drawn as bold readable icons-in-the-world, strict front view, flat 2D. Each item has a thin pale-ivory rim light along its edges so it reads clearly on a dark background. Do NOT draw the hero.

Draw a wide 16:9 sheet of 8 items in a 4 columns x 2 rows grid, each in its own cell with generous green margin, equal size (each item fills about 60% of its cell), NOT touching each other. Order, left to right, top row then bottom row:
1) Flicker relic: a small dull-silver moth charm with spread wings and a tiny hole in the middle, hanging from a short thread loop.
2) Ignite relic: a long wooden matchstick with an UNBURNT dark red head, tied with a thin black ribbon.
3) Hot Wax relic: a small glass vial of thick molten-looking ivory wax with a cork stopper and a wax drip down the side.
4) Ember Shot relic: a small clay bead shaped like a cinder, cracked with a faint inner glow of dim orange-red between cracks.
5) Wax Shard: an irregular chunk of pale ivory beeswax with a smooth melted edge and a few translucent facets.
6) Bell Shard: a curved fragment of a bronze church bell with a jagged broken edge and a patina of green.
7) Beeswax Ring: a simple ring made of ivory beeswax with a tiny knot of black wick as a stone.
8) Obol coin: a worn bronze funerary coin with a square hole in the centre and a faint engraved crescent moon on the face, shown slightly turned so its thickness is visible.

Background MUST be perfectly flat solid pure green (#00FF00), no ground line, no cast shadow, no gradient, no grid lines, no boxes, no numbers, no text, no watermark.
```

---

## E4. 4 NPC — 4 ô (4×1)
NPC cao gần bằng Taper (~39 đơn vị), đứng yên, hơi thở nhẹ; góc nhìn ngang, **quay sang PHẢI**. Giọng điệu: buồn, trang nghiêm, hơi hài đen.
- **Đính kèm 2 ảnh:** style anchor + Taper sheet 2 (thước tỉ lệ) · **Aspect Ratio:** `16:9`
- **Lưu:** `art-inbox/07_props/npcs_v1.png`

```text
Match the woodcut ink style of the attached references exactly (bold black ink outlines, horizontal engraved hatching, muted desaturated palette). All figures stand in a calm idle pose, strict orthographic side view facing RIGHT, flat 2D, same ground baseline, about the same height as the hero in the attached sheet (except where noted). Do NOT draw the hero himself.

Draw a wide 16:9 sheet with 4 characters in a single row of 4 equal cells, generous green margin, not touching each other. Order, left to right:
1) The Sexton: a very old, stooped chapel caretaker in a long patched dark-grey cassock, a ring of heavy iron keys on his belt, a small unlit lantern in one hand, a kind tired face with long drooping eyebrows, bald with tufts of white hair.
2) The Charcoal Scribe: a thin tall wandering mapmaker in a long ink-stained coat with big pockets, a flat wide hat, a roll of paper tucked under one arm, a stick of charcoal in the other hand, smudged black fingertips, a humming, content expression.
3) Grout: a small chubby stone gargoyle (only about 60% of the hero's height) with stubby bat wings folded, big round eyes, standing nervously on tiptoe, one hand clutching the other, an anxious but friendly face, moss on its shoulders.
4) The Engraver: a stocky craftsman with a thick leather apron over a plain tunic, rolled sleeves, a small chisel in one hand and a wooden mallet in the other, magnifying glass pushed up on the forehead, focused face with a short beard.

Background MUST be perfectly flat solid pure green (#00FF00), no ground line, no cast shadow, no gradient, no grid lines, no boxes, no numbers, no text, no watermark.
```

---

## E5. Đạn, sóng xung kích, tàn tích — 8 ô (4×2)
Đạn của quái là **mối nguy** → màu lạnh tím xám Gloam (không cam/vàng); đạn Ember Shot của Taper là **của người chơi** → ấm cam được phép.
- **Đính kèm 2 ảnh:** style anchor + Taper sheet 2 · **Aspect Ratio:** `16:9`
- **Lưu:** `art-inbox/07_props/props_projectiles_v1.png`

```text
Match the woodcut ink style of the attached references exactly (bold black ink outlines, horizontal engraved hatching). Strict 2D side view. Small game effects and props, each in its own cell with generous green margin, NOT touching each other. Do NOT draw the hero.

Draw a wide 16:9 sheet of 8 items in a 4 columns x 2 rows grid. Order, left to right, top row then bottom row:
1) Enemy bolt, flying to the RIGHT: a sharp black thorn dart wrapped in a wisp of cold violet-grey Gloam mist (#6e5578, #9a84a0) trailing behind it to the left.
2) Enemy bolt variant, flying to the RIGHT: a small ball of tangled cold violet-grey smoke with a pale grey core and a short smoky tail to the left.
3) Shockwave crest, travelling RIGHT along the ground: a low crescent wave of cracked grey stone dust and pebbles, taller at the front, flat at the bottom, with violet-grey wisps. About 16 units tall, drawn flat on the bottom edge of the cell.
4) Mound / ground burst: a small heap of loose earth and bone fragments breaking upward from the ground, flat at the bottom, pale violet-grey dust around it.
5) Ember Shot (the hero's own spell), flying to the RIGHT: a teardrop of glowing molten wax and fire, hot orange and pale yellow core, a comet-like tail to the left. Warm colours allowed here.
6) Ember Shot impact: a small starburst of orange sparks and a ring of soot, hot centre, radiating outward.
7) Guttered remnant: the hero's dropped belongings, a small low puddle of melted ivory wax with a few bronze coins and a tiny black wick lying in it, a faint pale ghostly wisp rising above it.
8) Gloam veil wisp: a vertical curtain section of thin dark-violet smoke strands hanging down, fading to transparent at the bottom, about 2 units tall (twice the hero's height), a pale violet-grey sheen.

Background MUST be perfectly flat solid pure green (#00FF00), no ground line, no cast shadow, no gradient, no grid lines, no boxes, no numbers, no text, no watermark.
```

*(Nếu một ô sai tỉ lệ hoặc dính nhau: gen từng vật riêng `1:1`, mở đầu bằng "Match the attached references exactly… Draw ONLY item N:".)*

---

## Câu sửa nhanh (dán thẳng vào cùng chat)
- **Quái/boss/đá có lửa hoặc ánh cam/vàng:**
  `Fix: remove ALL warm orange, yellow, or red colours/glows completely. Replace them with desaturated cold violet-grey Gloam (#6e5578, #9a84a0) where a glow is needed, otherwise plain stone/ink tones. Keep everything else identical.`
- **Góc 3/4 hoặc quay sang trái:**
  `Fix: make it a strict flat 2D orthographic side view facing RIGHT (profile view), keeping the exact same character design, woodcut style, and flat #00FF00 green background.`
- **Nền xanh loang gradient / có bóng dưới chân:**
  `Fix: remove all ground shadows, floor planes, fog, and gradients. The entire background must be a uniform flat solid chroma-key green (#00FF00).`
- **Tỉ lệ nhân vật các pose lệch nhau:**
  `Keep the exact same character height, head size, and ground baseline as the attached reference image; only change the pose.`
- **`stone_fill` không liền mạch (thấy đường nối khi lát):**
  `Fix: make this texture perfectly seamless. The left edge must match the right edge pixel for pixel and the top edge must match the bottom edge. Remove any vignette, darkening, or border toward the edges. Keep the same stone style.`
- **Mảnh strip (top/oneway/spikes) bị cắt nghiêng hoặc đầu hai bên không khớp:**
  `Fix: the strip must be perfectly horizontal with straight vertical cut ends, and the pattern at the left end must continue exactly into the pattern at the right end so it tiles sideways. Keep the flat #00FF00 background.`
