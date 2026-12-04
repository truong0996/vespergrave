# Prompt Google AI Studio — hiện KHÔNG còn mục nào chờ gen

Mỗi khối code bên dưới là **một prompt hoàn chỉnh**, không còn chỗ trống phải điền — copy cả khối, dán vào AI Studio.
Đợt 1–4 (quái, boss, UI, nền, Snuffer parry, Taper sheet 2/3, tileset HD, chu kỳ chạy, vật thể, vật phẩm, NPC, đạn, Pricket/Sigil) đã giao + import xong → xem `AI_STUDIO_PROMPTS_ARCHIVE.md`.

---

## Còn có thể cần sau này (chưa xếp lịch)
Pose chết/hurt riêng cho quái (hiện HitFlash + tan thành sáp), pose Gutterling 2–3 giống người, art `parry_totem` (chỉ phòng test), bản đồ than chì HD, ability mới (grapple/swim/comet — 07 §2). Khi cần mình sẽ viết prompt mới vào file này.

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
