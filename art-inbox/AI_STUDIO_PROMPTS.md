# Prompt Google AI Studio — đợt còn lại (paste thẳng)

Mỗi khối code bên dưới là **một prompt hoàn chỉnh**, không còn chỗ trống phải điền — copy cả khối, dán vào AI Studio.
Đợt 1 (quái, boss, UI, nền R0/R1) đã giao xong → xem `AI_STUDIO_PROMPTS_ARCHIVE.md`.

## Cách làm (áp dụng cho mọi mục)
1. Chọn model sinh ảnh có hỗ trợ đính kèm ảnh tham chiếu. **Một chat riêng cho mỗi mục A, B; mục C: 1 chat cho mỗi vùng (5 ảnh liên tiếp).**
2. Đính kèm đúng ảnh ghi ở mục đó, chọn đúng **Aspect Ratio**, dán prompt.
3. Kiểm tra trước khi tải: nét mực đen đậm + gạch bóng ngang kiểu khắc gỗ; nền xanh phẳng `#00FF00` (trừ `stone_fill`); không chữ/watermark; **không cam/vàng** ở quái/boss/đá.
4. Lệch → dán câu sửa ở cuối file vào **cùng chat**, đừng mở chat mới.
5. Lưu PNG, đúng tên + đúng thư mục (không resize/nén), rồi nhắn mình: **"đã bỏ ảnh <tên>"**.

**Ảnh đính kèm dùng chung:**
- Style anchor: `art-inbox/00_style_anchor/3d0fb387-8392-40ad-883b-61c10f7f38f7.jpg`
- Taper sheet 10 pose đã duyệt: `art-inbox/01_taper/cf7c2e83-0c0f-4b0a-87b5-1d01e8f5073c.jpg`
- Snuffer idle: `art-inbox/03_bosses/snuffer_idle_v1.jpg`

| Mục | Việc | Ảnh | Ưu tiên |
|---|---|---|---|
| A | Snuffer — pose thế thủ (parry) | 1 | 1 |
| B | Taper — sheet 10 pose bổ sung | 1 | 2 |
| C | Tileset HD R1 rồi R0 | 5 + 5 | 3 (R1 trước) |

---

## A. Snuffer — pose thế thủ mới
Lý do: pose telegraph hiện gần như trùng idle, người chơi không biết lúc Snuffer đỡ đòn.
- **Đính kèm:** `03_bosses/snuffer_idle_v1.jpg` · **Aspect Ratio:** `1:1`
- **Lưu:** `art-inbox/03_bosses/snuffer_parry_v1.png`

```text
Keep the exact same "Snuffer" boss character from the attached image: same tall cone-shaped witch-hat, same very dark storm coat with high collar, same bronze bell-shaped snuffer cap, same woodcut ink style, same proportions, same size on canvas. Strict orthographic side view, facing RIGHT. Only change the pose.

POSE (Parry stance, must read instantly as a DEFENSIVE guard and look clearly different from the idle pose): feet planted wide and low, knees bent, torso squared and leaning slightly forward, BOTH hands gripping the long pole of the snuffer held perfectly VERTICAL right in front of the body like a staff-shield, the bronze bell cap pointing straight UP above his head height, the pole's lower end almost touching the ground. Coat hem flaring outward as if braced. Calm, patient, predatory.

PALETTE RULE: hostile boss, no orange or yellow anywhere. Keep the faint lighter rim along the coat edges for readability.

OUTPUT: Square 1:1 image, boss centred filling about 80% of the image height with generous empty margin on all sides. Perfectly flat solid pure green background (#00FF00), no ground, no cast shadow, no gradient, no text, no watermark.
```

---

## B. Taper — 10 pose bổ sung (1 sheet, 5×2)
Mục đích: chạy đủ 4 pose, bám tường, lượn, niệm phép, chém lên/xuống, ngã quỵ + chảy thành vũng sáp, quỳ nghỉ ở Altar.
- **Đính kèm 2 ảnh:** style anchor + Taper sheet 10 pose · **Aspect Ratio:** `16:9`
- **Lưu:** `art-inbox/01_taper/taper_sheet2_v1.png`

```text
Match the attached references exactly: same character (a candle-bodied hero with a black wick, drip-melted ivory wax body, grey tattered cloak, a thin thorned iron "pricket" dagger), same proportions, same line weight, same palette, same size on canvas as in the 10-pose sheet. No flame on the wick (the flame is drawn separately). Strict orthographic side view, ALL poses facing RIGHT.

Draw a wide 16:9 pose sheet with 10 poses in a 5 columns x 2 rows grid, equal spacing, same character scale, same ground baseline in each row, generous green margin around every pose so nothing touches a neighbour. Order, left to right, top row then bottom row:
1) Run, contact pose B: the OPPOSITE leg reaching forward compared to the earlier run_contact, body leaning forward, cloak streaming behind, pricket held forward.
2) Run, passing pose B: the OPPOSITE foot under the body compared to the earlier run_passing, body slightly lower.
3) Wall slide: pressed against an invisible vertical wall on his RIGHT side, one arm raised with the hand flat against the wall, legs dangling and scraping, cloak pulled upward above him, head turned toward the wall.
4) Glide: arms spread wide, cloak fully spread flat like bat wings, body tilted slightly back, legs trailing.
5) Cast: leaning back then thrusting the pricket forward with one arm fully extended, the other arm pulled back, cloak whipping forward, intense focus.
6) Slash up: pricket swung straight UP above the head, body stretched upward on tiptoes, cloak trailing below.
7) Slash down: diving pogo-strike, pricket pointing straight DOWN below the feet, knees tucked up, cloak flaring upward.
8) Death A: staggering and sagging, knees buckling, wax body drooping and starting to melt, head bowed, pricket slipping from the hand.
9) Death B: collapsed into a low puddle of melted ivory wax on the ground with the grey cloak lying over it and the dropped pricket beside it, the black wick lying flat.
10) Rest: kneeling on one knee with the pricket planted point-down in the ground, both hands folded on the pommel, head bowed, cloak draped around.

Background MUST be perfectly flat solid pure green (#00FF00), no ground line, no cast shadow, no gradient, no grid lines, no boxes, no numbers, no text, no watermark.
```

*(Nếu sheet sai tỉ lệ giữa các pose: gen từng pose riêng `1:1`, mở đầu bằng "Match the attached reference exactly… Only change the pose.")*

---

## C. Tileset HD — mảnh rời (tool tự ghép 16 ô bằng code)
Gemini hay vẽ sai mép tile ghép nên **không xin atlas**, chỉ xin 5 mảnh rời mỗi vùng. Mỗi vùng = **1 chat, 5 prompt liên tiếp** (ảnh sau cùng chất liệu với ảnh trước). **Đính kèm style anchor** ở prompt đầu của chat. Tạo thư mục `art-inbox/06_tiles/` nếu chưa có. Mái che và nước dùng lại từ ảnh nền, không cần gen.

### C-1. R1 — Weeping Necropolis (làm TRƯỚC)
**R1.1 ruột đá (phải TILE liền mạch)** · Aspect `1:1` · lưu `art-inbox/06_tiles/r1_stone_fill_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading). Hand-painted 2D gothic metroidvania environment tile art ("Vespergrave"), flat front-on orthographic view, NO perspective, NO 3D, NOT pixel art. Material: cold blue-grey carved stone (#3e4657, #545e6f, #8c96a3), fine engraved lines, faint lichen, damp dark seams. Lit softly from above. No fire, no orange or yellow light, no text, no watermark.

A perfectly SEAMLESS TILEABLE square texture of a stone wall interior: irregular carved stone blocks about 1/4 of the image wide with dark mortar seams. The left edge must continue exactly into the right edge and the top edge exactly into the bottom edge (no vignette, no border, no highlights toward the edges). Fills the entire square edge to edge, no green background.
```
**R1.2 mặt trên (mép đi được)** · Aspect `16:9` · lưu `art-inbox/06_tiles/r1_stone_top_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading). Hand-painted 2D gothic metroidvania environment tile art ("Vespergrave"), flat front-on orthographic view, NO perspective, NO 3D, NOT pixel art. Material: cold blue-grey carved stone (#3e4657, #545e6f, #8c96a3), fine engraved lines, faint lichen, damp dark seams. Lit softly from above. No fire, no orange or yellow light, no text, no watermark.

A single horizontal strip of the TOP SURFACE of a stone ledge, centred on a flat pure green (#00FF00) background: a thin bright worn walkable lip with a few moss tufts or small grass blades along the top edge, and below it the first 25% of stone block texture ending in a straight horizontal line at the bottom. The strip is perfectly horizontal, spans nearly the full image width, and its left and right ends are cut cleanly vertical and match each other so it can repeat sideways. No ground shadow.
```
**R1.3 cạnh tường (mép ngoài)** · Aspect `9:16` · lưu `art-inbox/06_tiles/r1_stone_side_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading). Hand-painted 2D gothic metroidvania environment tile art ("Vespergrave"), flat front-on orthographic view, NO perspective, NO 3D, NOT pixel art. Material: cold blue-grey carved stone (#3e4657, #545e6f, #8c96a3), fine engraved lines, faint lichen, damp dark seams. Lit softly from above. No fire, no orange or yellow light, no text, no watermark.

A single VERTICAL strip of the SIDE EDGE of a stone wall (the face where the wall ends), centred on flat pure green (#00FF00): chipped, rounded outer edge of stone blocks with a dark ink outline on the outer side and stone texture on the inner side; perfectly vertical, its top and bottom ends cut cleanly horizontal and matching so it can repeat downward.
```
**R1.4 bệ một chiều** · Aspect `16:9` · lưu `art-inbox/06_tiles/r1_oneway_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading). Hand-painted 2D gothic metroidvania environment tile art ("Vespergrave"), flat front-on orthographic view, NO perspective, NO 3D, NOT pixel art. Material: cold blue-grey carved stone (#3e4657, #545e6f, #8c96a3), fine engraved lines, faint lichen, damp dark seams. Lit softly from above. No fire, no orange or yellow light, no text, no watermark.

A single horizontal one-way PLATFORM strip, centred on flat pure green (#00FF00): a thin carved stone slab about 1/6 of the image height thick, with two small iron brackets underneath. Perfectly horizontal, cleanly cut vertical ends that repeat sideways. Nothing under it.
```
**R1.5 gai nhọn** · Aspect `16:9` · lưu `art-inbox/06_tiles/r1_spikes_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading). Hand-painted 2D gothic metroidvania environment tile art ("Vespergrave"), flat front-on orthographic view, NO perspective, NO 3D, NOT pixel art. Material: cold blue-grey carved stone (#3e4657, #545e6f, #8c96a3), fine engraved lines, faint lichen, damp dark seams. Lit softly from above. No fire, no orange or yellow light, no text, no watermark.

A single horizontal row of rusted iron GRAVE SPIKES / railing spears pointing up, evenly spaced, standing on a thin dark base bar, centred on flat pure green (#00FF00); perfectly horizontal, repeating pattern with cleanly cut vertical ends so it tiles sideways.
```

### C-2. R0 — Lychgate
**R0.1 ruột đá (phải TILE liền mạch)** · Aspect `1:1` · lưu `art-inbox/06_tiles/r0_stone_fill_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading). Hand-painted 2D gothic metroidvania environment tile art ("Vespergrave"), flat front-on orthographic view, NO perspective, NO 3D, NOT pixel art. Material: weathered warm-grey stone mixed with dark packed earth and patches of muted green moss (#4a5a3a), old mortar, hairline cracks. Lit softly from above. No fire, no orange or yellow light, no text, no watermark.

A perfectly SEAMLESS TILEABLE square texture of a stone wall interior: irregular carved stone blocks about 1/4 of the image wide with dark mortar seams. The left edge must continue exactly into the right edge and the top edge exactly into the bottom edge (no vignette, no border, no highlights toward the edges). Fills the entire square edge to edge, no green background.
```
**R0.2 mặt trên (mép đi được)** · Aspect `16:9` · lưu `art-inbox/06_tiles/r0_stone_top_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading). Hand-painted 2D gothic metroidvania environment tile art ("Vespergrave"), flat front-on orthographic view, NO perspective, NO 3D, NOT pixel art. Material: weathered warm-grey stone mixed with dark packed earth and patches of muted green moss (#4a5a3a), old mortar, hairline cracks. Lit softly from above. No fire, no orange or yellow light, no text, no watermark.

A single horizontal strip of the TOP SURFACE of a stone ledge, centred on a flat pure green (#00FF00) background: a thin bright worn walkable lip with a few moss tufts or small grass blades along the top edge, and below it the first 25% of stone block texture ending in a straight horizontal line at the bottom. The strip is perfectly horizontal, spans nearly the full image width, and its left and right ends are cut cleanly vertical and match each other so it can repeat sideways. No ground shadow.
```
**R0.3 cạnh tường (mép ngoài)** · Aspect `9:16` · lưu `art-inbox/06_tiles/r0_stone_side_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading). Hand-painted 2D gothic metroidvania environment tile art ("Vespergrave"), flat front-on orthographic view, NO perspective, NO 3D, NOT pixel art. Material: weathered warm-grey stone mixed with dark packed earth and patches of muted green moss (#4a5a3a), old mortar, hairline cracks. Lit softly from above. No fire, no orange or yellow light, no text, no watermark.

A single VERTICAL strip of the SIDE EDGE of a stone wall (the face where the wall ends), centred on flat pure green (#00FF00): chipped, rounded outer edge of stone blocks with a dark ink outline on the outer side and stone texture on the inner side; perfectly vertical, its top and bottom ends cut cleanly horizontal and matching so it can repeat downward.
```
**R0.4 bệ một chiều** · Aspect `16:9` · lưu `art-inbox/06_tiles/r0_oneway_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading). Hand-painted 2D gothic metroidvania environment tile art ("Vespergrave"), flat front-on orthographic view, NO perspective, NO 3D, NOT pixel art. Material: weathered warm-grey stone mixed with dark packed earth and patches of muted green moss (#4a5a3a), old mortar, hairline cracks. Lit softly from above. No fire, no orange or yellow light, no text, no watermark.

A single horizontal one-way PLATFORM plank strip, centred on flat pure green (#00FF00): a thin weathered wooden plank about 1/6 of the image height thick, with two small iron brackets underneath. Perfectly horizontal, cleanly cut vertical ends that repeat sideways. Nothing under it.
```
**R0.5 gai nhọn** · Aspect `16:9` · lưu `art-inbox/06_tiles/r0_spikes_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading). Hand-painted 2D gothic metroidvania environment tile art ("Vespergrave"), flat front-on orthographic view, NO perspective, NO 3D, NOT pixel art. Material: weathered warm-grey stone mixed with dark packed earth and patches of muted green moss (#4a5a3a), old mortar, hairline cracks. Lit softly from above. No fire, no orange or yellow light, no text, no watermark.

A single horizontal row of rusted iron GRAVE SPIKES / railing spears pointing up, evenly spaced, standing on a thin dark base bar, centred on flat pure green (#00FF00); perfectly horizontal, repeating pattern with cleanly cut vertical ends so it tiles sideways.
```

Làm **R1 trước** (vùng chơi chính); R0 sau nếu R1 ổn.

---

## D. Đợt sửa sau khi kiểm tra ảnh (2026-12-04) — dán vào CHÍNH chat đã gen ảnh đó
**Kiểm tra lại lần 2:** ✅ `snuffer_parry_v1` (một gậy, tư thế thế thủ rõ) · ✅ `taper_sheet2_v1` pose 1 (khác pose cũ 8.2%) và pose 3 (hết đường tường) · ❌ còn đúng **1 việc**: pose 5 (cast) vẫn chạm mép phải, mũi dao bị cắt.

**D3. Taper cast — ĐÃ GEN, KHÔNG DÙNG ĐƯỢC (kiểm tra lần 3).** `taper_cast_v2` có lưỡi dao nằm trọn trong ảnh nhưng thân **mất chân** (chỉ còn thân + giọt sáp, như đang lơ lửng) và mất dáng nghiêng/đứng rộng của pose 5 trong sheet. Hướng xử lý: **dùng pose 5 của `taper_sheet2_v1` và ghép mũi dao từ `taper_cast_v2` bằng code lúc import** — không cần gen thêm. Prompt D3 bên dưới giữ lại chỉ phòng khi muốn thử lần nữa (thêm câu "show both legs and both feet in a wide low stance planted on the ground").

*(Prompt cũ)* gen riêng 1 pose (gen trong sheet không dịch pose vào được). Đính kèm `01_taper/taper_sheet2_v1.jpg` và style anchor, Aspect Ratio `1:1`, lưu `01_taper/taper_cast_v2.png`.
```text
Keep the exact same character as in the attached images (a candle-bodied hero with a black wick, drip-melted ivory wax body, grey tattered cloak, a thin thorned iron "pricket" dagger), same proportions, same line weight, same palette. No flame on the wick. Strict orthographic side view, facing RIGHT.

Draw ONLY the "Cast" pose, as in pose 5 of the attached new sheet: leaning back then thrusting the pricket forward with one arm fully extended, the other arm pulled back, cloak whipping forward, intense focus.

CRITICAL: the ENTIRE pricket, from the hilt to the sharp tip, must be fully visible. Keep at least 15% of the image width empty between the tip of the pricket and the right edge, and at least 10% empty margin on every other side. Nothing may be cropped or touch the image border. The character (without the extended arm) fills about 70% of the image height.

OUTPUT: square 1:1 image on a perfectly flat solid pure green (#00FF00) background, no ground line, no cast shadow, no gradient, no text, no watermark.
```

*(D1 Snuffer và D2 sheet đã xong, không cần làm lại.)*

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
