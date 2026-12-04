# Prompt Google AI Studio — đợt 4: Pricket/Sigil + 2 pose Taper (paste thẳng)

Mỗi khối code bên dưới là **một prompt hoàn chỉnh**, không còn chỗ trống phải điền — copy cả khối, dán vào AI Studio.
Đợt 1–3 (quái, boss, UI, nền, Snuffer parry, Taper sheet 2, tileset HD, chu kỳ chạy, vật thể tương tác, vật phẩm, NPC, đạn) đã giao + import xong → xem `AI_STUDIO_PROMPTS_ARCHIVE.md`.

## Vì sao đợt này
Hai việc nhỏ cuối: Pricket và 4 Sigil vẫn là hình kim cương tạm (khi nhặt + trong menu), và Taper chưa có pose riêng cho Remelt và Look down (đang dùng pose `land`).

## Cách làm (áp dụng cho mọi mục)
1. Chọn model sinh ảnh có hỗ trợ đính kèm ảnh tham chiếu. **Một chat riêng cho mỗi mục E6, E7.**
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
| E6 | Pricket + 4 Sigil (charm) — 5 ô | 1 | 6 |
| E7 | Taper — pose Remelt + Look down | 1 | 7 |

---

## E6. Pricket + 4 Sigil (charm) — 5 ô (5×1)
Hiện Pricket và 4 Sigil (`grave_seer`, `kindling`, `long_spike`, `quick_melt`) vẫn là hình kim cương tạm trong game (nhặt + menu). Cùng cỡ/kiểu với đợt vật phẩm E3 (viền sáng ngà mỏng quanh mép).
- **Đính kèm 2 ảnh:** style anchor + `art-inbox/07_props/props_items_v1.jpg` (đợt vật phẩm đã duyệt, để khớp nét) · **Aspect Ratio:** `16:9`
- **Lưu:** `art-inbox/07_props/props_charms_v1.png`

```text
Match the woodcut ink style, line weight and palette of the attached item sheet exactly: bold black outlines, horizontal engraved hatching, muted desaturated colours, a thin pale-ivory rim light along every edge so each item reads on a dark background. Small collectible items floating in the air, strict front view, flat 2D. Do NOT draw any character.

Draw a wide 16:9 sheet with 5 items in a single row of 5 equal cells, each item filling about 60% of its cell, generous green margin, NOT touching each other. Order, left to right:
1) Pricket: a thin thorned iron dagger standing upright (point up), a spiked iron blade with small thorn barbs, a simple cross-guard of twisted iron, a black leather-wrapped grip and a small iron ring pommel. Dark iron with a pale rim light.
2) Sigil of the Grave-Seer: a round pewter charm on a short loop of thread, engraved with an open eye whose pupil is a small crescent moon, a faint green patina.
3) Sigil of Kindling: a round pewter charm on a short loop of thread, engraved with three small upward flame shapes, warm tarnish with a very faint orange glint in the engraving.
4) Sigil of the Long Spike: a round pewter charm on a short loop of thread, engraved with one very long thin vertical spike piercing a small circle.
5) Sigil of Quick Melt: a round pewter charm on a short loop of thread, engraved with a single falling wax drop inside a small hourglass outline.
All four sigils share the same round charm shape and size so they read as a set.

Background MUST be perfectly flat solid pure green (#00FF00), no ground line, no cast shadow, no gradient, no grid lines, no boxes, no numbers, no text, no watermark.
```

---

## E7. Taper — 2 pose còn thiếu: Remelt (hồi sáp) và Look down (nhìn xuống)
Hiện đang dùng tạm pose `land` cho cả hai. Cùng kích thước/tỉ lệ như các pose trong sheet đã có.
- **Đính kèm 2 ảnh:** style anchor + `01_taper/taper_sheet2_v1.jpg` · **Aspect Ratio:** `16:9`
- **Lưu:** `art-inbox/01_taper/taper_sheet3_v1.png`

```text
Match the attached references exactly: same character (a candle-bodied hero with a black wick, drip-melted ivory wax body, grey tattered cloak, a thin thorned iron "pricket" dagger), same proportions, same line weight, same palette, same size on canvas as the poses in the attached sheet. No flame on the wick (the flame is drawn separately). Strict orthographic side view, both poses facing RIGHT.

Draw a wide 16:9 sheet with exactly 2 poses in 2 equal cells side by side, same character scale and same ground baseline, at least 12% empty green margin around each pose:
1) Remelt: standing still and hunched, knees slightly bent, both hands pressed against the chest, head bowed with eyes closed in calm concentration, the pricket held loosely at the side pointing down, the wax body glistening wetly with drips running UPWARD along it, cloak hanging still.
2) Look down: standing, torso bent forward at the waist and head tilted sharply down as if peering over a ledge at the ground in front of the feet, one hand resting on the knee, the pricket held low behind, cloak hanging forward over the shoulder.

Background MUST be perfectly flat solid pure green (#00FF00), no ground line, no cast shadow, no gradient, no grid lines, no boxes, no numbers, no text, no watermark.
```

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
