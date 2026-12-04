# AGENTS.md — Hướng dẫn cho AI agent tiếp quản

Bạn (Codex / Gemini / Claude / agent khác) đang tiếp tục một dự án **thiết kế + phát triển game metroidvania 2D soulslike-lite**. User giao tiếp bằng **tiếng Việt**.

## 1. Đọc gì trước
0. `WORKFLOW.md` §3–§4 — **giao thức mỗi phiên** và các Gate cần user duyệt (bắt buộc làm theo).
1. `README.md` — tổng quan + mục lục.
2. `session-log.md` — **phiên gần nhất** đang làm dở cái gì.
3. `10-open-questions.md` — câu hỏi nào đã được trả lời / còn mở.
4. `decision-log.md` — những gì đã CHỐT (không được tự ý đổi).
5. Các file 01–09 theo nhu cầu của task.

## 2. Quy tắc bắt buộc
- **Nguyên bản:** Game lấy cảm hứng *thể loại* (Hollow Knight, Dark Souls...). TUYỆT ĐỐI không dùng tên, nhân vật, cốt truyện, art, nhạc, layout level, hay tên kỹ năng của game có sẵn. Nếu một ý tưởng quá giống một game cụ thể, hãy đổi nó và ghi chú lý do.
- **Không tự đổi quyết định `[CHỐT]`.** Muốn đổi → hỏi user, rồi ghi vào `decision-log.md`.
- **Mọi quyết định mới** (dù nhỏ) → thêm entry vào `decision-log.md` (ID tăng dần `D-0xx`).
- **Cuối mỗi phiên** → append một entry vào `session-log.md`: ngày, agent/model, đã làm gì, file đã đổi, việc tiếp theo, blocker.
- **Số liệu tuning** (tốc độ, damage, thời gian...) lấy từ `03-core-mechanics.md`. Khi code, đặt trong file config/data (Resource `.tres` hoặc JSON), **không hardcode** trong logic.
- **Code bằng tiếng Anh**; text hiển thị cho người chơi đi qua string table (VN + EN). Map tên VN ↔ EN ở `glossary.md`; thêm thuật ngữ mới vào đó.
- Khi trả lời user: tiếng Việt, ngắn gọn, nói rõ cái gì là đề xuất và cái gì đã chốt.

## 3. Trạng thái hiện tại (cập nhật mỗi phiên)
- ⚠️ **D-071 (2026-11-30): hướng art đổi sang HD 1920×1080 gốc, thay D-015 (pixel 640×360).** Hiện render ở 1920×1080 (`stretch=canvas_items`, base 640×360 → logic/tuning không đổi; art pixel cũ = placeholder 3×). Art HD do **user cấp ảnh từ Codex/Gemini**. VFX dash/chém/trúng đòn HD đã xong (`game/src/vfx/`, `data/tuning/fx_tuning.tres`). Các đoạn bên dưới và `11`/`12` nói "pixel art 640×360 / Vesper 32 khoá cứng / `.pxt`" là **lịch sử/đang chờ viết lại** — chỉ **quy tắc màu lửa = phe** (11 §2) còn hiệu lực nguyên vẹn. Xem D-071 cho phần còn ĐỀ XUẤT.
- **D-096/D-097 (2026-12-04): hồi máu bằng Soul (giữ S 2 s, 33 Soul → +1 Wax, bình đầy = 3 lần) + phím dồn về A S D F / Z X C V (không WASD)** — xem 03 §5.2 & §10; `remelt_cost` đã bỏ, Flame chỉ cho Phép/tầm nhìn.
- **D-072 (2026-11-30): art HD Gemini đã vào game** (chờ G3). Ảnh thô ở `art-inbox/` → `python3 game/tools/art/hd_import.py` (cấu hình `game/assets/_src/hd/hd_art.json` = nguồn sự thật) → `game/assets/hd/`. `ArtMode` chọn HD mặc định (`-- --pixel-art` để quay lại pixel); `TaperAnimator`/`EnemyAnim`/`RegionArt` đọc strip HD cùng key, `scale` 1/3. Lửa Taper = `FxCandleFlame` (code). Duyệt ở `game/assets/hd/review/`. HUD HD = M6-4. **Tile HD R0/R1 đã vào game (D-085, 2026-12-04, chờ G3):** `python3 game/tools/art/hd_tiles.py` → `assets/hd/tiles/`; `-- --pixel-art` quay lại tile pixel.
- Phase: **M0–M5.5 xong; đang M6 — Slice art & audio (Task 1 Taper animation + Task 2 tileset/parallax R0–R1 xong, G3 qua; Task 3 quái/boss xong, G3 qua)** — Godot 4.7.2 (lệnh `godot`, xem 08 §1); `game/` có đầy đủ 28 phòng R0+R1 đa tầng cỡ lớn (`tools/build_slice_rooms.py`, trung bình `112.4` tile, 14 mega-room ≥3 màn hình; `r0_01` start mặc định), 5 quái + 3 boss (`LychgateSentinel`, `Snuffer #1`, `Gravewarden`), `RainZone` (camera-relative) + `CoffinLift`, `Flicker` / `Ignite` (+ `GloamVeil`) / `Ember Shot`, 4 NPC (`strings.csv` EN/VN) + `DialogueBox` + `ShopMenu`, 4 Sigil + `SigilMenu` tại Altar, `MapOverlay` tỉ lệ thực, `FuneralBarge`, `validate_map.gd`, `TitleMenu`/`PauseMenu`/`SettingsMenu`, master palette `assets/palette/vesper32.{json,gpl,hex}`, bộ tool art `tools/art/` (`test_art_tools.py` + `test_golden_set.py` **8/8 pass**), Golden Set đã duyệt tại `investigate/golden-set.png` & tích hợp vào Taper, Gutterling, LychgateGuard, Altar, Sconce, HUD, R1 (`R1GoldenArt` + `R1Parallax` + `--screenshot`); toàn suite GUT **41/41 script, 262/262 test, 5616 asserts pass**.
- Đã chốt: **Godot 4.7.x (GDScript)**, **pixel art 640×360 do AI agent vẽ**, bối cảnh **Nến Gothic (Vespergrave / Taper)**, game **12–15h**, parry bằng chém đúng lúc, phím Z/X/C (D-034), tuning trọng lực/wall-jump G2 (D-038), tụt one-way `↓+Nhảy` (D-041), map 28 phòng R0+R1 cỡ lớn đa màn hình (D-055), Golden Set M5 (G3 qua, D-061).
- User đã cho phép code (phiên 5: Mẫu A "làm task tiếp theo" trong backlog) và yêu cầu commit theo từng task.
- **Ưu tiên tiết kiệm token** (D-020): đọc đúng phần cần, không viết lại cả file khi chỉ cần sửa vài dòng.
- M5 **xong** (G3 qua 2026-11-29); **M5.5 dọn nợ M2–M5 xong** (Claude, 2026-11-29: GUT 38 scripts / 239 tests pass; `.pxt` là nguồn art — D-062; tuning trong `.tres` — D-063; chữ qua `UiText`/`strings.csv` — D-064). G1: kênh `r1_02↔r1_12` là shortcut 1 chiều (D-066), vòng dưới R1 chạy về phía tây + đường hầm trên map (D-067). **M6-1 xong** (D-068): 28 strip Taper ở `game/assets/taper/` (nguồn `.pxt` ở `assets/_src/taper/`, `build_assets.py` sinh PNG + `anims.json`), `TaperAnimator` (`src/player/taper_animator.gd`) chọn strip; review ở `game/assets/taper/contact_sheet_taper.png`. **M6-2 xong, G3 qua 2026-11-30** (D-069): tile R0 `assets/tiles/` (nguồn `.pxt` ở `assets/_src/tiles/`), nền parallax R0+R1 `assets/backgrounds/` (nguồn = value study + `.json` ở `assets/_src/backgrounds/`, `build_assets.py` gradient-map), `RegionArt` (`src/world/region_art.gd`, `Parallax2D`) thay `R1GoldenArt`; duyệt ở `game/assets/backgrounds/contact_sheet_region_art.png` + `screenshots/`. **M6-3 xong, G3 qua 2026-11-30** (D-070): 6 quái mới + 3 boss = 41 strip ở `game/assets/{enemies,bosses}/` (nguồn `.pxt` ở `assets/_src/{enemies,bosses}/`, header `# anchor_foot`/`# anchor_flame`), `EnemyAnim` (`src/enemies/enemy_anim.gd`) chọn strip theo state AI qua `_desired_anim()`; duyệt ở `assets/enemies/contact_sheet_enemies.png` + `assets/bosses/contact_sheet_bosses.png` + `screenshots/`. **M6-4 UI HD xong 2026-12-04 (D-073, chờ G3):** theme Liberation Serif, `FlameVessel`/`WaxDisplay`, góc ornament menu, Title có nền; chụp UI: `tools/ui_shots.tscn`. **M6-5 SFX xong (D-074, chờ user nghe thử):** 35 âm tổng hợp bằng code `tools/audio/synth_sfx.py` + autoload `Sfx`. **User duyệt G3 UI + SFX (D-079).** **Nhạc xong 2026-12-04 (D-080, chờ nghe thử):** 4 loop procedural `tools/audio/synth_music.py` + autoload `Music` (crossfade theo vùng/boss). **Hot Wax có pickup ở `r1_21` (D-077)**, Snuffer #1 telegraph 0.4 s (D-078). Còn lại M6: bản đồ than chì HD, tileset HD. Ducking nhạc theo telegraph/parry đã có (D-081). Mọi test mới thêm vào `game/tests/` và phải pass trước khi commit.

## 4. Khi tạo art
- **Bắt buộc** đọc `11-visual-design-language.md` và làm theo `12-ai-art-pipeline.md`. Mọi asset phải qua checklist chống AI slop (11 §11) và validator.

## 5. Khi bắt đầu code
- **Thư mục gốc dự án:** `F:\temp\my-stuff\vespergrave\` (git repo). Docs ở `investigate/`, code ở `game/`. Luôn mở agent ở thư mục gốc này.
- **Godot 4.7.x, GDScript static typing.** Không dùng API Godot 3. Với API mới (TileMapLayer, physics interpolation...), kiểm tra docs đúng version.
- Làm theo kiến trúc trong `08-tech-architecture.md` (FSM player, hitbox/hurtbox, room-based scenes, GameState flags, save JSON, command-line hooks cho test).
- Ưu tiên **debug tools** sớm (hiện hitbox, god mode, teleport phòng, cấp ability) — giúp agent sau test nhanh.
- Graybox phòng bằng **ASCII room format** (xem 08) trước khi làm art.
- Mỗi task trong backlog có acceptance criteria — đánh dấu `[x]` khi xong và ghi vào session-log.
- **Test/chụp ảnh không hiện cửa sổ:** test = `godot --headless ...` (lọc file: `-gselect=test_x.gd`); chụp ảnh/màn hình = `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path <abs>/game ...`. Công cụ chụp sẵn: `tools/ui_shots.tscn` (mọi menu EN/VI), `tools/flame_shots.tscn` (lửa Taper). Chi tiết: `game/README.md`. Sau khi thêm `class_name` mới chạy `godot --headless --path game --import` trước khi test.
