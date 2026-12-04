# [LƯU TRỮ] Prompt đợt 1 cho Google AI Studio — ĐÃ GIAO XONG

> Quái, boss, UI, nền R0/R1 trong file này đều đã có ảnh và đã vào game (D-072). Prompt đang cần dùng nằm ở `AI_STUDIO_PROMPTS.md`. File này chỉ để tra cứu/gen lại.

File này tổng hợp **prompt copy-paste 1 lần** (đã gộp sẵn Style Preamble + mô tả chi tiết + quy chuẩn nền/góc nhìn) cho toàn bộ phần art còn thiếu trong `art-inbox/`, tối ưu cho giao diện **chat nối tiếp** trên Google AI Studio.

> **Ảnh style anchor chuẩn dùng để đính kèm:**
> [3d0fb387-8392-40ad-883b-61c10f7f38f7.jpg](00_style_anchor/3d0fb387-8392-40ad-883b-61c10f7f38f7.jpg)

---

## Cách thao tác nhanh trên Google AI Studio

1. Chọn model sinh ảnh trong AI Studio (ví dụ dòng Gemini / Nano Banana có hỗ trợ đính kèm ảnh tham chiếu).
2. **Kiểm tra nhanh mỗi ảnh sinh ra trước khi tải về:**
   - Nét mực đen đậm, có gạch bóng ngang kiểu tranh khắc gỗ (woodcut/Doré) trong vùng tối, đúng chất ảnh anchor.
   - **Quái & Boss:** quay sang **PHẢI**, nhìn ngang **trực giao** (không góc 3/4), **TUYỆT ĐỐI KHÔNG CÓ lửa/ánh sáng màu cam hoặc vàng** (chỉ dùng tím xám Gloam).
   - Nền xanh lá phẳng `#00FF00` (trừ `ui_title_logo_bg` và 2 lớp nền xa `r0_bg_far`, `r1_bg_far`).
   - Nếu ảnh hơi sai (vd: có lửa cam, quay nhầm trái, chạm mép): **nhắn sửa ngay trong chính chat đó** bằng các câu mẫu ở cuối file thay vì mở chat mới.

### Bảng tiến độ hiện tại
- **Đã có:** Taper anchor (`00_style_anchor/`), Taper 10-pose sheet (`01_taper/`), `gloam_crow_sheet_v1.png`, `gutterling_sheet_v1.png`, `lychgate_guard_sheet_v1.png` (`02_enemies/`).
- **Cần làm tiếp:**
  1. `02_enemies/` — **5 quái còn lại** (+ prompt sửa v2 tùy chọn cho Gutterling / Lychgate Guard).
  2. `03_bosses/` — **3 boss × 3 pose = 9 ảnh**.
  3. `04_ui_vfx/` — **5 ảnh UI**.
  4. `05_environment/` — **6 lớp nền parallax R0 & R1**.

---

## Phần 1 — 5 Quái còn lại (`02_enemies/`)

> **Thiết lập cho mỗi quái:** Mở **1 chat mới cho mỗi con** → Đính kèm ảnh anchor Taper → Chọn **Aspect Ratio `16:9`** → Dán 1 block prompt dưới đây → Lưu ảnh vào `art-inbox/02_enemies/<tên_file>_v1.png`.

### 1.1 Reliquary Pilgrim → `02_enemies/pilgrim_sheet_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading); this is a different, hostile character.

STYLE & VIEW: Hand-painted 2D gothic metroidvania game art ("Vespergrave", woodcut by candlelight). Strict orthographic side view, ALL 3 poses facing RIGHT, no perspective, no 3/4 view, lit softly from above-front. NOT pixel art, NOT 3D render, NOT glossy.

CHARACTER: "Reliquary Pilgrim", a hunched hooded figure in a long weathered cold blue-grey travel robe (#3e4657, #545e6f, #8c96a3) with a tall pointed lancet-arch hood. He hugs a large ornate dark wood-and-bronze reliquary box (#3d3020, #6e5634, #a8844a) in front of his chest as a shield (box facing right). His face is hidden inside the hood shadow with only one tiny desaturated violet-grey ember-eye (#9a84a0). No real-world religious symbols or crosses.

PALETTE RULE: Hostile creature — ANY glow or ember MUST be desaturated violet-grey Gloam (#4b3754, #6e5578, #9a84a0). NEVER use any orange, yellow, or warm fire.

LAYOUT & OUTPUT: Wide 16:9 horizontal pose sheet with 3 poses side by side, equal spacing, same character scale, same ground baseline, left to right:
1) Idle: walking slowly hunched forward hugging the reliquary box.
2) Attack telegraph: reliquary box raised slightly and braced back in anticipation.
3) Attack active: reliquary box thrust sharply forward in a heavy shove.
Background MUST be perfectly flat solid pure green (#00FF00), no ground, no cast shadow, no gradient, no grid lines, no boxes, no text, no watermark. Generous green margin around all 3 poses.
```

### 1.2 Weeping Statue → `02_enemies/weeping_statue_sheet_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading); this is a different, hostile character.

STYLE & VIEW: Hand-painted 2D gothic metroidvania game art ("Vespergrave", woodcut by candlelight). Strict orthographic side view, ALL 3 poses facing RIGHT, no perspective, no 3/4 view, lit softly from above-front. NOT pixel art, NOT 3D render, NOT glossy.

CHARACTER: "Weeping Statue", a stone graveyard mourner statue in a long draped stone robe, veiled head bowed, made of weathered cold grey stone (#3e4657, #545e6f, #8c96a3, #b0b7bd) with subtle patches of muted green moss (#4a5a3a). No real-world religious symbols.

PALETTE RULE: Hostile creature — ANY cracks, glow, or smoke MUST be desaturated violet-grey Gloam (#4b3754, #6e5578, #9a84a0). NEVER use any orange, yellow, or warm light.

LAYOUT & OUTPUT: Wide 16:9 horizontal pose sheet with 3 poses side by side, equal spacing, same character scale, same ground baseline, left to right:
1) Idle: perfectly still ordinary veiled statue with stone hands covering its bowed face.
2) Attack telegraph: cracks of desaturated violet-grey light spreading across the stone, hands starting to lower from the face.
3) Attack active: stone arms swung forward in a heavy sweeping blow, hood pulled back slightly revealing an empty hollow dark face with desaturated violet-grey smoke streaming from the eyes.
Background MUST be perfectly flat solid pure green (#00FF00), no ground, no cast shadow, no gradient, no grid lines, no boxes, no text, no watermark. Generous green margin around all 3 poses.
```

### 1.3 Coffin Crawler → `02_enemies/coffin_crawler_sheet_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading); this is a different, hostile character.

STYLE & VIEW: Hand-painted 2D gothic metroidvania game art ("Vespergrave", woodcut by candlelight). Strict orthographic side view, ALL 3 poses facing RIGHT, no perspective, no 3/4 view, lit softly from above-front. NOT pixel art, NOT 3D render, NOT glossy.

CHARACTER: "Coffin Crawler", a narrow weathered wooden-and-bronze coffin (#3d3020, #6b5a4a, #6e5634) moving horizontally on many thin pale bone/wax hand-like legs underneath (#d4c3a3, #a38d72). Desaturated violet-grey smoke (#6e5578, #9a84a0) leaks from the lid crack, with a tiny cold violet-grey eye glinting inside. No real-world religious symbols.

PALETTE RULE: Hostile creature — ANY glow or smoke MUST be desaturated violet-grey Gloam (#4b3754, #6e5578, #9a84a0). NEVER use any orange or yellow.

LAYOUT & OUTPUT: Wide 16:9 horizontal pose sheet with 3 poses side by side, equal spacing, same scale, same ground baseline, left to right:
1) Idle: scuttling slowly right with the lid slightly cracked open.
2) Attack telegraph: lid cracked wide open and shaking, pale legs braced low.
3) Attack active: charging fast and low to the right, lid snapped shut, legs in rapid running stride.
Background MUST be perfectly flat solid pure green (#00FF00), no ground, no cast shadow, no gradient, no grid lines, no boxes, no text, no watermark. Generous green margin around all 3 poses.
```

### 1.4 Censer Bearer → `02_enemies/censer_bearer_sheet_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading); this is a different, hostile character.

STYLE & VIEW: Hand-painted 2D gothic metroidvania game art ("Vespergrave", woodcut by candlelight). Strict orthographic side view, ALL 3 poses facing RIGHT, no perspective, no 3/4 view, lit softly from above-front. NOT pixel art, NOT 3D render, NOT glossy.

CHARACTER: "Censer Bearer", a lanky stooped figure in a ragged near-black dark robe (#1a1726, #27243a, #3e4657) with a tall pointed shadowed hood and long thin arms, holding a long chain with a swinging tarnished bronze censer (thurible, #3d3020, #6e5634, #a8844a) that leaks desaturated violet-grey smoke.

PALETTE RULE: CRITICAL — Hostile creature. The censer smoke AND burning coals MUST glow desaturated violet-grey (#4b3754, #6e5578, #9a84a0). NEVER use orange, yellow, or red fire/coals.

LAYOUT & OUTPUT: Wide 16:9 horizontal pose sheet with 3 poses side by side, equal spacing, same scale, same ground baseline, left to right:
1) Idle: stooped and swaying gently, holding the hanging censer by its chain.
2) Attack telegraph: swinging the bronze censer high in a wide arc overhead.
3) Attack active: long arm thrown forward swinging the censer forward and releasing a burning desaturated violet-grey glowing coal in an arc.
Background MUST be perfectly flat solid pure green (#00FF00), no ground, no cast shadow, no gradient, no grid lines, no boxes, no text, no watermark. Generous green margin around all 3 poses.
```

### 1.5 Gloam Rat → `02_enemies/gloam_rat_sheet_v1.png`
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading); this is a different, hostile character.

STYLE & VIEW: Hand-painted 2D gothic metroidvania game art ("Vespergrave", woodcut by candlelight). Strict orthographic side view, ALL 3 poses facing RIGHT, no perspective, no 3/4 view, lit softly from above-front. NOT pixel art, NOT 3D render, NOT glossy.

CHARACTER: "Gloam Rat", a small sleazy rat made of melted dirty wax and dark soot (#6b5a4a, #a38d72, #27243a, #1a1726), sleek low body, thin tail, pale desaturated violet-grey glowing eyes (#9a84a0), thin wisps of violet-grey smoke rising from its eroded back.

PALETTE RULE: Hostile creature — ANY eye glow or smoke MUST be desaturated violet-grey Gloam. NEVER use orange or yellow.

LAYOUT & OUTPUT: Wide 16:9 horizontal pose sheet with 3 poses side by side, equal spacing, same scale, same ground baseline, left to right:
1) Idle: crouched low, sniffing forward.
2) Attack telegraph: coiled tight in a low crouch ready to spring.
3) Attack active: sprinting leap forward horizontally with jaws open.
Background MUST be perfectly flat solid pure green (#00FF00), no ground, no cast shadow, no gradient, no grid lines, no boxes, no text, no watermark. Generous green margin around all 3 poses.
```

*(Tùy chọn — nếu muốn gen lại bản sạch hơn cho 2 quái đã có `v1`)*:
- **Gutterling v2:** Đính kèm [gutterling_sheet_v1.png](02_enemies/gutterling_sheet_v1.png) và nhắn: `Edit this sprite sheet: keep the exact same style, palette, and pose 1 crawling wax-stump shape, but change poses 2 and 3 so the creature stays a low crawling melted candle stump with stubby melted wax drip-legs instead of standing human-like legs and arms. Keep two tiny hollow dark eyes on all 3 poses and keep the flat #00FF00 green background.`
- **Lychgate Guard v2:** Đính kèm [lychgate_guard_sheet_v1.png](02_enemies/lychgate_guard_sheet_v1.png) và nhắn: `Edit this sprite sheet: keep the exact same woodcut style and armour, but make these fixes across all 3 poses: (1) remove all soft violet halo/fog bleeding onto the #00FF00 green background so edges are crisp ink outlines; (2) change the helmet visor to a single narrow vertical slit with faint violet glow inside; (3) make the tower shield a clean flat-topped rectangle; (4) remove the extra hook on the butt end of the halberd in pose 2; (5) add slightly more top/bottom green margin.`

---

## Phần 2 — 3 Boss (`03_bosses/`, mỗi boss 1 chat, 3 lượt nối tiếp)

> **Mẹo AI Studio để 3 pose của 1 boss giống hệt nhau:**
> - Mở **1 chat cho mỗi boss**, chọn **Aspect Ratio `1:1`**.
> - **Lượt 1:** Đính kèm ảnh **Taper anchor** + dán prompt `idle`. Chọn/lưu bản đẹp nhất.
> - **Lượt 2 (trong cùng chat):** Nếu AI Studio tự nhớ ảnh vừa tạo thì chỉ cần dán prompt `telegraph` (chắc ăn hơn thì đính kèm thêm chính ảnh `idle` vừa tải về) + chọn `1:1`.
> - **Lượt 3 (trong cùng chat):** Dán prompt `attack` + chọn `1:1`.

### 2.1 Boss 1: Lychgate Sentinel

**Lượt 1 (`03_bosses/sentinel_idle_v1.png`) — Đính kèm Taper anchor:**
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading); this is a different, massive hostile boss character.

STYLE & VIEW: Hand-painted 2D gothic metroidvania boss art ("Vespergrave", woodcut by candlelight). Strict orthographic side view, facing RIGHT, no perspective, no 3/4 view, lit softly from above-front. NOT pixel art, NOT 3D render, NOT glossy.

CHARACTER: "Lychgate Sentinel", a huge stone-and-iron knight statue guarding a cemetery gate. Tall lancet-arched armour, heavy pauldrons, weathered cold blue-grey stone (#3e4657, #545e6f, #8c96a3, #b0b7bd) with patches of moss (#4a5a3a) and rusted dark iron (#1a1726, #3d3020, #6e5634). Instead of a helmet, its head is a dead black iron lantern (unlit, cold, cracked glass). It carries a huge mace shaped like a heavy hanging iron lantern on a chain-handle.
POSE (Idle): Standing heavy and imposing, mace resting downward on the ground beside him.

OUTPUT: Square 1:1 image, boss centred filling about 80% of the image height with generous empty margin on all sides. Perfectly flat solid pure green background (#00FF00), no ground, no cast shadow, no gradient, no text, no watermark. Never use orange or yellow.
```

**Lượt 2 (`03_bosses/sentinel_telegraph_v1.png`) — Cùng chat (đính kèm `sentinel_idle` vừa tạo nếu cần):**
```text
Keep the exact same Lychgate Sentinel boss character, proportions, armour details, stone/iron colours, and woodcut ink style from the previous image. Only change the pose, keeping strict orthographic side view facing RIGHT.

POSE (Attack Telegraph): Both arms raising the huge lantern-mace high overhead, heavy armoured body leaning backward in windup anticipation. The lantern head remains cold/cracked with faint desaturated violet-grey Gloam (#6e5578, #9a84a0) stirring inside. Never use orange or yellow.

OUTPUT: Square 1:1 image, same character scale and ground baseline, centred with generous margin on all sides, flat solid pure green background (#00FF00), no ground, no shadow, no text.
```

**Lượt 3 (`03_bosses/sentinel_attack_v1.png`) — Cùng chat:**
```text
Keep the exact same Lychgate Sentinel boss character, proportions, armour details, and woodcut ink style from the previous images. Only change the pose, keeping strict orthographic side view facing RIGHT.

POSE (Attack Active): Huge lantern-mace slammed forcefully downward in front of him, body lunging forward with heavy weight. Both his iron lantern head and the lantern-mace now blaze inside with desaturated violet-grey Gloam fire (#4b3754, #6e5578, #9a84a0) — strictly violet-grey, NEVER orange or yellow.

OUTPUT: Square 1:1 image, same character scale and ground baseline, centred with generous margin on all sides, flat solid pure green background (#00FF00), no ground slabs, no cast shadow, no text.
```

---

### 2.2 Boss 2: The Snuffer

**Lượt 1 (`03_bosses/snuffer_idle_v1.png`) — Đính kèm Taper anchor:**
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading); this is a different, hostile boss character.

STYLE & VIEW: Hand-painted 2D gothic metroidvania boss art ("Vespergrave", woodcut by candlelight). Strict orthographic side view, facing RIGHT, no perspective, no 3/4 view, lit softly from above-front. NOT pixel art, NOT 3D render, NOT glossy.

CHARACTER: "The Snuffer", a fast, lean, predatory duelist in a long near-black storm coat (#0d0b14, #1a1726, #27243a) with a high collar, face hidden in shadow under a tall cone-shaped hat. He wields a long-handled candle snuffer (a long dark bronze/iron pole ending in a bell-shaped metal cone cap, #3d3020, #6e5634, #a8844a) as a polearm. IMPORTANT READABILITY: give the dark coat and hat crisp subtle lighter cold blue-grey rim highlights along the edges (#6d7889, #8c96a3) so silhouettes read clearly against dark scenes.
POSE (Idle): Relaxed upright duelist stance, long candle-snuffer polearm held diagonally across his body.

OUTPUT: Square 1:1 image, boss centred filling about 80% of the image height with generous empty margin on all sides. Perfectly flat solid pure green background (#00FF00), no ground, no cast shadow, no gradient, no text, no watermark. Never use orange or yellow.
```

**Lượt 2 (`03_bosses/snuffer_telegraph_v1.png`) — Cùng chat:**
```text
Keep the exact same The Snuffer boss character, lean proportions, tall cone hat, dark storm coat with cold blue-grey rim highlights, and long bell-capped candle snuffer polearm from the previous image. Strict orthographic side view facing RIGHT.

POSE (Attack Telegraph / Parry Stance): Coiled defensive-aggressive parry stance, long candle-snuffer polearm held nearly vertically across his body in front of him, subtle desaturated violet-grey Gloam glint (#9a84a0) on the metal cone cap. Never use orange or yellow.

OUTPUT: Square 1:1 image, same character scale and ground baseline, centred with generous margin on all sides, flat solid pure green background (#00FF00), no ground, no cast shadow, no text.
```

**Lượt 3 (`03_bosses/snuffer_attack_v1.png`) — Cùng chat:**
```text
Keep the exact same The Snuffer boss character, lean proportions, tall cone hat, dark storm coat with cold blue-grey rim highlights, and long bell-capped candle snuffer polearm from the previous images. Strict orthographic side view facing RIGHT.

POSE (Attack Active): Agile forward lunge, storm coat billowing back, both hands thrusting the long candle-snuffer polearm horizontally forward with the metal cone cap leading to snuff out his target. Never use orange or yellow.

OUTPUT: Square 1:1 image, same character scale and ground baseline, centred with generous margin on all sides, flat solid pure green background (#00FF00), no ground, no cast shadow, no text.
```

---

### 2.3 Boss 3: The Gravewarden

**Lượt 1 (`03_bosses/gravewarden_idle_v1.png`) — Đính kèm Taper anchor:**
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading); this is a different, massive hostile boss character.

STYLE & VIEW: Hand-painted 2D gothic metroidvania boss art ("Vespergrave", woodcut by candlelight). Strict orthographic side view, facing RIGHT, no perspective, no 3/4 view, lit softly from above-front. NOT pixel art, NOT 3D render, NOT glossy.

CHARACTER: "The Gravewarden", a giant gravedigger, hunched and enormous, wearing a heavy mud-stained dark coat (#27243a, #3e4657, #6b5a4a, #3d3020) and a wide-brimmed hat, carrying a huge heavy iron gravedigger's shovel (#545e6f, #8c96a3). A storm lantern hangs from his belt, its glass glowing with trapped desaturated violet-grey Gloam light (#4b3754, #6e5578, #9a84a0). CRITICAL: lantern light MUST be violet-grey Gloam, NEVER orange or yellow. Wet, muddy, rain-soaked texture.
POSE (Idle): Enormous hunched silhouette leaning heavily on the huge upright shovel beside him.

OUTPUT: Square 1:1 image, boss centred filling about 80% of the image height with generous empty margin on all sides. Perfectly flat solid pure green background (#00FF00), no ground, no cast shadow, no gradient, no text, no watermark.
```

**Lượt 2 (`03_bosses/gravewarden_telegraph_v1.png`) — Cùng chat:**
```text
Keep the exact same The Gravewarden boss character, enormous hunched proportions, wide-brimmed hat, muddy long coat, belt lantern glowing desaturated violet-grey (never orange/yellow), and huge shovel from the previous image. Strict orthographic side view facing RIGHT.

POSE (Attack Telegraph): Huge shovel swung far back behind him with both hands in a heavy windup, a few dark mud droplets flinging off the blade.

OUTPUT: Square 1:1 image, same character scale and ground baseline, centred with generous margin on all sides, flat solid pure green background (#00FF00), no ground, no cast shadow, no text.
```

**Lượt 3 (`03_bosses/gravewarden_attack_v1.png`) — Cùng chat:**
```text
Keep the exact same The Gravewarden boss character, enormous hunched proportions, wide-brimmed hat, muddy long coat, belt lantern glowing desaturated violet-grey (never orange/yellow), and huge shovel from the previous images. Strict orthographic side view facing RIGHT.

POSE (Attack Active): Wide, devastating horizontal sweep of the huge shovel forward in front of him, massive body twisted forward into the swing.

OUTPUT: Square 1:1 image, same character scale and ground baseline, centred with generous margin on all sides, flat solid pure green background (#00FF00), no ground, no cast shadow, no text.
```

---

## Phần 3 — Bộ UI Gothic (`04_ui_vfx/`)

> **Thiết lập:** Mở **1 chat UI chung** (để đồng bộ chất đồng/khắc gỗ), đính kèm **Taper anchor** ở lượt 1.
> - 4 món đầu chọn **Aspect Ratio `1:1`**, nền xanh `#00FF00`.
> - Món thứ 5 (`ui_title_logo_bg`) chọn **Aspect Ratio `16:9`**, **KHÔNG** dùng nền xanh.

### 3.1 Bình lửa HUD → `04_ui_vfx/ui_flame_vessel_v1.png` (`1:1`)
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching, hand-painted woodcut gothic game art); this is a UI HUD icon.

SUBJECT: A crystal bell-shaped glass vessel with an ornate tarnished dark-bronze rim (#3d3020, #6e5634, #a8844a) and small hanging bronze chains. The glass interior MUST be completely empty and dark/translucent-grey (NO flame, NO orange glow inside — the flame will be drawn separately by code). Subtle engraved hatching lines, gothic and elegant.
VIEW & OUTPUT: Strict front orthographic view, centred in a 1:1 square image with generous margin, perfectly flat solid pure green background (#00FF00), no text, no watermark.
```

### 3.2 Thanh đoạn máu sáp → `04_ui_vfx/ui_wax_segments_v1.png` (`1:1` hoặc `16:9` đều được, giữ tỷ lệ ngang rộng)
```text
Use the exact same hand-painted woodcut gothic UI art style and dark ink line weight.

SUBJECT: A horizontal row of 5 small ivory wax candle-stub segments (#d4c3a3, #f2ead6) sitting inside an ornate dark-bronze frame (#3d3020, #6e5634, #a8844a) with pointed gothic lancet-arch ends. Show 4 wax segments filled and the rightmost 1 segment empty/hollow dark recess. No flame, no orange glow.
VIEW & OUTPUT: Strict front orthographic view, horizontally centred, perfectly flat solid pure green background (#00FF00), no text, no watermark.
```

### 3.3 Khung bảng UI → `04_ui_vfx/ui_panel_frame_v1.png` (`1:1`)
```text
Use the exact same hand-painted woodcut gothic UI art style and dark ink line weight.

SUBJECT: An ornate gothic UI dialogue/menu panel frame. Thin elegant tarnished bronze border (#3d3020, #6e5634, #a8844a) with a subtle pointed lancet-arch top accent, small bell ornaments at the corners, and delicate engraved line work. The interior of the panel MUST be completely empty, filled only with flat plain aged parchment/wax colour (#d4c3a3) — no text, no icons, no illustrations inside.
VIEW & OUTPUT: Strict symmetrical front view, centred in a 1:1 square image with generous margin, perfectly flat solid pure green background (#00FF00) OUTSIDE the frame only (keep the interior flat parchment #d4c3a3, NOT green).
```

### 3.4 Hoa văn góc UI → `04_ui_vfx/ui_corner_ornament_v1.png` (`1:1`)
```text
Use the exact same hand-painted woodcut gothic UI art style and dark ink line weight.

SUBJECT: A single isolated tarnished bronze gothic corner ornament (#3d3020, #6e5634, #a8844a) featuring a stylized dead-vine curl and tiny bell motif, designed for top-left corner framing (90-degree L-shaped bracket silhouette). No real-world religious symbols.
VIEW & OUTPUT: Strict front view, centred in a 1:1 square image with generous margin, perfectly flat solid pure green background (#00FF00), no text, no watermark.
```

### 3.5 Nền màn hình Title → `04_ui_vfx/ui_title_logo_bg_v1.png` (`16:9`, **KHÔNG nền xanh**)
```text
Use the exact same hand-painted woodcut gothic art style ("Vespergrave", Gustave Dore engraving meets candlelight, NOT pixel art, NOT 3D render).

SUBJECT: A wide dark atmospheric title-screen backdrop: a lone gothic lychgate stone cemetery gate in a foggy night graveyard, silhouettes of crooked yew trees and leaning tombstones, cold blue-grey stone and deep near-black night (#0d0b14, #1a1726, #3e4657, #545e6f, #8c96a3), subtle engraved horizontal woodcut hatching in deep shadows. One tiny, lonely warm orange candle flame (#f08a2c, #ffc857) flickers on a small pricket beside the gate, casting faint warm light on the wet stone.
LAYOUT & OUTPUT: Wide 16:9 composition, leave calm darker empty sky/space in the upper-left or upper-centre for title typography. NO green background, NO characters, NO text, NO logo, NO watermark, NO UI.
```

---

## Phần 4 — Nền Môi trường R0 & R1 (`05_environment/`, mỗi vùng 1 chat)

> **Thiết lập:** Chọn **Aspect Ratio `16:9`** cho cả 6 ảnh.
> - **Mẹo nối liền (seamless horizontal):** Trong cả 6 ảnh yêu cầu chiều ngang lặp mượt không có cột/cây bị cắt cụt ở sát mép trái/phải.
> - Lớp `far` = cảnh trời đầy đủ (**không** nền xanh); lớp `mid` và `near` = nền xanh `#00FF00` để tách lớp parallax đè lên trên.

### 4.1 Vùng R0 — Lychgate (Cổng Nghĩa Trang, 1 chat 3 lượt)

**Lượt 1 (`05_environment/r0_bg_far_v1.png`) — Đính kèm Taper anchor:**
```text
Use the attached image ONLY as a style reference (hand-painted woodcut gothic art, subtle Gustave Dore horizontal hatching in deep shadows, NOT pixel art, NOT 3D render).

SUBJECT: 2D metroidvania far-background parallax layer for "R0 Lychgate" (cemetery outskirts at dusk/night). Overcast gloomy twilight blue-grey sky (#0d0b14, #1a1726, #27243a, #3e4657), distant rolling hills, silhouettes of old yew trees (#4a5a3a muted dark moss-grey) and a small distant gothic chapel roof spire on the horizon. Low contrast, atmospheric depth, no outlines, no characters, no warm orange light.
VIEW & OUTPUT: Strict side-view 2D game background, wide 16:9, designed to tile seamlessly left-to-right horizontally. Full sky and distant terrain (NO green background), no text, no watermark.
```

**Lượt 2 (`05_environment/r0_bg_mid_v1.png`) — Cùng chat:**
```text
Keep the exact same woodcut gothic painting style and muted cold blue-grey + dark moss palette for "R0 Lychgate", matching the horizon height of the previous image.

SUBJECT: 2D metroidvania mid-ground parallax layer: two weathered timber-and-stone lychgate arches with wooden shingle roofs connected by a mossy stone cemetery wall (#3e4657, #545e6f, #4a5a3a) and wrought-iron railings (#1a1726). Strict orthographic side view, wide 16:9, seamlessly repeating left-to-right horizontally (nothing cut awkwardly at left/right edges).
OUTPUT: Place ONLY the mid-ground structures along the lower two-thirds of the 16:9 frame; the empty sky/gaps above and between railings MUST be perfectly flat solid pure green (#00FF00) for chroma-key layering. No characters, no ground shadow, no text.
```

**Lượt 3 (`05_environment/r0_bg_near_v1.png`) — Cùng chat:**
```text
Keep the exact same woodcut gothic painting style and muted cold blue-grey + dark moss palette for "R0 Lychgate".

SUBJECT: 2D metroidvania near-foreground parallax silhouette layer: sparse weathered leaning headstones, dead grass tufts, and a wooden fence post along the very bottom third of the 16:9 frame, cold dark blue-grey (#1a1726, #27243a, #3e4657). Strict orthographic side view, wide 16:9, seamlessly repeating left-to-right.
OUTPUT: Perfectly flat solid pure green background (#00FF00) everywhere above and between the sparse bottom elements (do NOT paint soft translucent fog over the green — keep sharp edges for clean chroma-key). No characters, no text.
```

### 4.2 Vùng R1 — Weeping Necropolis (Nghĩa Địa Mưa Rơi, 1 chat 3 lượt)

**Lượt 1 (`05_environment/r1_bg_far_v1.png`) — Đính kèm Taper anchor:**
```text
Use the attached image ONLY as a style reference (hand-painted woodcut gothic art, subtle Gustave Dore horizontal hatching in deep shadows, NOT pixel art, NOT 3D render).

SUBJECT: 2D metroidvania far-background parallax layer for "R1 Weeping Necropolis". Dark cold night sky (#0d0b14, #1a1726, #27243a) with a pale cold crescent moon (#b0b7bd) high in the sky, and a distant jagged gothic skyline of pointed-arch mausoleum roofs and tall spires in low-contrast cold blue-grey (#3e4657, #545e6f). Subtle woodcut hatching in deep shadows. No characters, no warm orange light, no purple neon.
VIEW & OUTPUT: Strict side-view 2D game background, wide 16:9, designed to tile seamlessly left-to-right horizontally. Full night sky (NO green background), no text, no watermark.
```

**Lượt 2 (`05_environment/r1_bg_mid_v1.png`) — Cùng chat:**
```text
Keep the exact same woodcut gothic painting style and cold blue-grey stone palette for "R1 Weeping Necropolis".

SUBJECT: 2D metroidvania mid-ground parallax layer: an arcade of tall gothic pointed lancet arches (colonnade with wrought-iron bars) and two shrouded weeping mourner statues perched on a weathered cemetery wall (#3e4657, #545e6f, #6d7889) with subtle engraved horizontal hatching in the arch recesses. Strict orthographic side view, wide 16:9, seamlessly repeating left-to-right.
OUTPUT: The sky and open arch interiors MUST be perfectly flat solid pure green (#00FF00) for chroma-key layering over the far sky. No characters, no rain streaks, no text.
```

**Lượt 3 (`05_environment/r1_bg_near_v1.png`) — Cùng chat:**
```text
Keep the exact same woodcut gothic painting style and cold blue-grey stone palette for "R1 Weeping Necropolis".

SUBJECT: 2D metroidvania near-foreground parallax silhouette layer: a tall gothic wrought-iron cemetery fence with spear tips, tilted weathered gravestones, and a crooked bare dead cypress silhouette along the bottom/sides (#1a1726, #27243a, #3e4657). Strict orthographic side view, wide 16:9, seamlessly repeating left-to-right with open space in the middle.
OUTPUT: Perfectly flat solid pure green background (#00FF00) everywhere behind and between the iron bars and stones. Crisp edges, no translucent fog, no rain, no characters, no text.
```

---

## Câu sửa nhanh khi AI Studio gen lệch (copy dán thẳng vào cùng chat)

- **Lỡ vẽ lửa/mắt màu cam hoặc vàng trên quái/boss:**
  `Fix: remove ALL warm orange, yellow, or red colours/glows completely. Replace them with desaturated cold violet-grey Gloam (#6e5578, #9a84a0). Keep everything else identical.`
- **Bị góc 3/4 hoặc quay nhầm sang trái:**
  `Fix: make it a strict flat 2D orthographic side view facing RIGHT (profile view), keeping the exact same character design, woodcut style, and flat #00FF00 green background.`
- **Nền xanh bị loang gradient hoặc có bóng đổ dưới chân:**
  `Fix: remove all ground shadows, floor planes, fog, and gradients. The entire background must be a uniform flat solid chroma-key green (#00FF00).`
- **Tỉ lệ nhân vật các pose bị to/nhỏ khác nhau:**
  `Keep the exact same character height, head size, and ground baseline as the attached reference image; only change the pose.`


---

# Phần 3 — Đợt bổ sung sau G3 (D-072)

> Làm theo thứ tự ưu tiên **3.1 → 3.2 → 3.3**. Cách thao tác giống các phần trên: **1 chat riêng cho mỗi mục**, đính kèm ảnh tham chiếu ghi ở từng mục, nền xanh phẳng `#00FF00`, lưu vào đúng thư mục với tên file gợi ý (đuôi `_v1`). Xong nhắn mình "đã bỏ ảnh <tên>" — importer đã sẵn cấu hình, chỉ cần thêm vào `hd_art.json`.

## 3.1 Snuffer — pose thế thủ mới (thay `snuffer_telegraph_v1.jpg`)

Vấn đề: pose telegraph hiện gần như trùng idle nên người chơi không biết lúc nào Snuffer đỡ đòn. **Đính kèm `03_bosses/snuffer_idle_v1.jpg`** (để giữ đúng nhân vật), Aspect Ratio `1:1`.
Lưu: `art-inbox/03_bosses/snuffer_parry_v1.png`

```text
Keep the exact same "Snuffer" boss character from the attached image: same tall cone-shaped witch-hat, same very dark storm coat with high collar, same bronze bell-shaped snuffer cap, same woodcut ink style, same proportions, same size on canvas. Strict orthographic side view, facing RIGHT. Only change the pose.

POSE (Parry stance, must read instantly as a DEFENSIVE guard and look clearly different from the idle pose): feet planted wide and low, knees bent, torso squared and leaning slightly forward, BOTH hands gripping the long pole of the snuffer held perfectly VERTICAL right in front of the body like a staff-shield, the bronze bell cap pointing straight UP above his head height, the pole's lower end almost touching the ground. Coat hem flaring outward as if braced. Calm, patient, predatory.

PALETTE RULE: hostile boss, no orange or yellow anywhere. Keep the faint lighter rim along the coat edges for readability.

OUTPUT: Square 1:1 image, boss centred filling about 80% of the image height with generous empty margin on all sides. Perfectly flat solid pure green background (#00FF00), no ground, no cast shadow, no gradient, no text, no watermark.
```

## 3.2 Taper — 10 pose bổ sung (1 sheet, 5×2)

Mục đích: chạy đủ 4 pose, bám tường, lượn, niệm phép, chém lên/xuống, ngã quỵ + chảy thành vũng sáp, quỳ nghỉ ở Altar. **Đính kèm 2 ảnh:** `00_style_anchor/3d0fb387-…jpg` và `01_taper/cf7c2e83-…jpg` (sheet 10 pose đã duyệt), Aspect Ratio `16:9`.
Lưu: `art-inbox/01_taper/taper_sheet2_v1.png`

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

*(Nếu Gemini làm sai tỉ lệ ở sheet: gen từng pose riêng 1:1 với câu mở đầu "Match the attached reference exactly… Only change the pose." như PROMPTS §2.)*

## 3.3 Tileset HD cho R0 và R1

Gemini hay vẽ sai mép tile ghép, nên **không xin atlas hoàn chỉnh**. Xin các mảnh rời, tool sẽ tự ghép 16 ô (mặt trên ×4, cạnh trái/phải, đáy, ruột) bằng code. Mỗi vùng 5 ảnh; **đính kèm `00_style_anchor/…jpg`** làm style reference. Mỗi ảnh một chat (hoặc 5 ảnh liên tiếp trong 1 chat/vùng). Thư mục mới: `art-inbox/06_tiles/`. Thay `{REGION}` bằng đoạn mô tả bên dưới:

- **R0 — Lychgate (nghĩa trang ngoài cổng):** weathered warm-grey stone mixed with dark packed earth and patches of muted green moss (#4a5a3a), old mortar, hairline cracks, lit softly from above.
- **R1 — Weeping Necropolis:** cold blue-grey carved stone (#3e4657, #545e6f, #8c96a3), fine engraved lines, faint lichen, damp dark seams, lit softly from above.

**Phần chung (dán đầu mỗi prompt):**
```text
Use the attached image ONLY as a style reference (bold dark ink outline, subtle Gustave Dore horizontal hatching in deep shadows, soft painterly woodcut shading). Hand-painted 2D gothic metroidvania environment tile art ("Vespergrave"), flat front-on orthographic view, NO perspective, NO 3D, NOT pixel art. Material: {REGION}. Lit softly from above. No fire, no orange or yellow light, no text, no watermark.
```

| File lưu (`06_tiles/`) | Aspect | Prompt (dán sau phần chung) |
|---|---|---|
| `{r0\|r1}_stone_fill_v1.png` | `1:1` | `A perfectly SEAMLESS TILEABLE square texture of a stone wall interior: irregular carved stone blocks about 1/4 of the image wide with dark mortar seams. The left edge must continue exactly into the right edge and the top edge exactly into the bottom edge (no vignette, no border, no highlights toward the edges). Fills the entire square edge to edge, no green background.` |
| `{r0\|r1}_stone_top_v1.png` | `16:9` | `A single horizontal strip of the TOP SURFACE of a stone ledge, centred on a flat pure green (#00FF00) background: a thin bright worn walkable lip with a few moss tufts or small grass blades along the top edge, and below it the first 25% of stone block texture fading into transparent-looking green (the strip ends in a straight horizontal line at the bottom). The strip is perfectly horizontal, spans nearly the full image width, and its left and right ends are cut cleanly vertical and match each other so it can repeat sideways. No ground shadow.` |
| `{r0\|r1}_stone_side_v1.png` | `9:16` | `A single VERTICAL strip of the SIDE EDGE of a stone wall (the face where the wall ends), centred on flat pure green (#00FF00): chipped, rounded outer edge of stone blocks with a dark ink outline on the outer side and stone texture on the inner side; perfectly vertical, its top and bottom ends cut cleanly horizontal and matching so it can repeat downward.` |
| `{r0\|r1}_oneway_v1.png` | `16:9` | `A single horizontal one-way PLATFORM plank strip, centred on flat pure green (#00FF00): a thin weathered wooden plank (R0) or thin carved stone slab with iron brackets (R1), about 1/6 of the image height thick, with two small iron brackets underneath. Perfectly horizontal, cleanly cut vertical ends that repeat sideways. Nothing under it.` |
| `{r0\|r1}_spikes_v1.png` | `16:9` | `A single horizontal row of rusted iron GRAVE SPIKES / railing spears pointing up, evenly spaced, standing on a thin dark base bar, centred on flat pure green (#00FF00); perfectly horizontal, repeating pattern with cleanly cut vertical ends so it tiles sideways.` |

Chỉ cần làm **R1 trước** (vùng chơi chính), R0 sau nếu R1 ổn. Mái che (shelter) và nước dùng lại từ ảnh nền, không cần gen.


---

# ĐỢT 2 (đã giao + đã import 2026-12-04: Snuffer parry, Taper sheet 2, tileset HD R0/R1)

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


---

# ĐỢT 3 (E1–E5: chạy 8 frame, vật thể tương tác, vật phẩm, NPC, đạn — đã giao + import 2026-12-04, D-092/D-093)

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



---

# ĐỢT 4 (E6 Pricket + Sigil, E7 Taper Remelt + Look down — đã giao + import 2026-12-04, D-095)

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

