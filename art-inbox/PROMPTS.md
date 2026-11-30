# PROMPTS — Gemini (Nano Banana / image generation)

Cách dùng: dán **§0 STYLE PREAMBLE** trước, rồi dán prompt của asset. Từ ảnh thứ hai trong cùng chat, đính kèm ảnh anchor đã duyệt.
Mọi prompt viết bằng tiếng Anh (Gemini hiểu tốt hơn); phần giải thích bằng tiếng Việt chỉ để bạn đọc.

---

## §0 STYLE PREAMBLE (dán đầu mọi chat)

```
You are creating production art for a 2D gothic metroidvania called "Vespergrave". Visual idea: "woodcut by candlelight".
STYLE: hand-painted 2D game character art with a bold, clean silhouette and a confident dark ink outline; large simple dark shapes; subtle engraved horizontal hatching lines inside the deepest shadows (like a Gustave Dore engraving); soft painterly shading, NOT pixel art, NOT 3D render, NOT glossy.
PALETTE: cold blue-grey stone (#545e6f to #b0b7bd), ivory wax (#d4c3a3, #f2ead6), near-black night (#0d0b14, #1a1726). Warm orange candle light (#f08a2c, #ffc857) is the ONLY saturated warm colour and belongs ONLY to friendly things. Hostile things use desaturated violet-grey "Gloam" (#4b3754, #6e5578, #9a84a0) and never any orange or yellow. Rare accent: dark rose (#8e2c3a).
SHAPE LANGUAGE: friendly things are soft and teardrop-like (melting wax); hostile "order" things are tall, pointed, lancet-arch shapes; Gloam-corrupted things look eroded, ragged, with smoke streaming upward.
VIEW: strict orthographic side view, character facing RIGHT, no perspective, no 3/4 view, lit softly from above-front.
OUTPUT: character on a perfectly flat solid pure green background (#00FF00), no ground, no cast shadow, no gradient, no scenery, no text, no watermark, no UI, no border. Square 1:1 image, character centred with generous empty margin on all sides.
AVOID: neon colours, glossy plastic look, generic skull spam, real-world religious symbols, gore, anime style, photoreal, extra limbs, messy background.
```

---

## §1 Taper — STYLE ANCHOR (làm đầu tiên → `00_style_anchor/taper_anchor_v1.png`)

Taper = cây nến mảnh nhỏ màu trắng ngà, khoác áo choàng liệm rách, cầm gai sắt chân nến (Pricket). Ngọn lửa là "khuôn mặt" nhưng ta vẽ **không lửa** (lửa là lớp động).

```
[paste §0 first]
Character: "Taper", a small living taper candle, the hero. Body is a slender ivory-wax candle about 3 heads tall, slightly asymmetric teardrop shape with a few frozen wax drips running down the sides. On top is an unlit dark wick (NO flame, NO glow). He wears a tattered pale burial-shroud cloak hanging from the shoulders, ragged hem, slightly blown backwards. Two small stubby wax arms; he holds a short iron pricket (a spiked candle-holder spike, like a short sword/spear, about the length of his body) in his right hand, pointing forward. Keep the face minimal: only two small dark dot eyes on the wax just below the wick. Calm, brave, fragile mood.
Pose: neutral idle stance, standing, slight weight shift, pricket held low and forward, facing right.
Silhouette must read clearly as a tiny candle with a cloak at a glance, even at 90 pixels tall.
```
Kiểm tra khi duyệt: đọc ra "cây nến + áo choàng + gai sắt" ở kích thước nhỏ; không có lửa; không cam trong áo/tay; nền xanh phẳng.

---

## §2 Taper — bộ pose → `01_taper/`

Gửi trong **cùng chat** với anchor, đính kèm anchor, mở đầu bằng:
`Match the attached reference exactly: same character, same proportions, same line weight, same palette, same size on canvas. Only change the pose.`

Tạo từng pose một (ổn định hơn sheet). Tên file: `taper_<pose>_v1.png`.

| File | Pose prompt (thêm vào sau câu mở đầu) |
|---|---|
| `taper_run_contact` | Running, mid-stride contact pose: front leg reaching, back leg extended, body leaning forward 15 degrees, cloak streaming behind, pricket held forward. |
| `taper_run_passing` | Running, passing pose: one foot under the body, other foot lifted high behind, body slightly lower, cloak flowing back. |
| `taper_jump_up` | Jumping upwards, legs tucked slightly, arms raised, cloak pulled downward below him, stretched vertical pose. |
| `taper_fall` | Falling, legs dangling, cloak flapping upward above him, pricket pointing down-forward. |
| `taper_slash_windup` | Slash anticipation: body coiled back, pricket pulled behind his head, weight on the back leg, cloak pulled forward. |
| `taper_slash_active` | Slash active frame: lunging forward, pricket fully extended horizontally forward, front leg bent, body stretched, cloak trailing far behind. |
| `taper_slash_follow` | Slash follow-through: pricket swung down-forward past the body, body leaning forward, off-balance, cloak catching up. |
| `taper_dash` | Dashing: body nearly horizontal and stretched, leaning far forward, feet trailing, cloak completely flat streaming backward like a flag, pricket forward. |
| `taper_hurt` | Hit reaction: recoiling backwards, body arched, head back, arms flung up, cloak thrown forward, pricket loosely held. |
| `taper_land` | Landing crouch: knees bent, body squashed low, cloak puffed outward, pricket low. |

Lưu ý: tất cả pose giữ **cùng kích thước nhân vật và cùng đường chân** trong khung để mình ghép animation. Nếu Gemini đổi tỉ lệ → yêu cầu "same size and same baseline as the reference".

---

## §3 Quái vertical slice → `02_enemies/`

Mỗi quái **1 chat riêng**: dán §0, rồi prompt dưới đây (đính kèm `taper_anchor_APPROVED` để khoá phong cách, thêm câu: `Use the attached image ONLY as a style reference (line weight, painting style, palette); this is a different, hostile character.`).
Mỗi prompt yêu cầu **pose sheet 3 ô** (idle / telegraph / attack) trên một ảnh; nếu Gemini làm sai tỉ lệ, đổi sang 3 ảnh riêng.
Hậu tố chung cho mọi quái:
```
Layout: a single wide image with 3 poses side by side, equal spacing, same scale, same ground baseline, left to right: (1) idle, (2) attack telegraph/anticipation, (3) attack active. All facing right. Hostile: any fire or glow is desaturated violet-grey Gloam, never orange or yellow.
```

| File | Prompt |
|---|---|
| `gutterling_sheet` | **Gutterling**: a small crawling creature made from a melted-down candle stump, slumped drooping wax body with drip-legs dragging a trail of wax, two tiny hollow eyes, a wilted dark wick on top with a small violet-grey Gloam flame flickering weakly. Soft rounded teardrop shape but eroded and sagging. Attack: lunges forward with a wax lump head-butt. |
| `gloam_crow_sheet` | **Gloam Crow**: a gaunt crow made of soot and violet-grey smoke, ragged feathers dissolving upward into smoke, sharp beak, glowing pale-violet eyes. Idle: wings folded, hovering. Telegraph: puffed-out feathers, wings half open, head low. Attack: wings swept back, diving diagonally downward with beak forward. |
| `pilgrim_sheet` | **Reliquary Pilgrim**: a hunched hooded figure in a long grey travel robe, hugging a large ornate wooden-and-bronze reliquary box in front of his chest as a shield (the box faces right). Face hidden in the hood, only a tiny violet-grey ember-eye. Tall lancet-shaped hood. Idle: walking slowly with the box. Telegraph: box raised and braced. Attack: box thrust forward in a shove. |
| `weeping_statue_sheet` | **Weeping Statue**: a stone graveyard mourner statue, veiled head bowed, hands covering the face, long robe, weathered grey stone with moss. Idle: perfectly still as an ordinary statue. Telegraph: cracks of violet-grey light spreading across the stone, hands starting to lower. Attack: arms swung forward in a heavy sweeping blow, face revealed as an empty weeping hollow with violet-grey smoke streaming from the eyes. |
| `coffin_crawler_sheet` | **Coffin Crawler**: a narrow wooden coffin with a slightly open lid, moving on many thin pale hand-like legs, violet-grey smoke leaking from the crack, a tiny cold eye glinting inside. Idle: scuttling slowly. Telegraph: lid cracked wide open and shaking, legs braced. Attack: charging forward low and fast, lid snapped shut, legs blurred. |
| `censer_bearer_sheet` | **Censer Bearer**: a lanky stooped figure in a ragged dark robe holding a long chain with a swinging bronze censer (thurible) that leaks violet-grey smoke instead of incense. Hood shadowed, long thin arms. Idle: swaying gently. Telegraph: swinging the censer in a wide circle overhead. Attack: arm thrown forward releasing a burning coal in an arc. Coals glow violet-grey, not orange. |
| `gloam_rat_sheet` | **Gloam Rat**: a small rat made of wax and soot, sleek, thin tail, pale violet-grey glowing eyes, smoke wisps rising from its back. Idle: crouched sniffing. Telegraph: low crouch, ready to spring. Attack: sprinting leap forward with mouth open. |
| `lychgate_guard_sheet` | **Lychgate Guard** (elite): a tall armoured gatekeeper, tall lancet-shaped helm with a narrow vertical slit, long rusted dark-iron armour, a big rectangular tower shield held forward in the left hand and a long halberd in the right. Authority and cold menace. A faint violet-grey Gloam glow leaks from the helm slit. Idle: standing guard behind the shield. Telegraph: halberd pulled back, shield lowered slightly. Attack: halberd thrust forward fully extended. |

---

## §4 Boss vertical slice → `03_bosses/`

Mỗi boss 1 chat. Dùng cùng cách đính kèm anchor làm style reference. Ảnh to hơn, **một pose mỗi ảnh** (3 ảnh/boss: `idle`, `telegraph`, `attack`). Thêm hậu tố: `Square 1:1 image, the boss fills about 80% of the image height. Any fire/glow is Gloam violet-grey, never orange.`

| File | Prompt |
|---|---|
| `sentinel_<pose>` | **Lychgate Sentinel**: a huge stone-and-iron knight statue guarding a cemetery gate, tall lancet-arched armour, heavy pauldrons, its head is a dead black iron lantern (unlit, cold, cracked glass) instead of a helmet, carrying a huge mace shaped like a hanging lantern on a chain-handle. Moss on the stone, rust on the iron. Poses: idle (standing, mace resting on the ground); telegraph (mace raised high overhead, body leaning back); attack (mace slammed down in front, ground cracking, lantern head blazing with violet-grey Gloam fire in phase 2 style). |
| `snuffer_<pose>` | **The Snuffer**: a fast, lean duelist in a long dark storm coat with a high collar, face hidden by a tall cone-shaped hat, wielding a long-handled candle snuffer (a long pole ending in a bell-shaped cone cap) as a polearm. Elegant, predatory, slightly menacing, as agile as the hero. Coat is very dark so give it a subtle lighter rim along the edges for readability. Poses: idle (relaxed, snuffer held diagonally); telegraph (parry stance, snuffer held vertically across the body); attack (cone cap thrust forward to snuff, body lunging). |
| `gravewarden_<pose>` | **The Gravewarden**: a giant gravedigger, hunched and enormous, wearing a heavy mud-stained long coat and a wide-brimmed hat, carrying a huge shovel; a storm lantern hangs from his belt, its glass glowing with trapped violet-grey Gloam light. Wet, muddy, dripping rain. Poses: idle (leaning on the shovel); telegraph (shovel swung back behind him, mud flying); attack (wide horizontal shovel sweep, body twisted). |

---

## §5 Đợt 2 (sau khi nhân vật được duyệt)

### UI — vì sao đơn điệu và cách làm phong phú
Trọng tâm: khung viền, họa tiết góc, bình lửa, dải máu sáp, nền menu. Mỗi ảnh một chat riêng, `04_ui_vfx/`, nền xanh phẳng `#00FF00`, đính kèm anchor làm style reference.

| File | Prompt |
|---|---|
| `ui_flame_vessel` | A crystal bell-shaped glass vessel with a bronze rim and small chains, the centre empty and dark (the flame will be drawn separately), faint engraved hatching, gothic and elegant, front view, flat green background. |
| `ui_wax_segments` | A horizontal row of 5 small ivory wax candle-stub segments inside an ornate dark-bronze frame with pointed-arch (lancet) ends, 4 filled and 1 empty, front view, flat green background. |
| `ui_panel_frame` | An ornate gothic UI panel frame (no content inside, interior left flat parchment colour #d4c3a3): bronze (#6e5634, #a8844a) border with lancet-arch top, small bell ornaments at the corners, engraved line work, thin and elegant, symmetrical, flat green background outside the frame. |
| `ui_corner_ornament` | A single bronze gothic corner ornament with vine and bell motif, to be used on the four corners of panels, flat green background. |
| `ui_title_logo_bg` | A dark title-screen backdrop: a lone candle-lit gate in a foggy cemetery at night, woodcut engraving style, cold blue-grey with one tiny warm orange light, wide 16:9, no text. (No green background needed.) |

### Môi trường (`05_environment/`) — làm sau khi chốt nhân vật
- Nền parallax R0 Lychgate / R1 Weeping Necropolis: 3 lớp (xa/giữa/gần), 16:9, không nhân vật, **không có nền xanh**, lớp gần/giữa nền xanh `#00FF00` để tách. Mình sẽ viết prompt riêng khi tới bước này để khớp lớp và tileset.
- Tileset: mình sẽ cung cấp lưới tham chiếu khi tới bước đó (tileset cần khớp mép, Gemini hay sai).

---

## Ghi chú cho agent khi nhận ảnh (không cần user đọc)
- Chroma key `#00FF00` → alpha nhị phân + erode 1 px để hết viền xanh; kiểm tra không còn pixel xanh.
- Chuẩn hoá: cắt theo bounding box chung của cả bộ pose, canh đường chân cố định, scale về mật độ **3 px/unit** (Taper cao ≈ 78 px).
- Ghi `game/assets/_prompts/<asset>.md` (model Gemini, prompt, ngày, người duyệt) và `game/assets/CREDITS.md` (AI-generated, khai báo Steam).
- Kiểm tra quy tắc màu lửa: quái/boss không có ramp F (cam/vàng); Taper/NPC không có ramp G.
