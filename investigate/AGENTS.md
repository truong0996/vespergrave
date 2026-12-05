# AGENTS.md — Hướng dẫn cho AI agent tiếp quản

Bạn (Codex / Gemini / Claude / agent khác) đang tiếp tục một dự án **thiết kế + phát triển game metroidvania 2D soulslike-lite**. User giao tiếp bằng **tiếng Việt**.
Repo có **2 người** cùng làm (`truong0996` = PM, `hunghuynh118`), mỗi người mở agent riêng → làm theo quy trình branch + PR trong `WORKFLOW.md` (D-098, D-099).

## 1. Đọc gì trước
0. `WORKFLOW.md` §3, §4, §8 — **giao thức mỗi phiên**, Gate, cách làm song song 2 người (bắt buộc làm theo).
1. `README.md` — tổng quan + mục lục.
2. **2 file mới nhất** trong `sessions/` (`ls investigate/sessions | tail -2`) + `gh pr list` — gần đây ai làm gì, đang làm dở cái gì.
3. `10-open-questions.md` — câu hỏi nào đã được trả lời / còn mở.
4. `decision-log.md` — những gì đã CHỐT (không được tự ý đổi).
5. Các file 01–09 theo nhu cầu của task.

## 2. Quy tắc bắt buộc
- **Nguyên bản:** Game lấy cảm hứng *thể loại* (Hollow Knight, Dark Souls...). TUYỆT ĐỐI không dùng tên, nhân vật, cốt truyện, art, nhạc, layout level, hay tên kỹ năng của game có sẵn. Nếu một ý tưởng quá giống một game cụ thể, hãy đổi nó và ghi chú lý do.
- **Không tự đổi quyết định `[CHỐT]`.** Muốn đổi → hỏi user, ghi vào `decision-log.md`, PR gắn nhãn `design` (người kia phải approve — WORKFLOW §4).
- **Mọi quyết định mới** (dù nhỏ) → thêm 1 dòng cuối bảng `decision-log.md` (ID `D-0xx` = số lớn nhất trên `origin/main` + 1; trùng khi rebase → đổi số của mình).
- **Cuối mỗi phiên** → tạo file `sessions/YYYY-MM-DD-<login>-<slug>.md` (mẫu WORKFLOW §9). Không sửa file session của phiên khác.
- **Không commit/push thẳng `main`** (bị khóa). Làm trên branch `<login>/<slug>`, mở PR. Agent không tự merge.
- **Số liệu tuning** (tốc độ, damage, thời gian...) lấy từ `03-core-mechanics.md`. Khi code, đặt trong file config/data (Resource `.tres` hoặc JSON), **không hardcode** trong logic.
- **Code bằng tiếng Anh**; text hiển thị cho người chơi đi qua string table (VN + EN). Map tên VN ↔ EN ở `glossary.md`; thêm thuật ngữ mới vào đó.
- **Commit:** message tiếng Anh dạng `M6: <mô tả> (D-0xx)`; **không** thêm dòng `Co-Authored-By` của agent.
- Khi trả lời user: tiếng Việt, ngắn gọn, nói rõ cái gì là đề xuất và cái gì đã chốt.

## 3. Trạng thái hiện tại (chỉ sửa dòng liên quan khi trạng thái đổi)
- **Phase:** M0–M5.5 xong; **đang M6 — Slice art & audio.** Còn lại M6: bản đồ than chì HD, G3 duyệt art HD (tile, prop, NPC, run cycle). Tiếp theo: M7 playtest/polish. Chi tiết task: `09`.
- **Engine:** Godot 4.7.2 (lệnh `godot`, xem 08 §1), GDScript static typing. Suite GUT phải xanh trước khi commit; CI chạy GUT + test Python art/audio trên mọi PR (D-098).
- **Nội dung game:** 28 phòng R0+R1 đa tầng (`tools/build_slice_rooms.py`, D-055; start `r0_01`), 5 quái + 3 boss, Flicker / Ignite / Ember Shot, 4 NPC + shop, 4 Sigil, MapOverlay, menu Title/Pause/Settings, SFX + nhạc procedural (D-074, D-080).
- **Điều khiển & hồi máu (D-096/D-097):** phím dồn về A S D F / Z X C V (không WASD); giữ S 2 s, 33 Soul → +1 Wax (03 §5.2, §10).
- ⚠️ **Art = HD 1920×1080 (D-071, thay D-015 pixel 640×360).** Render 1920×1080, `stretch=canvas_items`, base 640×360 → logic/tuning không đổi. Art HD do user gen bằng Gemini/Codex: ảnh thô `art-inbox/` → `python3 game/tools/art/hd_import.py` (cấu hình `game/assets/_src/hd/hd_art.json` = nguồn sự thật, D-072) → `game/assets/hd/`; tile HD `game/tools/art/hd_tiles.py` (D-085); prop `PropArt` (D-092). `-- --pixel-art` quay lại art pixel cũ. Chỗ nào trong `11`/`12` nói "pixel 640×360 / Vesper 32 / `.pxt`" là **lịch sử** — chỉ **quy tắc màu lửa = phe** (11 §2) còn hiệu lực.
- **Đã chốt khác:** bối cảnh Nến Gothic (Vespergrave / Taper), game 12–15h, parry bằng chém đúng lúc, tuning trọng lực/wall-jump G2 (D-038), tụt one-way `↓+Nhảy` (D-041).
- **Ưu tiên tiết kiệm token** (D-020): đọc đúng phần cần, không viết lại cả file khi chỉ cần sửa vài dòng.
- Lịch sử chi tiết từng phiên trước 2026-12-05: `sessions/2026-12-05-archive-session-log.md`.

## 4. Khi tạo art
- **Bắt buộc** đọc `11-visual-design-language.md` và làm theo `12-ai-art-pipeline.md` (lưu ý D-071 ở §3). Mọi asset phải qua checklist chống AI slop (11 §11) và validator.
- Một đợt art (`art-inbox/` + `hd_art.json`) = một người làm một lúc (WORKFLOW §8).

## 5. Khi bắt đầu code
- **Thư mục gốc dự án:** thư mục gốc của repo đã clone (git repo). Docs ở `investigate/`, code ở `game/`. Luôn mở agent ở thư mục gốc này.
- **Godot 4.7.x, GDScript static typing.** Không dùng API Godot 3. Với API mới (TileMapLayer, physics interpolation...), kiểm tra docs đúng version.
- Làm theo kiến trúc trong `08-tech-architecture.md` (FSM player, hitbox/hurtbox, room-based scenes, GameState flags, save JSON, command-line hooks cho test).
- Ưu tiên **debug tools** sớm (hiện hitbox, god mode, teleport phòng, cấp ability) — giúp agent sau test nhanh.
- Graybox phòng bằng **ASCII room format** (xem 08) trước khi làm art.
- Mỗi task trong backlog có acceptance criteria — đánh dấu `[x]` khi xong và ghi vào file session. Mọi test mới thêm vào `game/tests/`.
- **Test/chụp ảnh không hiện cửa sổ:** test = `godot --headless ...` (lọc file: `-gselect=test_x.gd`); chụp ảnh/màn hình = `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path <abs>/game ...`. Công cụ chụp sẵn: `tools/ui_shots.tscn` (mọi menu EN/VI), `tools/flame_shots.tscn` (lửa Taper). Chi tiết: `game/README.md`. Sau khi thêm `class_name` mới chạy `godot --headless --path game --import` trước khi test.
