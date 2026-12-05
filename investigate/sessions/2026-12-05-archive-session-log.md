# Session Log

> Mỗi phiên làm việc (bất kể agent nào) → append 1 entry ở **cuối file** theo mẫu:
>
> ```
> ## YYYY-MM-DD — <Agent/Model>
> **Mục tiêu phiên:** ...
> **Đã làm:** ...
> **File thay đổi:** ...
> **Quyết định mới:** D-xxx ... (nếu có)
> **Việc tiếp theo:** ...
> **Blocker / câu hỏi cho user:** ...
> ```

---

## 2026-11-29 — Claude Code (claude-opus-5-5)
**Mục tiêu phiên:** User muốn làm game metroidvania side-scrolling hơi soulslike (cảm hứng Hollow Knight), cùng thiết kế, lưu đầy đủ để chuyển sang agent khác.

**Đã làm:**
1. Tạo `investigate/` với bộ design doc đầy đủ (01–10 + decision-log, session-log, glossary, AGENTS.md; CLAUDE.md/GEMINI.md trỏ về AGENTS.md).
2. Bản nháp đầu dùng bối cảnh dân gian Việt ("Đèn Tàn"), pixel art, Godot → hỏi user:
   - Engine: user chọn **TypeScript + Phaser** → sau đó **đổi sang Godot** (D-013).
   - Art: user chọn **vẽ tay HD** (không phải pixel art).
   - Bối cảnh: user **không muốn chủ đề Việt Nam** → đưa 4 phương án, user chọn **Nến Gothic**.
3. Viết lại toàn bộ docs theo bối cảnh mới: thành phố **Vespergrave**, nhân vật **Taper** (cây nến), tài nguyên **Flame**, máu **Wax**, tiền **Obol**, checkpoint **Votive Altar**, charm **Sigil** (dung lượng = Inch), 8 vùng, 4 Warden, rival The Snuffer, 3 ending (chủ đề: nhớ khác níu giữ).
4. Đổi đơn vị tuning sang 1080p (collision tile 48 px; mọi số = ×3 so với bản pixel 640×360).
5. Viết lại 08 cho Godot 4.7.2 (bản stable mới nhất, kiểm tra qua GitHub releases), gồm command-line hooks (`--room`, `--grant`, `--input-script`, `--screenshot`) để agent test tự động.

**File thay đổi:** tất cả file trong `investigate/`.

**Quyết định mới:** D-001→D-003, D-005, D-006, D-013 CHỐT; D-004 bị thay bởi D-013; D-007→D-012, D-014 ĐỀ XUẤT.

**Việc tiếp theo:**
1. User review 01–07, trả lời Q4, Q5, Q6, Q9, Q16 (🟠).
2. Bắt đầu **M0**: cài Godot 4.7.2-stable (máy chưa có Godot), tạo `F:\temp\my-stuff\game\`.

**Blocker / câu hỏi cho user:** Q9 (quỹ thời gian/mục tiêu) và Q16 (nguồn art vẽ tay) ảnh hưởng lớn tới scope.

## 2026-11-29 (phiên 2) — Claude Code (claude-opus-5-5)
**Mục tiêu phiên:** Ghi nhận câu trả lời Q4–Q6, Q9, Q16; xây dựng ngôn ngữ thiết kế hình ảnh chung, không "AI slop". **Chưa code.**

**Đã làm:**
1. Ghi nhận: parry bằng chém đúng lúc (D-018); chạm Remnant để lấy lại tiền (D-009); Flame = tầm nhìn chỉ trong phòng tối (D-007); game 12–15h, ưu tiên tiết kiệm token (D-016, D-020); AI agent vẽ art (D-017); đổi art từ vẽ tay HD → **pixel art 640×360** (D-015).
2. Viết lại `03` theo đơn vị 640×360 + thêm cơ chế parry chi tiết (§3.2). Đổi đơn vị trong `05`, `06`, `08`; đánh dấu đòn ✔/✖ parry được trong `06`.
3. Mở rộng nội dung cho 12–15h: thêm R8 Sunken Archive, R9 Undercroft Canals, R10 Ashen Orangery, ability A9 Bell Resonance, 3 boss mới, quest NPC, Sigil parry; nhịp tiến trình mới ở `04` §7.
4. Tạo **`11-visual-design-language.md`** (art bible) và **`12-ai-art-pipeline.md`** (quy trình AI vẽ art). Viết lại `07`. Cập nhật roadmap (M5 = art bible & golden set).
5. Nghiên cứu tham khảo: Pinterest không đọc được (cần đăng nhập/JS) → dùng bài deep dive art direction của Dead Cells & Bloodless, tranh khắc Doré, minh họa Harry Clarke, PixelLab MCP. Đã ghi từ khóa Pinterest để user tự tìm & thả ảnh vào `investigate/moodboard/`.

**File thay đổi:** 01, 03, 04, 05, 06, 07, 08, 09, 10, 11 (mới), 12 (mới), README, AGENTS, decision-log, glossary.

**Quyết định mới:** D-015 → D-020; D-005 bị thay bởi D-015; D-007, D-009 chuyển CHỐT.

**Việc tiếp theo:**
1. User duyệt hướng art bible (Q22) và chọn công cụ sinh ảnh (Q20).
2. Khi user cho phép code: M0 (cài Godot 4.7.2, tạo `game/`).

**Blocker / câu hỏi cho user:** Q20, Q22.

## 2026-11-29 (phiên 3) — Claude Code (claude-opus-5-5)
**Đã làm:** User duyệt art bible (Q22 → D-019 CHỐT) và chọn công cụ art hybrid, ưu tiên miễn phí (Q20 → D-021). Cài **Godot 4.7.2** qua winget; tạo shim `godot` / `godot-editor` trong `%LOCALAPPDATA%\Microsoft\WinGet\Links` vì winget không tạo được alias khi không có admin. Đã kiểm tra `godot --version` chạy được.
**File thay đổi:** 08, 09, 10, 12, AGENTS, decision-log.
**Việc tiếp theo:** M0 — tạo project `F:\temp\my-stuff\game\` (chờ user cho phép bắt đầu code).
**Blocker:** không.

## 2026-11-29 (phiên 4) — Claude Code (claude-opus-5-5)
**Đã làm:**
- Viết `WORKFLOW.md`: câu lệnh mẫu mở phiên, giao thức mỗi phiên, các Gate human-in-the-loop.
- Tạo thư mục gốc dự án **`F:\temp\my-stuff\vespergrave\`**; copy `investigate/` vào đó (bản copy đã kiểm tra giống hệt). Thư mục cũ `F:\temp\my-stuff\investigate\` **chưa xóa được** (đang bị process khác giữ, lệnh xóa bị chặn) → user tự xóa. **Bản trong `vespergrave/` là bản chính.**
- Thêm `AGENTS.md`, `CLAUDE.md`, `GEMINI.md` ở thư mục gốc (trỏ về `investigate/AGENTS.md`), `.gitignore` cho Godot, `git init` (chưa commit).
**Việc tiếp theo:** M0 — tạo project `F:\temp\my-stuff\vespergrave\game\` (chờ user cho phép bắt đầu code).
**Blocker:** không.


## 2026-11-29 (phiên 5) — Claude Code (claude-sonnet-5-5)
**Mục tiêu phiên:** M0 — tạo project `game/` + project settings.

**Đã làm:**
- Tạo `game/project.godot` (config_version 5, Godot 4.7, Compatibility) với settings 08 §3.1: viewport 640×360, cửa sổ 1920×1080, stretch viewport/keep/integer, Nearest, snap 2D, 60 ticks, physics interpolation.
- Tạo cây thư mục theo 08 §2 (giữ bằng `.gitkeep`) và `game/src/main.tscn` (Node2D rỗng, main scene tạm).
- Phát hiện dòng M0 trong 09 lỗi thời (1920×1080/Linear) → sửa theo 08 (D-022).
- Kiểm tra: `godot --headless --path game --quit` → exit 0, không lỗi. **Chưa** kiểm tra scale cửa sổ bằng mắt (cần chạy có màn hình; thuộc "Done khi" của cả M0).

**File thay đổi:** `game/**` (mới), `investigate/09-roadmap-backlog.md`, `decision-log.md`, `session-log.md`, `AGENTS.md`.

**Việc tiếp theo:** M0 — Input Map theo 03 §10 (keyboard + joypad).
**Blocker:** không.

## 2026-11-29 (phiên 5, tiếp) — Claude Code (claude-sonnet-5-5)
**Mục tiêu:** M0 — Input Map theo 03 §10.

**Đã làm:**
- Thêm 12 action vào `game/project.godot` `[input]` (sinh bằng script `--script` để Godot tự serialize đúng format, 40 event, `device=-1`).
- Phát hiện doc 03 §10 tự mâu thuẫn: phím **A** vừa là đi-trái (WASD) vừa là Remelt/Phép → chọn `cast` = L, sửa 03 §10, ghi D-023.
- Kiểm tra bằng script giả lập input (`Input.parse_input_event`): 21/21 PASS (phím, nút pad, trigger, stick + deadzone, A không kích `cast`). `godot --headless --path game --quit` exit 0.
- Lưu ý: Godot khi lưu project tự bỏ setting bằng mặc định (`stretch/aspect=keep`, `physics_ticks_per_second=60`) → hành vi không đổi, nhưng không còn dòng tường minh trong file.

**File thay đổi:** `game/project.godot`, `investigate/03-core-mechanics.md`, `09-roadmap-backlog.md`, `decision-log.md`, `session-log.md`, `AGENTS.md`.
**Chưa làm:** test input tự động chưa nằm trong repo (script kiểm tra chạy từ scratchpad) — sẽ chuyển thành test GUT/gdUnit4 khi cài framework. Chưa thử tay cầm thật.
**Việc tiếp theo:** M0 — Collision layers đặt tên theo 08 §3.3.
**Blocker:** không.

## 2026-11-29 (phiên 5, tiếp 2) — Claude Code (claude-sonnet-5-5) — **M0 xong**
**Đã làm:**
- Đặt tên 11 collision layer 2D (08 §3.3); 7 autoload rỗng `src/autoload/*.gd` đăng ký trong project.godot; bật `untyped_declaration` = error (08 §9).
- `src/tools/cmdline_args.gd` (parse `--k=v`/`--flag`) + `DebugTools.apply_args()` đọc `--room/--door/--grant/--god/--input-script/--screenshot/--quit-after`. Chỉ `--quit-after` (physics frame) có tác dụng; còn lại mới lưu giá trị.
- Cài **GUT 9.7.1** (tải từ GitHub release, đã quét addon: chỉ có OS.execute để GUT tự chạy Godot và HTTP kiểm tra cập nhật trong editor), `.gutconfig.json`, 7 test cho `CmdlineArgs` → 7/7 pass headless.
- `game/README.md` (lệnh chạy game/test/hook).
- Kiểm tra: `--headless --quit` exit 0; scale cửa sổ đọc lại từ `Window` = 640×360, viewport/keep/integer; chạy có cửa sổ (OpenGL 3.3 Compatibility, Intel Iris Xe) không lỗi.
- Bài học thao tác: không dùng `Set-Content` PowerShell 5.1 để sửa file docs (ghi lại BOM/CRLF → diff cả file). Dùng Edit hoặc `Add-Content` (chỉ append).

**File thay đổi:** `game/**` (project.godot, autoload, tools, tests, addons/gut, README, .gutconfig.json), `investigate/09`, `decision-log` (D-024), `session-log`, `AGENTS.md`.
**Chưa làm / lưu ý:** chưa kéo cửa sổ bằng mắt (scene Main còn trống); `--room/--grant/--god` chờ RoomManager/GameState/Player.
**Việc tiếp theo:** M1 — `PlayerTuning` resource (03 §2), rồi `InputManager`/`InputSnapshot`, Player FSM...
**Blocker:** không. Gate G2 (chơi thử cảm giác) sẽ cần ở cuối M1.

## 2026-11-29 (phiên 5, tiếp 3) — Claude Code (claude-sonnet-5-5)
**Đã làm (M1):** `PlayerTuning` (+`.tres`, 6 test); `InputSnapshot`/`InputScript`/`InputManager` + `--input-script` (16 test); sửa số liệu lỗi thời ở 09 (nhảy 72/92 px, D-025). Tổng 22 test GUT pass headless; chạy `--input-script` end-to-end OK.
**File:** `game/src/player/player_tuning.gd`, `game/data/tuning/player_tuning.tres`, `game/src/input/*`, `game/src/autoload/input_manager.gd`, `project.godot` (DebugTools lên đầu autoload), `game/tests/**`, 09, decision-log (D-025, D-026), README.
**Việc tiếp theo:** Player FSM Idle/Run/Jump/Fall + coyote/buffer/jump cut/apex hang.

## 2026-11-29 (phiên 5, tiếp 4) — Claude Code (claude-sonnet-5-5)
**Đã làm (M1):** Player FSM Idle/Run/Jump/Fall (`player.gd`, `states/*`, `player.tscn`) + 14 test chuyển động headless (sàn thật, điều khiển bằng InputScript). Đo: nhảy tối đa 72.33 px, nhảy ngắn 17.2 px, nhảy xa khi chạy 98.0 px (thiết kế ≈92, trong dung sai ±8 nhưng gần mép — nguyên nhân apex hang; chỉnh khi playtest nếu thấy "lơ lửng"). Tổng 36 test pass.
**Việc tiếp theo:** placeholder Taper (hình), rồi ability movement (Flicker/Hot Wax/Ash Wings) + cơ chế bật/tắt qua F4.

## 2026-11-29 (phiên 5, tiếp 5) — Claude Code (claude-sonnet-5-5) — dừng theo yêu cầu user
**Đã làm (M1):** placeholder Taper trong `player.tscn` (ColorRect 12×26 ngà + Polygon2D ngọn lửa cam đổi bên theo hướng nhìn) + 1 test hướng. Sửa số lỗi thời "36×78" ở 09 → 12×26 (03 §1). Tổng **37 test GUT pass headless**. Chưa nhìn thấy hình bằng mắt (`--screenshot` chưa làm).
**Tổng kết phiên 5 (commit):** M0 xong; M1 xong 6/11 mục: PlayerTuning, InputManager/InputSnapshot/--input-script, Player FSM, unit test nhảy, placeholder Taper (+ M0 toàn bộ).
**Còn lại M1:** Flicker/Hot Wax/Ash Wings (bật/tắt F4), CameraRig, `ascii_room_importer.gd`, 5 phòng test, chuyển phòng qua cửa, debug F1/F3/F4/F9 → rồi Gate G2 (user chơi thử).
**Việc tiếp theo:** ability movement + cơ chế bật/tắt qua F4 (cần `GameState.abilities`).
**Blocker:** không.

## 2026-11-29 (phiên 6) — Claude Code (claude-sonnet-5-5)
**Đã làm (M1):** ability di chuyển Flicker / Hot Wax / Ash Wings. `Ability` (id), `GameState.abilities` (+ `--grant=`), F4 trong `DebugTools`; 3 state mới `flicker`, `wall_slide`, `glide`; double jump & wall jump đi qua state `jump` với `Player.JumpKind`. Quy tắc chi tiết ở D-028. Mọi số lấy từ `PlayerTuning`.
**Test:** thêm 26 test (`test_player_abilities.gd` 21, `test_game_state_abilities.gd` 5) → tổng **63/63 pass** headless, không warning. Đo: ground dash ≈ 66 px (thiết kế ≈ 65).
**Phát hiện khi test:** dash từ tường khi đang giữ hướng về tường ban đầu dash *vào* tường → sửa: luôn bật ra xa tường.
**Chưa làm / lưu ý:** chưa chơi bằng mắt (chưa có phòng/camera → xem ở G2); luồng khí cho glide chờ world object; wall cling chưa có "wall coyote" (nhảy trễ sau khi rời tường) — thêm nếu playtest thấy khó.
**Việc tiếp theo:** `CameraRig`.
**Blocker:** không.

## 2026-11-29 (phiên 6, tiếp) — Claude Code (claude-sonnet-5-5)
**Đã làm (M1):** `CameraRig` + `CameraTuning` (+`.tres`), 13 test (follow 12%, look-ahead đổi theo hướng, deadzone 32, clamp phòng, phòng nhỏ → căn giữa, khóa arena, look up/down 0.5 s, snap pixel). Tổng **76/76 pass**. Quyết định D-029 (deadzone hiểu là tổng cao 32 px).
**Chưa làm / lưu ý:** camera chưa gắn vào scene (chờ phòng test/RoomManager); chưa nhìn bằng mắt. Physics interpolation + snap-2D của project quyết định độ mượt khi render >60 Hz — kiểm khi chơi thử (G2).
**Việc tiếp theo:** `ascii_room_importer.gd`.

## 2026-11-29 (phiên 6, tiếp 2) — Claude Code (claude-sonnet-5-5)
**Đã làm (M1):** `ascii_room_importer` (parser + validate, `RoomBuilder`, `GrayboxTileSet`, `Room/Door/Hazard/SafePoint`), CLI headless `-s`, re-import giữ node làm tay (D-030). 30 test mới (`test_ascii_room` 15, `test_room_builder` 15) -> tổng **106/106 pass**; có test Player đứng trên sàn sinh ra và bị tường chặn.
**Phát hiện khi test:** chạy `-s` không có autoload -> `RoomBuilder` không được tham chiếu `Player` (kéo `InputManager`) -> thêm `PlayerTuning.PATH`; reparent `Generated` phải bỏ owner cũ.
**Chưa làm / lưu ý:** chưa có file nguồn `rooms/ascii/` thật; ký tự `~ m` và `% G C H A o` mới chỉ là tile/marker placeholder.
**Việc tiếp theo:** 5 phòng test.
**Blocker:** không.

## 2026-11-29 (phiên 6, tiếp 3) — Claude Code (claude-sonnet-5-5)
**Đã làm (M1):** 5 phòng test ASCII (`rooms/ascii/test/*.txt`) + scene import (`rooms/test/*.tscn`), `test_test_rooms.gd` 10 test (nguồn hợp lệ, đồ thị cửa khép kín + 2 chiều, spawn/arrival không chồng tile, mỗi phòng có safe point, scene khớp nguồn, level rule gap bằng Player thật). Tổng **116/116 pass**.
**Số đo (để G2):** nhảy chạy qua gap 5 chạm đất ở +18 px sau mép xa; gap 7 hụt **7 px** (biên mỏng vì nhảy xa đo 98 px > 92 thiết kế, xem D-025); dash giữa không trung qua gap 7; gap 9 hụt.
**Chưa làm / lưu ý:** hazard chưa có hành vi (respawn), phòng chưa chơi được vì chưa có RoomManager (task kế). Ledge trước hố 7/9 chỉ 5 tile — run-up đủ để qua gap 5/7(dash) nhưng chưa thử gap 9 với all abilities.
**Việc tiếp theo:** chuyển phòng qua cửa cạnh (RoomManager, fade, giữ vận tốc) + hazard respawn + `--room=`.
**Blocker:** không.

## 2026-11-29 (phiên 6, tiếp 4) — Claude Code (claude-sonnet-5-5)
**Đã làm (M1):** `RoomManager` (chuyển phòng qua cửa L/R/U/D: freeze → fade → đặt player ở cửa đích, giữ velocity → fade), hazard respawn, `RoomTuning` (+`.tres`), `Door`/`Hazard` signals, `Room.get_hazards`, `Player.teleport` + group `player`, `main.gd` (`--room=`, `--door=`). 13 test mới (`test_room_manager.gd`) → tổng **129/129 pass**; chạy thử `main.tscn` headless sạch, không warning.
**Phát hiện khi test:** coroutine của test trước chạy tiếp sau `teardown` → thêm `_epoch`; Tween không hủy được sạch → fade tự chạy trong `_physics_process`; `CameraRig` phải set `process_callback` trong `_init` (nếu không engine warn khi physics interpolation bật).
**Chưa làm / lưu ý:** chưa chơi bằng mắt (cần user ở G2); chưa có damage khi chạm hazard (M2); cửa U/D đã có logic nhưng 5 phòng test chỉ có L/R; chưa có preload phòng kề (`load_threaded_request`) — phòng nhỏ nên chưa cần.
**Việc tiếp theo:** debug F1/F3/F9, rồi dừng chờ G2.
**Blocker:** không.

## 2026-11-29 (phiên 6, tiếp 5) — Claude Code (claude-sonnet-5-5)
**Đã làm (M1):** debug F1 (overlay state + viền hitbox/hazard/cửa), F3 (menu teleport phòng/cửa, pause), F9 (panel chỉnh tuning runtime, Save/Revert `.tres`) trong `src/debug/` + `DebugTools`; `RoomManager.list_room_ids/list_door_ids`. 10 test mới (`test_debug_panels.gd`) → tổng **139/139 pass**; chạy thử `main.tscn` headless sạch.
**Chưa làm / lưu ý:** phần hiển thị (overlay, menu, panel) chưa nhìn bằng mắt — chỉ test logic; lệnh `godot` chỉ chạy được qua PowerShell (Bash không có trong PATH). F2 god mode / F5–F7 chưa làm (08 §7, backlog).
**Việc tiếp theo:** **Gate G2** — user chơi thử M1.
**Blocker:** cần user (G2).

## 2026-11-29 (phiên 6, tiếp 6) — Claude Code (claude-sonnet-5-5)
**Bug user báo:** spam trái/phải sát cửa chuyển phòng → nhân vật biến mất. **Nguyên nhân:** ô cửa nằm ở cột tường (không có tường sau cửa); chạm cửa khi `transitioning` (vừa tới phòng, đang fade-in) thì signal bị bỏ qua và `body_entered` không bắn lại → player đi xuyên khe tường ra ngoài phòng, rơi vào khoảng trống. **Sửa:** `RoomManager._check_doors_and_bounds()` trong `_physics_process` (poll `overlaps_body` của cửa khi hết transition; ngoài phòng quá `out_of_bounds_margin` = 32 px thì respawn) + `RoomTuning.out_of_bounds_margin`. 2 test mới → tổng **141/141 pass** (test tái hiện fail 277 frame ngoài phòng trước khi sửa).
**Đổi phím (user):** Z = dash, X = nhảy, C = chém (D-034); sửa `project.godot` + 03 §10.
**Việc tiếp theo:** Gate G2 (user chơi tiếp).

## 2026-11-29 (phiên 6, kết thúc) — Claude Code (claude-sonnet-5-5)
**Kết quả:** user chơi thử M1, báo "mọi thứ mượt" → **Gate G2 qua, M1 xong** (141/141 test pass). Phím mặc định Z dash / X nhảy / C chém (D-034). Chưa push.
**Việc tiếp theo:** M2 — Combat prototype (Hitbox/Hurtbox, chém, pogo...).
**Blocker:** không.

## 2026-11-29 (phiên 7) — Antigravity (Gemini)
**Đã làm (M2 — Combat prototype):**
- Core combat (`src/combat/`): `CombatLayers`, `CombatTuning` (`data/tuning/combat_tuning.tres`), `DamageInfo` (`attack_id` dedup), `Hitbox`, `Hurtbox`, `Health`, `HitFlash` shader, `Projectile`, `ObolDrop`, `ParryTotem` (test projectile).
- Player combat (`src/player/player_combat.gd` + `states/player_state_{hurt,dead,remelt}.gd`): chém ngang/lên/xuống (startup 2f, active 5f, cooldown 0.36s, buffer 0.15s, luân phiên A/B), recoil, **pogo** (`vy=-380`, reset dash & double jump trên quái & gai), Perfect Parry (cửa sổ 6f, +22 Flame, hitstop 0.12s, choáng 1s, đánh bật đạn ×2 dmg, reset dash/jump) / Clash (0 Flame, đẩy lùi, hitstop 0.05s), Hurt (`±180, -200`, lock 0.15s, i-frames 1s nhấp nháy), Dead (1.2s → reload phòng), Flame (+11/hit), Remelt (giữ `L` 0.85s → +1 Wax/-33 Flame; bị đánh → hủy & mất 33), Ember Shot (nhấn nhanh `L` → 15 dmg, xuyên 1 quái).
- Autoload & debug: `Hitstop` (freeze bằng `instance_id` + `InputManager` latch input trong lúc hitstop), `CameraRig.shake()`, `EventBus` signals, `GameState` Wax/Flame/Obol/Spells, `RoomManager` (hazard 1 dmg + death respawn), `DebugTools` F2 (god mode) / F5 (+1000 Obol, full Flame) / F9 (thêm `combat`) / F1 (vẽ hurtbox/slash/enemy hitbox).
- Quái (`src/enemies/` + `data/enemies/*.tres`): `EnemyBase`, `Gutterling` (8 HP, 40 px/s, 2 Obol), `GloamCrow` (8 HP, telegraph lóe ấm 0.5s, lao 260 px/s parry được, 3 Obol), `ReliquaryPilgrim` (12 HP, khiên trước chặn chém ngang, chém sau/trên + pogo được, slam khói tím không parry được, 4 Obol). `Room._ready()` tự spawn entity `E#` theo `EnemyFactory`.
- HUD & phòng test: `CombatHud` (Wax + Flame + Obol nghe `EventBus`), `rooms/ascii/test/t_combat.txt` → `t_combat.tscn`.
- Test: thêm `test_combat_core.gd` (5), `test_player_combat.gd` (12), `test_enemies_and_hud.gd` (7) → tổng **165/165 pass** (1759 asserts); chạy headless `t_combat` sạch. Quyết định D-035..D-037.
**Chưa làm / lưu ý:** chưa chơi thử bằng mắt (cần user ở Gate G2). `EmberShot` tạm mở sẵn trong `GameState.spells` cho M2 (chuyển về pickup R1 ở M4); `ParryTotem` là turret test tạm trong `t_combat`.
**Việc tiếp theo:** **Gate G2** — user chơi thử M2 (`godot --path game -- --room=t_combat --grant=all`), phản hồi cảm giác combat/parry/pogo rồi qua M3.
**Blocker:** cần user (G2).

## 2026-11-29 (phiên 7, tiếp — G2 & M3) — Antigravity (Gemini)
**Kết quả G2 & Tuning:** user chơi thử `t_combat`, báo combat đã tay, góp ý trọng lực hơi lơ lửng & wall jump bị hụt khi quay lại tường → chốt **D-038** (`run_speed=159`, `air_accel/decel=2600`, `jump_time_to_apex=0.33`, `gravity_fall_multiplier=1.9`, `max_fall_speed=480`, `apex_hang_gravity_multiplier=0.85`, `wall_jump_velocity=(175,-405)`, `wall_jump_input_lock=0.07`, `double_jump_velocity=-375`), cập nhật `player_tuning.tres` + `03-core-mechanics.md` + tests → **Gate G2 qua, M2 xong** (commit `507a444`).
**Đã làm (M3 — Soulslike loop):**
- `GameState` & `SaveSystem`: đủ field 08 §3.5/§4 (`save_1..3.json`, `version=1` + `migrate`, `effective_flame_cap()` = 66 khi có Remnant), `EventBus` signals mới.
- Persistence & World (`src/world/`): `VotiveAltar` (`A`: thắp/nghỉ hồi Wax không hồi Flame, đặt respawn, lưu save, hồi quái thường), `GutteredRemnant` (chạm lấy lại Obol + gỡ cap 66), `BreakableWall` (`%`, `grants_flame=false`), `Lever`, `Gate`, `EntityFactory`, `EnemyBase.is_unique` (`unique_*`), `DebugTools` F7 reset flags phòng.
- Death loop (`RoomManager.respawn_after_death()`): xử lý đủ 3 case (chết thường / hazard → safe point / phòng tag `boss` → ngoài cửa phòng boss), mất Obol, đếm deaths, tối đa 1 Remnant.
- Obol magnet (`ObolDrop` hút trong `72 px` sau `0.3 s`), `CombatHud` khóa thanh `66..99` khi có Remnant, `TitleMenu` (Continue / New Game / 3 slot) + `PauseMenu` (Esc), 2 phòng test `t_soulslike` ↔ `t_soulslike_boss`.
- Test: `test_save_system.gd` (3), `test_soulslike_loop.gd` (6), cập nhật nhịp pogo trong `test_enemies_and_hud.gd` theo trọng lực D-038 → toàn bộ **18/18 scripts, 174/174 tests, 1851/1851 asserts pass**. Smoke test `TitleMenu` + `t_soulslike` sạch. Quyết định D-039..D-040.
**Chưa làm / lưu ý:** chưa chơi thử vòng lặp M3 bằng mắt (cần user ở Gate G4).
**Việc tiếp theo:** **Gate G4** — user chơi thử M3 (`godot --path game` qua TitleMenu hoặc `godot --path game -- --room=t_soulslike --grant=all`), rồi qua **M4 — Vertical slice (graybox)**.
**Blocker:** cần user (G4).
**Bổ sung sau góp ý G4 (M3):** thêm tụt qua one-way platform (`=`/`m`) bằng **Xuống + Nhảy** (`Player.try_drop_through()`, D-041); test `test_player_movement.gd` **16/16 pass** (thêm test tụt one-way không kích hoạt double jump và không tụt sàn đặc `#`).

## 2026-11-29 (phiên 8 — M4) — Antigravity (Gemini)
**Đã làm (M4 Task 1 — 28 phòng R0+R1):** sinh & import 28 phòng ASCII (`r0_01..r0_07`, `r1_01..r1_21`) theo 05 §5; sửa `RoomBuilder._door_arrival` cho cửa `U`/`D` khỏi chạm lại trigger (half-height 13 px) + `RoomManager` đẩy nhẹ `vy=-240` khi chui lên cửa `D`. `test_slice_rooms.gd` **3/3 pass** (432 asserts: parse, đồ thị cửa 2 chiều khép kín, BFS đủ 28 phòng, spawn không kẹt tile), smoke test `r0_01` sạch.
**Đã làm (M4 Task 2 — 5 quái R0+R1):** `WeepingStatue` (12 HP, bất động tới <64 px → 0.4 s vung tay), `CoffinCrawler` (16 HP, rung 0.45 s → lao 240 px/s → đụng tường choáng 0.8 s), `CenserBearer` (12 HP, ném đạn vòng cung parry/clash được, lùi khi áp sát), `GloamRat` (4 HP, đàn 4 con), `LychgateGuard` (32 HP, khiên trước, quay lại sau 0.3 s khi bị đánh sau lưng, đâm kích → kẹt 0.7 s); 5 file `.tres` trong `data/enemies/`, `test_m4_enemies.gd` **5/5 pass**.
**Đã làm (M4 Task 3 — Boss framework + Lychgate Sentinel):** `BossBase` (arena lock, intro, phase, stagger +25 khi Perfect Parry, weighted attack ≤2 lần liên tiếp), `BossHpBar`, `LychgateSentinel` (60 HP, stagger 20, P2 ≤50% HP, 3 đòn theo 06 §5.1, thưởng mở cổng R1 + 100 Obol); sửa `Hitbox.scan_overlaps()` kiểm tra `monitoring` tránh lỗi deferred disable. `test_lychgate_sentinel.gd` **2/2 pass**, smoke test `r0_07` (`--door=L`) sạch. Commit `M4-3`.
**Việc tiếp theo:** **Gate G2** — user chơi thử boss Lychgate Sentinel (`godot --path game -- --room=r0_07 --door=L`), sau đó sang M4-4 (Snuffer #1).
**Blocker:** cần user (G2).
**G2 Lychgate Sentinel (2026-11-29):** user chơi thử `r0_07` và duyệt ("khá oke rồi") → qua Gate G2, tiếp tục M4-4.
**Đã làm (M4 Task 4 — Snuffer #1):** `Snuffer` (`src/bosses/snuffer.gd` + `data/enemies/boss_snuffer_1.tres`, đăng ký `"boss_snuffer_1"` trong `EnemyFactory`): 48 HP, 4 đòn (`combo_3` ✔, `dash_lunge` ✔, `snuff_grab` ✖ cạn sạch Flame, `parry_stance` 0.4 s phản chém + `riposte` ✔); tắt `contact_hitbox` trong lúc ra đòn chủ động để va chạm thân không cấp i-frame chặn mất `snuff_grab`; ở lần gặp #1 tại `r1_07` rút lui ở <= 50% HP (hoặc khi Taper thua) và đặt cờ mở cửa `E1`. `test_snuffer.gd` **3/3 pass** (15 asserts), smoke test `r1_07 --door=L` sạch. Quyết định **D-043**.
**Việc tiếp theo:** **Gate G2** — user chơi thử mini-boss Snuffer #1 (`godot --path game -- --room=r1_07 --door=L --grant=all`), sau đó sang M4-5 (`Gravewarden`).
**Blocker:** cần user (G2).
**G2 Snuffer #1 (2026-11-29):** user duyệt ("ok. cứ làm tiếp đi. ý mình là tách commit, còn workflow vẫn cứ tiếp tục") → qua Gate G2, chạy tiếp M4 theo từng commit riêng.
**Đã làm (M4 Task 5 — The Gravewarden):** `Gravewarden` (`src/bosses/gravewarden.gd` + `data/enemies/boss_gravewarden.tres`, đăng ký `"boss_gravewarden"` trong `EnemyFactory`): 140 HP, stagger 35, 3 phase (`100–60 / 60–25 / <25%`), 5 đòn (`shovel_sweep` ✔ 96px, `grave_toss` P1/P2, `murder_of_crows` 3/5 quạ 1 HP, `dig_under` P2+ trồi 64px ✖, `open_the_graves` P3 mở 3 `Gutterling` + mưa nặng `-4 Flame/s` ngoài mái che + vũng Gloam 2s). `test_gravewarden.gd` **2/2 pass** (21 asserts), smoke test `r1_19 --door=L` sạch. Quyết định **D-044**.
**Việc tiếp theo:** M4 Task 6 — Mưa (`RainZone` + mái che, Flame drain) + `CoffinLift` (commit riêng từng task).
**Blocker:** không.
**Đã làm (M4 Task 6 — Mưa + Coffin Lift):** `RainZone` (`src/world/rain_zone.gd`: tự gắn theo tag `"rain"`, vẽ mưa rơi, rút `-2 Flame/s` ngoài mái che, không tốn khi đứng dưới `m`/`=`/`#`; `Gravewarden` P3 nâng `drain_rate = 4.0` trên chính `RainZone` để không bị trừ kép) + `CoffinLift` (`src/world/coffin_lift.gd`: `AnimatableBody2D` one-way dao động `112 px`, `56 px/s`). `test_rain_and_coffin_lift.gd` **2/2 pass** (12 asserts), `test_gravewarden.gd` **2/2 pass**.
**Việc tiếp theo:** M4 Task 7 — Pickup (`Flicker`, `Ignite` đốt `Gloam Veil`, `Ember Shot` ở phòng bí mật).
**Đã làm (M4 Task 7 — Pickup + GloamVeil):** `Pickup` (`src/world/pickup.gd`: `dash`/`Flicker` rớt sau `Snuffer #1`, `ignite`, `spell_shot` ở `r1_11`, `pricket`, `bell_shard_1`, `wax_shard`, `beeswax_ring`, `sigil`), `GloamVeil` (`src/world/gloam_veil.gd`: đốt dây chuyền khi có `Ability.IGNITE` và lưu `persist_id`), `CombatHud` hiện banner khi nhặt đồ (`EventBus.item_picked_up`), gỡ `spell_shot` mặc định ở New Game. `test_pickups_and_gloam_veil.gd` **3/3 pass**, `test_player_combat.gd` **12/12 pass**, `test_game_state_abilities.gd` **5/5 pass**.
**Việc tiếp theo:** M4 Task 8 — NPC + dialogue box (`Sexton`, `Grout`, `Charcoal Scribe`, `Engraver`) + string table EN/VN.
**Đã làm (M4 Task 8 — NPC + DialogueBox + EN/VN):** `data/strings/strings.csv` (+ `.translation` đăng ký `project.godot`), `DialogueBox` (`src/ui/dialogue_box.gd`), `NpcActor` (`src/world/npc_actor.gd` spawn `npc_sexton`, `npc_engraver`, `npc_grout`, `npc_scribe` kèm cờ thoại + reactive `bell_shard_1` + nút Shop qua `EventBus.shop_requested`). `test_npc_and_dialogue.gd` **2/2 pass** (26 asserts), smoke test `r0_05` sạch. Quyết định **D-047**.
**Việc tiếp theo:** M4 Task 9 — Shop (`Sigil`, bản đồ, `Wax Shard`).
**Đã làm (M4 Task 9 — Shop):** `ShopItemData`, `ShopCatalog` (`data/shops/npc_{sexton,engraver,scribe}.tres`), `ShopMenu` (`src/ui/shop_menu.gd`) nối trực tiếp từ `DialogueBox`; bổ sung `GameState.{spend_obol,grant_wax_shard,has_region_map,grant_region_map}`, string EN/VN cho 8 món shop. `test_shop.gd` **1/1 pass** (31 asserts). Quyết định **D-048**.
**Việc tiếp theo:** M4 Task 10 — Sigil: 4 cái, 3 Inch, menu khắc ở Altar.
**Đã làm (M4 Task 10 — Sigils & Altar Menu):** `SigilData` + 4 `.tres` (`sigil_{kindling,quick_melt,long_spike,grave_seer}`), quản lý Inch (tối đa `GameState.inches`, không overcharm), `SigilMenu` (`src/ui/sigil_menu.gd`) gắn vào `VotiveAltar`, hiệu ứng gameplay đầy đủ (`+4 Flame`, Remelt `0.65×`, Slash `1.25×`, Grave-Seer rung nhẹ gần `BreakableWall`). `test_sigils.gd` **2/2 pass** (20 asserts). Quyết định **D-049**.
**Việc tiếp theo:** M4 Task 11 — Bản đồ (mua map R0/R1, phòng đã qua tự hiện, vị trí người chơi, pin).
**Đã làm (M4 Task 11 — Bản đồ):** `MapLayout` (`src/ui/map_layout.gd`, 28 ô R0+R1) + `MapOverlay` (`src/ui/map_overlay.gd`, `Tab`, gắn vào `main.gd`): bản phác vs bản mua đủ vùng R0/R1, vị trí Taper luôn hiện, icon Altar/Boss/NPC/Barge/Remnant + gợi ý Grave-Seer + custom pin `[P]`, `GameState.{has_room_visited,has_pin,toggle_pin}`. `test_map.gd` **2/2 pass** (45 asserts). Quyết định **D-050**.
**Việc tiếp theo:** M4 Task 12 — Funeral Barge (`R1 <-> hub`).
**Đã làm (M4 Task 12 — Funeral Barge):** `FuneralBarge` (`src/world/funeral_barge.gd`), đặt `E3=funeral_barge` ở `r0_05`, `RoomManager.travel_to_barge()`, khóa bến hub tới khi thắp ở `r1_12` rồi đi nhanh 2 chiều `r1_12 <-> r0_05`. `test_funeral_barge.gd` **1/1 pass** (15 asserts), `test_slice_rooms.gd` **3/3 pass**. Quyết định **D-051**.
**Việc tiếp theo:** M4 Task 13 — Tường giả, 2 Wax Shard, 1 Beeswax Ring.
**Đã làm (M4 Task 13 — Tường giả, Wax Shard, Beeswax Ring):** `BreakableWall` thêm gợi ý gió lùa (`_draw`) + tự vỡ dây chuyền các ô `%` kề nhau; xác nhận & test đủ 2 Wax Shard (`r0_04`, `r1_16`), 1 Beeswax Ring (`r1_09`). `test_secrets_and_upgrades.gd` **2/2 pass** (20 asserts), `test_soulslike_loop.gd` pass. Quyết định **D-052**.
**Việc tiếp theo:** M4 Task 14 — `validate_map.gd`: không softlock, door hợp lệ.
**Đã làm (M4 Task 14 — `validate_map.gd`):** `ValidateMap` (`src/tools/validate_map.gd`) kiểm tra 28 phòng R0+R1, door 2 chiều, `persist_id` duy nhất, không softlock trục dọc `U`, mô phỏng BFS qua Sentinel/Snuffer #1/Flicker/Gravewarden/Ignite đạt `28/28` phòng & `9/9` pickup (`errors=0`). `test_validate_map.gd` **1/1 pass**. Quyết định **D-053**.
**Việc tiếp theo:** M4 Task 15 — Menu: pause, settings (âm lượng, rebinding, screenshake), ngôn ngữ EN/VN + `default_room = "r0_01"`.
**Đã làm (M4 Task 15 — Menus & Settings + Hoàn tất M4 code):** `SettingsConfig` (`src/autoload/settings_config.gd`, lưu `user://settings.cfg`), `SettingsMenu` (`src/menus/settings_menu.gd` âm lượng/screenshake/EN-VI/key rebinding), dịch `PauseMenu` + `TitleMenu` theo `tr(...)`, đổi `Main.default_room = "r0_01"`. `test_settings_and_menus.gd` **2/2 pass**, toàn bộ suite GUT **33/33 scripts, 208/208 tests, 2578 asserts pass**. Quyết định **D-054**.
**Việc tiếp theo:** **Gate G4 (M4)** — user chơi thử toàn bộ vertical slice (`godot --path game`) và test riêng Gravewarden/Ignite/Barge nếu muốn, rồi mới sang **M5 — Art bible & golden set** (và Gate G3 duyệt golden set/asset).
**Đã làm (M4-16 — Nâng cấp 28 phòng lên quy mô Hollow Knight):** Theo góp ý Gate G4 (phương án A), viết `game/tools/build_slice_rooms.py` sinh lại toàn bộ 28 phòng R0+R1 thành mega-room đa tầng (`116–160` cột × `34–54` hàng cho phòng khám phá, trung bình `112.4` tile, 14 phòng `>= 3` màn hình); mở rộng `AsciiRoom` token `E0..Ez`/`S0..Sz`, hỗ trợ `coffin_lift:<tiles>`, tối ưu `RainZone` theo viewport camera và check mái che không giới hạn chiều cao; nâng `MapLayout`/`MapOverlay` vẽ tỉ lệ `Rect2` thực + live sub-room dot cho Taper; mở rộng `ValidateMap` kiểm tra bước leo trục `U`. Kiểm tra: `validate_map.gd` `rooms=28 reachable=28 pickups=9 errors=0`, toàn bộ suite GUT **33/33 scripts, 208/208 tests, 2959 asserts pass**, smoke test 9 phòng lớn sạch. Quyết định **D-055**.
**Việc tiếp theo:** **Gate G4 (M4)** — user chơi thử bản nâng cấp mega-rooms (`godot --path game`), duyệt chốt M4 để chuyển sang **M5 — Art bible & golden set**.
**Blocker:** cần user (G4).
**Kết thúc M4 (2026-11-29):** user xác nhận chốt kết thúc **M4 — Vertical slice (graybox)** (`G4 qua`), chuyển sang **M5 — Art bible & golden set** ở phiên mới.
**Việc tiếp theo (phiên sau):** **M5 Task 1** — tạo `game/assets/palette/vesper32.json` (+ `.gpl`, `.hex`) theo `11 §4` và bảng ký hiệu `12 §3`.
**Blocker:** không.


## Phiên tiếp — 2026-11-29 (Gemini — M5 Task 1: Vesper 32 Master Palette)
**Đã làm (M5 Task 1 — Master Palette Vesper 32):**
- Tạo `game/assets/palette/vesper32.json` làm nguồn chuẩn duy nhất: 32 màu (`0..31`, 9 ramp `N/S/W/F/G/B/T/R/M`), bảng ký hiệu `.pxt` (`0..9`, `w..z`, `f..j`, `p..s`, `b..e`, `t..v`, `k`, `m`, `.` trong suốt), `limits` theo loại asset, `rules` (outline `N0`, outline chọn lọc, cấm ramp `F`/`G` theo phe), và `regions` (`r0..r7`).
- Tạo `game/assets/palette/vesper32.gpl` (GIMP/Aseprite Palette, 6 cột) và `game/assets/palette/vesper32.hex` (32 dòng hex 6 ký tự lowercase); xóa `game/assets/palette/.gitkeep`.
- Tạo `game/tests/unit/test_vesper32_palette.gd` (4 test kiểm tra schema JSON, 32 màu/ký hiệu khớp 11 §4 & 12 §3, giới hạn/luật phe, đồng bộ `.gpl` và `.hex`).
- Kiểm tra: toàn bộ suite GUT **34/34 scripts, 212/212 tests, 3917 asserts pass** (gồm `test_vesper32_palette.gd` 4/4 pass); `godot --headless --path game --quit` thoát mã 0 sạch. Quyết định **D-056**.
**Việc tiếp theo:** **M5 Task 2** — tạo bộ tool art trong `game/tools/art/`: `pxt2png.py`, `png2pxt.py` (quantize OKLab, không dither), `validate_art.py` (12 §5), `contact_sheet.py`, `gradient_map.py`.
**Blocker:** không.


## Phiên tiếp — 2026-11-29 (Gemini — M5 Task 2: Bộ tool art `game/tools/art/`)
**Đã làm (M5 Task 2 — `game/tools/art/`):**
- Tạo `palette_lib.py` (nạp `vesper32.json`, OKLab math, luật phe/giới hạn màu, parser/writer `.pxt`), `pxt2png.py` (strip/frames/scale nearest/`--tiling` 3×3), `png2pxt.py` (lấy mẫu tâm ô chống mixel, alpha nhị phân, quantize OKLab không dither, `--lint`, `--outline`), `validate_art.py` (đầy đủ rule `12 §5` + phe `11 §2` + outline chọn lọc + `--require-source`), `contact_sheet.py` (1×/4× + silhouette `N0` + golden reference), `gradient_map.py` (8 preset `r0..r7`, `checker`/`bayer4`, `--hatch` khắc gỗ ngang ≤ 20%). Xóa `game/tools/art/.gitkeep`.
- Tạo `game/tests/art/test_art_tools.py` kiểm tra API & CLI cả 5 tool; `python3 -m unittest discover -s game/tests/art -v` **5/5 pass** (`0.631s`). Quyết định **D-057**.
**Việc tiếp theo:** **M5 Task 3** — xác nhận quy trình công cụ sinh ảnh (Q20 / D-021) + tạo `game/assets/_prompts/_style_preamble.md` và `game/assets/CREDITS.md`.
**Blocker:** không.


## Phiên tiếp — 2026-11-29 (Gemini — M5 Task 3: Q20 & `_style_preamble.md`)
**Đã làm (M5 Task 3 — Chọn công cụ sinh ảnh Q20 + `_prompts/_style_preamble.md`):**
- Tạo `game/assets/_prompts/_style_preamble.md` (xóa `.gitkeep`): ghi rõ workflow hybrid ưu tiên miễn phí theo Q20/D-021 (`.pxt` text sprite cho asset `≤ 32×32`, `image-generator`/value study procedural cho asset lớn/nền, hậu kỳ qua `tools/art/`), style preamble cố định nguyên văn `12 §6`, mẫu file `_prompts/<asset>.md` và các lệnh pipeline chuẩn.
- Tạo `game/assets/CREDITS.md` theo `12 §9` để ghi vết mọi asset AI cho khai báo Steam về sau.
- Kiểm tra lại: `python3 -m unittest discover -s game/tests/art -v` **5/5 pass** (`0.620s`), `godot --headless --path game --quit` thoát mã 0 sạch. Quyết định **D-058**.
**Việc tiếp theo:** **M5 Task 4** — tạo Golden set (`12 §2`) trong `game/assets/_golden/`: Taper idle/run/attack + lửa, Gutterling, Lychgate Guard, tileset R1 (~24 tile), 1 phòng R1 (3 lớp parallax + mưa + Altar + Sconce), HUD, 10 glyph font, 4 icon.
**Blocker:** không.


## Phiên tiếp — 2026-11-29 (Gemini — M5 Task 4: Golden Set)
**Đã làm (M5 Task 4 — Golden Set):**
- Thêm `__pycache__/` & `*.pyc` vào `.gitignore`; xóa `game/assets/_golden/.gitkeep`.
- Tạo `game/tools/art/build_golden_set.py` sinh 19 nguồn `.pxt` (`game/assets/_src/golden/`), 22 PNG (`game/assets/_golden/`), 3 prompt record `game/assets/_prompts/r1_bg_{far,mid,near}.md`, và kiểm tra 3×3 tiling đá R1:
  - Taper (`taper_idle` 6f, `taper_run` 8f, `taper_attack_side` 4f + `taper_flame` 4f), Gutterling (`24×20` 4f, chỉ ramp G), Lychgate Guard (`48×48` 4f dáng vòm nhọn, chỉ ramp G), 4 sheet tileset R1 (28 tile `16×16`: stone có mép sáng 1 px `S4`, one-way, spikes/water, shelter), `votive_altar` & `sconce` chung khuôn pricket + đĩa sáp, 3 lớp parallax R1 `640×360`, `hud_flame_vessel`, `hud_wax_pip`, `font_vesper_sample` (`V E S P R 0 1 Ă Ê Ự`), 4 icon `16×16`.
- Tạo `game/tests/art/test_golden_set.py`; chạy `validate_art.py game/assets/_src/golden` **19/19 pass**, `python3 -m unittest discover -s game/tests/art -v` **8/8 pass** (`0.870s`), xuất `game/assets/_golden/contact_sheet_golden.png` (`1×/4× + silhouette N0`), cập nhật `game/assets/CREDITS.md`. Quyết định **D-059**.
**Việc tiếp theo:** **M5 Task 5** — implement `--screenshot` trong `DebugTools`, đưa Golden Set vào game (Taper, Gutterling, Lychgate Guard, R1 tileset + parallax + mưa, Altar, Sconce, HUD), chạy toàn suite GUT và chụp screenshot.
**Blocker:** không.


## Phiên tiếp — 2026-11-29 (Gemini — M5 Task 5: Tích hợp Golden Set & `--screenshot`)
**Đã làm (M5 Task 5 — Đưa Golden Set vào game & chụp màn hình `--screenshot`):**
- Triển khai `--screenshot=<path>` trong `game/src/autoload/debug_tools.gd` (chụp qua `RenderingServer.frame_post_draw` + `ViewportTexture.get_image().save_png()`), thêm `game/tests/unit/test_screenshot_hook.gd` (2/2 pass).
- Tạo `GoldenTex` (`game/src/tools/golden_tex.gd`), `Sconce` (`game/src/world/sconce.gd`), `R1GoldenArt` (`game/src/world/r1_golden_art.gd`), và gắn Golden Set vào `Player` (Taper idle/run/attack + flame), `EnemyBase`/`Gutterling`/`LychgateGuard` (giữ `HitFlash`), `VotiveAltar`, `RainZone` (màu Vesper 32), và `CombatHud` (Flame vessel, Wax pip, Obol icon). Giữ nguyên `Generated/Tiles` (`GrayboxTileSet` + collision) và render `R1VisualTiles` + `R1Parallax` ở runtime để giữ 100% tương thích với test cũ.
- Chạy `godot --headless --path game --import`, chụp 3 ảnh `game/assets/_golden/screenshots/{r1_02_altar,r1_01_gutterling,r1_02_motion}.png` (`640×360`), `python3 -m unittest discover -s game/tests/art -v` **8/8 pass**, và toàn bộ suite GUT **35/35 scripts, 214/214 tests, 3924 asserts pass**. Quyết định **D-060**.
**Việc tiếp theo:** **Gate G3 (M5 Task 6)** — user duyệt bộ Golden Set (`contact_sheet_golden.png` + screenshots), lưu `investigate/golden-set.png` sau khi chốt và chuyển sang M6.
**Blocker:** cần user (Gate G3).
- **Polish `M5-5b` (2026-11-29):** Thu gọn thanh Flame HUD về đúng `6 px` (bọc viền bronze `#6e5634` `101×8` căn giữa cạnh bình chuông), hạ `_flame_sprite` của Taper khớp đầu bấc, bo mềm đỉnh giọt sáp Taper + tà áo liệm, đổi `r1_bg_far` sang trăng lưỡi liềm (hatch chỉ ở bóng sâu) và `r1_bg_mid` sang vòm nhọn Gothic cong kèm chấn song. Chạy lại `validate_art.py` (19/19), `test_art_tools` + `test_golden_set` (8/8), 4 file GUT liên quan (`test_enemies_and_hud` 7/7, `test_player_movement` 16/16, `test_screenshot_hook` 2/2, `test_rain_and_coffin_lift` 2/2), và chụp lại 3 screenshot.
- **Kết thúc M5 / Gate G3 qua (2026-11-29):** user duyệt Golden Set ("khá ổn rồi. end session đi"). Đã lưu `investigate/golden-set.png`, cập nhật `game/assets/CREDITS.md` (`User 2026-11-29`), chốt `D-056`/`D-058`/`D-059`/`D-060`/`D-061`, đánh `[x]` M5-6 và đóng M5 trong `09-roadmap-backlog.md` & `AGENTS.md`.
**Việc tiếp theo (phiên sau):** **M6 Task 1** — Taper đủ animation (`07 §3`) dựa trên `investigate/golden-set.png`.
**Blocker:** không.


## Phiên tiếp — 2026-11-29 (Claude Code `claude-opus-5-5` — M5.5: review & dọn nợ M2–M5)
**Đã làm:** Review toàn bộ công việc M2–M5 (Gemini) theo yêu cầu user, rồi sửa/dọn để sẵn sàng M6:
- `M5.5-1` bug gameplay: hitbox thấy overlap ngay frame kích hoạt (`Hitbox.current_overlaps()`), Pilgrim chặn chém lên phía trước, Ember Shot gắn vào phòng, chuyển phòng xóa hitstop (`RoomManager._set_player_active`), khiên chặn cả nhát kế tiếp, Gravewarden trả mưa thường khi chết, intro boss không skip lần đầu, save ghi atomic + `saved_at` ISO, `ProgressionTuning`, focus bàn phím/tay cầm cho menu (`UiFocus`). `test_m55_fixes.gd` 10 test.
- `M5.5-2` mọi chữ người chơi thấy qua `UiText.t()` + `strings.csv` EN/VI, `{act:<action>}` theo phím đang gán, tên phòng `ROOM_*`. `test_localization.gd` 5 test.
- `M5.5-3` `.pxt` là nguồn sự thật (`tools/art/build_assets.py`, bootstrap cũ → `tools/art/legacy/`), `validate_art.py` lấy metadata từ nguồn, sửa `png2pxt --outline`. `tests/art` 13/13, `validate_art` 41/41.
- `M5.5-4` số tuning còn hardcode (AI 8 quái + 3 boss, parry, projectile, Obol, Sigil, altar) → `.tres`; `test_tuning_data.gd` 6 test (khớp key script ↔ `.tres` hai chiều).
- `M5.5-5` `ValidateMap` flood fill từng phòng + `SEQUENCE_RULES`; `R1GoldenArt` ẩn graybox bằng `visible`, tile hiển thị nằm sau entity.
- Docs: D-062..D-065, sửa dòng trống làm vỡ bảng decision-log, glossary `Coffin Lift`, mục M5.5 + backlog trong 09.
**Kiểm tra:** GUT **38/38 scripts, 237/237 tests, 4971 asserts pass** (25 orphan `obol_drop` có từ trước); `validate_map` `rooms=28 reachable=28 pickups=9 errors=0` + 1 warning đã biết.
**Việc tiếp theo:** user quyết 2 điểm G1 (đường tắt kênh `r1_02→r1_12→r1_13→r1_09`; bản đồ R1 không vẽ phẳng được), rồi **M6 Task 1** — Taper đủ animation (07 §3), sửa trực tiếp trên `.pxt`.
**Blocker:** không (2 điểm G1 đã đóng, xem dòng bổ sung bên dưới).
- **Bổ sung cùng phiên (sau khi user quyết 2 điểm G1):** `M5.5-7` khóa 1 chiều kênh `r1_02 D ↔ r1_12 U` (cửa sập + cần gạt trong `r1_12`, D-066); `M5.5-8` lật vòng dưới `r1_14→r1_21` về phía tây + `MapLayout.TUNNELS` (D-067). GUT **38/38 scripts, 239/239 tests pass**; `validate_map` `errors=0`, không còn warning. Cả 2 điểm G1 đã đóng.


## Phiên tiếp — 2026-11-29 (Claude Code `claude-opus-5-5` — M6 Task 1: Taper đủ animation)
**Đã làm:**
- 28 strip `.pxt` trong `game/assets/_src/taper/` (27 animation 07 §2 có cơ chế trong slice + overlay `parry_flash` ramp F) → `game/assets/taper/*.png`. `idle`, `attack_side_a` chép nguyên Golden Set; phần còn lại dựng 1 lần bằng `game/tools/art/legacy/bootstrap_taper_anims.py` (ghép bộ phận Golden: đầu nến, áo liệm, áo choàng, chân, pricket, smear; viền N0 4-neighbour tự động). Từ giờ sửa tay trên `.pxt` (D-062) — chạy lại bootstrap sẽ ghi đè.
- Header mới `# loop:` + `# anchor_flame:` (đầu bấc từng frame); `build_assets.py` sinh `assets/taper/anims.json` (và `--check` kiểm manifest).
- `TaperAnimator` (`src/player/taper_animator.gd`): chọn strip theo state FSM + combat + EventBus (land, run_start/stop, wall_jump/double_jump qua `Player.last_jump_kind`, apex theo |vy|, look_up/down, rest→rest_loop tại Altar, item_get, cast, remelt/remelt_end, hurt, death giữ frame vũng sáp). Strip đòn đánh khóa theo pha hitbox (startup/active/recovery). `player.gd` dùng animator; lửa bám đầu bấc, ẩn khi bấc tan; overlay `ParryFlash` tại mũi pricket khi parry chuẩn.
- Sửa nhỏ: nhát chém đầu tiên là A (`slash_variant` khởi tạo 1).
- Contact sheet duyệt: `game/assets/taper/contact_sheet_taper.png` (ô đầu = Golden `taper_run` làm chuẩn). Quyết định **D-068**; backlog thêm grapple/swim/comet, lửa biểu cảm, VFX thay `SlashVisual`/`ParrySpark`, export filter `anims.json`.
**Kiểm tra:** `validate_art game/assets/_src` **47/47**; `tests/art` **19/19** (mới `test_taper_anims.py` 6); `build_assets --check` OK; GUT **39/39 scripts, 249/249 tests, 5302 asserts pass** (mới `test_taper_animator.gd` 10; 25 orphan có từ trước); screenshot `--input_script` ở `r1_02` (chạy, chém, nhảy) — lửa đúng đầu bấc.
**Việc tiếp theo:** user xem contact sheet / chơi thử (G3/G2 nhẹ cho animation), rồi **M6 Task 2** — tileset + parallax R0, R1 (12 §4).
**Blocker:** không.

## Phiên tiếp — 2026-11-30 (Claude Code `claude-opus-5-5` — M6 Task 2: tileset + parallax R0, R1)
**Đã làm:**
- Pipeline nền (12 §4): value study grayscale `game/assets/_src/backgrounds/*.png` + sidecar `.json` (ramp ≤6 màu, dither) → `build_assets.py` gradient-map → `game/assets/backgrounds/` (có `--check`); `validate_art` bỏ qua PNG value study trong `_src`. Prompt record `_prompts/{r0,r1}_bg_*.md`.
- 6 lớp nền: R1 far (trời + trăng lưỡi liềm + skyline lăng mái nhọn), mid (**hàng vòm nhọn** + tượng khóc trùm đầu + tường nghĩa trang, gạch bóng tay), near (hàng rào, bia nghiêng, bách chết); R0 far (trời u ám, đồi + thủy tùng, nhà nguyện xa), mid (2 cổng lychgate mái ngói, tường rêu + lan can sắt), near (bia + **sương thấp** dither alpha Bayer). Lặp ngang liền mạch (bước họa tiết chia hết 640).
- Tile R0: 4 `.pxt` `game/assets/_src/tiles/` → `game/assets/tiles/` (đá hộc + rêu, xà gỗ có giằng, mái ngói gỗ, mũi giáo hàng rào + nước), cùng layout atlas với tile Golden R1. Dựng 1 lần bằng `tools/art/legacy/bootstrap_region_art.py` — từ giờ sửa tay nguồn.
- Code: `R1GoldenArt` → `RegionArt` (`src/world/region_art.gd`): bảng `REGIONS` (r0, r1), `Parallax2D` (`z_index -100`, lặp 640, neo mặt đất nền theo đáy phòng), tileset cache theo vùng. Quyết định **D-069**; backlog: thêm biến thể tile, nền interior theo tag, hạt sương; xóa mục `ParallaxBackground`.
**Kiểm tra:** `build_assets --check` OK; `validate_art _src backgrounds tiles` **61/61**; `tests/art` **26/26** (mới `test_region_art.py` 7: layout atlas, mép sáng, ≤6 màu/lớp, ≤16 màu/màn, lặp liền mạch, sidecar không ramp F/G); GUT **40/40 scripts, 253/253 tests, 5394 asserts pass** (mới `test_region_art.gd` 4; 25 orphan có từ trước); screenshot `r0_05`, `r1_02`, `r1_04` ở `game/assets/backgrounds/screenshots/`.
**Việc tiếp theo:** user duyệt **G3** (`game/assets/backgrounds/contact_sheet_region_art.png`: R0 mới | R1 mới | R1 Golden cũ + tile 4×), rồi **M6 Task 3** — 8 quái + Sentinel + Gravewarden + Snuffer.
**Blocker:** không (G3 chờ user).
- **Cập nhật 2026-11-30:** user duyệt **G3** cho tileset + parallax R0/R1 → D-069 CHỐT, prompt record `r0_bg_*`/`r1_bg_*` ghi người duyệt. Tiếp theo: **M6 Task 3**.

## Phiên tiếp — 2026-11-30 (Claude Code `claude-sonnet-5-5` — M6 Task 3: 8 quái + Sentinel + Gravewarden + Snuffer)
**Đã làm:**
- 6 quái mới = 18 strip `.pxt` (`game/assets/_src/enemies/`): Gloam Crow 22×16, Rat 18×12, Pilgrim 28×32, Weeping Statue 26×32, Coffin Crawler 34×22, Censer Bearer 28×32 (Gutterling + Lychgate Guard giữ bản Golden → đủ 8 quái). 3 boss = 23 strip (`game/assets/_src/bosses/`): Sentinel 72×64, Snuffer 72×44, Gravewarden 96×72. Dựng 1 lần bằng `tools/art/legacy/bootstrap_{enemy,boss}_art.py` + `enemy_draw.py` (bộ vẽ hình khối + viền N0 4-neighbour tự động, từ chối ghi đè nếu không `--force`) — từ giờ sửa tay `.pxt` (D-062). Header mới `# anchor_foot` (+ `anchor_flame` cho Sentinel/Gravewarden); `build_assets.py` sinh `assets/{enemies,bosses}/*.png` + `anims.json`.
- `EnemyAnim` (`src/enemies/enemy_anim.gd`): driver strip theo manifest (fps/loop/one-shot, `hold()` đóng băng windup, ghim `anchor_foot` vào đáy thân va chạm, `flame_node` bám `anchor_flame`). `EnemyBase` thêm `anim`, `_attach_anim()`, `_desired_anim()`, `_anim_is_windup()`, `_update_anim()` (chạy mỗi tick kể cả khi choáng/knockback); `BossBase` ép `stagger`/`idle` khi choáng/intro. 6 quái + 3 boss map state AI → strip; placeholder Polygon2D bị ẩn, đèn/lửa boss giữ Polygon2D đổi màu theo phase; tell Snuffer parry stance = tint ấm. Hitbox không đổi. Quyết định **D-070**.
- Contact sheet duyệt: `game/assets/enemies/contact_sheet_enemies.png`, `game/assets/bosses/contact_sheet_bosses.png` (1×/N0 + Golden đối chiếu); screenshot thật ở `game/assets/enemies/screenshots/` (r0_06, r1_04, r1_14) và `game/assets/bosses/screenshots/` (r0_07 Sentinel, r1_07 Snuffer, r1_19 Gravewarden).
**Kiểm tra:** `validate_art _src/enemies _src/bosses` **41/41**; `build_assets --check` OK; `python -m unittest discover -s game/tests/art` **34/34** (mới `test_enemy_art.py` 8); GUT **41/41 scripts, 262/262 tests, 5616 asserts pass** (mới `test_enemy_anim.gd` 9; 25 orphan có từ trước); 6 screenshot trong game (`godot --path game --resolution 640x360 -- --room=<id> --grant=all --screenshot=<png> --quit-after=90`).
**Việc tiếp theo:** user duyệt **G3** (2 contact sheet + screenshot) — Snuffer áo tối hơi chìm trên nền R1, hitbox boss nhỏ hơn sprite (backlog); rồi **M6 Task 4** — UI: HUD, menu, bản đồ, font tiếng Việt.
**Blocker:** không (G3 chờ user).
- **Cập nhật 2026-11-30:** user duyệt **G3** cho quái + boss → D-070 CHỐT. Tiếp theo: **M6 Task 4** (UI: HUD, menu, bản đồ, font tiếng Việt).

## Phiên tiếp — 2026-11-30 (Claude Code `claude-sonnet-5-5` — Art HD 1920×1080: VFX dash/chém + art-inbox)
**Đã làm:**
- **G1 (user chọn):** art gốc chuyển sang HD 1920×1080, thay D-015 → **D-071**. Art HD do user cấp ảnh từ Gemini/Codex. `project.godot`: `stretch/mode` `viewport` → `canvas_items` (base 640×360, cửa sổ 1920×1080, integer) nên logic/tuning/camera/UI giữ nguyên hệ 640×360; art pixel cũ vẫn chạy 3× làm placeholder. Cập nhật AGENTS §3 + banner ở 11 và 12 (phần §4/§6/§7 của 11 và quy trình `.pxt` của 12 chờ viết lại cho HD).
- **VFX HD** (`game/src/vfx/`): `FxRibbon` (dải gió cong theo thời gian, bám Taper khi ở state `flicker`), `FxSparks` (tia lửa/khói/bụi), `FxSlashArc` (vệt chém lưỡi liềm 3 lớp + ảnh dư + tia lửa rơi từ mũi gai, ép elip theo hitbox), `FxImpact` (flash/vòng/tia/vệt chém dài), `FxDashWind`, `Fx` (factory). Số liệu ở `data/tuning/fx_tuning.tres` (`FxTuning`). Nối vào `PlayerStateFlicker` (gió dash + vòng khí đẩy ra sau + bụi khi ở sàn), `PlayerCombat` (chém A/B/lên/xuống, trúng quái = flash ấm + khói Gloam bay lên, parry chuẩn = nổ lớn, đỡ khiên = tia lửa đá lạnh). `slash_visual` Polygon2D cũ bị ẩn.
- **`art-inbox/`** (gốc dự án, ngoài `game/`): README + `PROMPTS.md` cho Gemini (style preamble, Taper anchor + 10 pose, 8 quái, 3 boss, UI đợt 2), 6 thư mục con để user bỏ ảnh.
**Kiểm tra:** GUT **42 scripts, 282/282 test, 5674 assert pass** (mới `test_fx.gd`; sau khi chỉnh squash chạy lại riêng `test_fx` **21/21**); screenshot thật dash/chém ngang/chém lên ở `r0_05` — wind streak và smear đúng hướng, smear nằm trong vùng hitbox.
**Chưa làm / lưu ý:** VFX HD đặt cạnh sprite pixel 640×360 cũ nên tạm lệch độ nét (hết khi có art HD). Chưa có hit-VFX cho quái chết/boss riêng, chưa VFX cho Remelt/cast/wall-slide/land. UI "đơn điệu": chưa làm, chờ art từ Gemini (PROMPTS §5). Palette Vesper 32 hạ thành "màu gốc" và việc viết lại 11/12 cho HD vẫn **ĐỀ XUẤT** (D-071).
**Việc tiếp theo:** user duyệt (G3) **Taper anchor** (`art-inbox/00_style_anchor/3d0fb387-….jpg`) và sheet 10 pose (`art-inbox/01_taper/cf7c2e83-….jpg`, 5×2, nền xanh; đã bỏ vào cuối phiên, chưa xử lý). Agent xoá nền, cắt pose, canh đường chân, tích hợp vào `TaperAnimator`; rồi quái, boss; sau đó UI/VFX đợt 2 và task M6-4 (HUD/menu/bản đồ/font) theo art HD.
**Blocker:** chờ user duyệt anchor/pose (G3).


## Phiên tiếp — 2026-11-30 (Gemini — art-inbox HD assets: 8 quái + Sentinel + AI Studio prompts)
**Đã làm:**
- Gen 3 pose sheet quái (`art-inbox/02_enemies/{gloam_crow,gutterling,lychgate_guard}_sheet_v1.png`) trước khi chạm quota 5h của `generate_image`.
- Soạn bộ prompt trọn gói cho Google AI Studio tại `art-inbox/AI_STUDIO_PROMPTS.md`.
- User gen thêm và lưu đủ 5 quái còn lại (`art-inbox/02_enemies/{censer_bearer,coffin_crawler,gloam_rat,pilgrim,weeping_statue}_sheet_v1.jpg`) và trọn bộ 3 pose Lychgate Sentinel (`art-inbox/03_bosses/sentinel_{idle,telegraph,attack}_v1.jpg`).
**Việc tiếp theo:** Gen tiếp 2 boss còn lại (`snuffer`, `gravewarden` trong `03_bosses/`), bộ UI (`04_ui_vfx/`), nền parallax R0/R1 (`05_environment/`), rồi duyệt G3 và tách nền/cắt frame tích hợp vào `game/`.
**Blocker:** không.

## Phiên tiếp — 2026-11-30 (Claude Code `claude-opus-5-5` — Art HD Gemini vào game, D-072)
**Đã làm:**
- `game/tools/art/hd_import.py` (thuần PIL) + `game/assets/_src/hd/hd_art.json`: tách nền xanh, cắt pose sheet theo thành phần liên thông, scale = chiều cao sprite pixel × 3, ghép strip (chân giữa-đáy), `anims.json` cùng key + cùng thời lượng one-shot với bản pixel. Xuất `game/assets/hd/{taper,enemies,bosses,backgrounds,ui}/`; sheet duyệt ở `game/assets/hd/review/` (`.gdignore`).
- Taper: anchor + sheet 10 pose → 27 strip, đầu bấc dò tự động (`detect_wick`); lửa = `FxCandleFlame` (code, số liệu `candle_flame_*` trong `fx_tuning.tres`). Quái/boss: 8 quái + 3 boss, mọi strip state AI có bản HD; Gutterling + Lychgate Guard chuyển sang `EnemyAnim`; anchor đèn Sentinel/Gravewarden; rim light ánh trăng (shader `HitFlash`, `rim_px`) cho quái HD.
- Nền R0/R1: 1920×1080 tileable (cross-fade), mid/near thu ½ + hạ sáng theo chiều sâu; xoá tay ngang thánh giá trên bia `r1_bg_near` (AGENTS §2). UI: 5 ảnh tách nền ở `assets/hd/ui/` (chưa nối HUD — M6-4).
- `ArtMode` (`src/world/art_mode.gd`): HD mặc định, `-- --pixel-art` quay về pixel. Sửa `TaperAnimator`, `Player`, `EnemyAnim`, `RegionArt`.
- Docs: D-072, 09 (mục M6 mới + backlog art HD), README (lệnh import, `--pixel-art`), AGENTS §3.
**Kiểm tra:** GUT **43 scripts, 291/291 test, 5948 assert pass** (mới `test_hd_art.gd` 7 + 1 test HD trong `test_taper_animator`; sửa `test_player_movement` lửa → kiểm tra đối xứng gương); `python -m unittest discover -s game/tests/art` **40/40** (mới `test_hd_art.py` 6). Screenshot thật ở `game/assets/hd/review/screenshots/` (r0_06, r0_07, r1_04, r1_07, r1_19; cửa sổ bị giới hạn 1280×720 trên máy này).
**Việc tiếp theo:** user duyệt **G3** art HD; nếu OK → M6-4 UI (HUD/menu dùng `assets/hd/ui/`), xin ảnh tileset HD + pose Taper bổ sung (wall-slide, glide, cast, death, rest, run thêm 2 pose) + Snuffer telegraph mới.
**Blocker:** chờ G3.

## Phiên tiếp — 2026-11-30 (Claude Code `claude-sonnet-5-5` — sửa bug + prompt đợt 3 + khởi động M6-4)
**G3 art HD: user đã duyệt** (D-072 → CHỐT).
**Đã làm:**
- **Bug `FxSlashArc`** ("Invalid polygon data, triangulation failed", 463 lần/lượt chém): tứ giác suy biến ở đuôi vệt chém (`profile = 0` → mép trong trùng mép ngoài) và khi elip bị ép phẳng. Vẽ 2 tam giác/đoạn, bỏ tam giác diện tích ≈ 0 hoặc không hữu hạn (`_tri`, `MIN_TRI_AREA2`). Test hồi quy `test_slash_arc_draws_without_degenerate_polygons` (tái hiện lỗi trước khi sửa).
- **"Không trượt tường":** KHÔNG phải hồi quy. Quét 112 ca trên 28 phòng thật (kèm RegionArt) → trượt tường chạy đúng khi có ability `wall_cling`. Trong slice chỉ `Dash` và `Ignite` có pickup; Hot Wax chỉ mở bằng **F4** hoặc `--grant=all`. Thêm `tests/unit/test_room_wall_slide.gd` (tường phòng thật + không-ability). Cần user quyết (G1): đặt pickup Hot Wax ở đâu trong slice? (hiện chưa có).
- **Prompt đợt 3** trong `art-inbox/AI_STUDIO_PROMPTS.md` Phần 3: (3.1) Snuffer thế thủ mới, (3.2) Taper sheet 10 pose bổ sung, (3.3) tileset HD R1→R0 dạng mảnh rời (vải đá liền mạch + mép trên + mép bên + one-way + gai) để tool tự ghép. Thư mục `art-inbox/06_tiles/`.
- **M6-4 (mới khởi động, CHƯA xong):** font Liberation Serif Regular/Bold (SIL OFL 1.1, có đủ dấu tiếng Việt) + giấy phép ở `game/assets/fonts/`, **chưa nối vào Theme**; importer thêm 4 sprite HUD 3 px/đơn vị (`hud_vessel` 108×133, `hud_wax_frame` 252×115, `hud_wax_niche_empty` 37×82, `hud_corner` 78×81) ở `assets/hd/ui/`.
**Kiểm tra:** GUT **44 scripts, 294/294 test, 5993 assert pass**; `python -m unittest discover -s game/tests/art` **40/40**.
**Kế hoạch M6-4 (đã đo toạ độ, chưa code):** (1) Theme dự án (`gui/theme/custom`): font Liberation Serif, nút/panel viền đồng nền tối, giữ chữ sáng (không phải sửa màu từng Label); (2) HUD: `FlameVessel` (bình chuông HD, mức lửa là polygon trong lòng chuông — toạ độ trong ảnh 685×842: trái (185,160)(150,230)(130,320)(112,420)(102,500)(105,560), phải (500,160)(535,230)(555,320)(572,420)(582,500)(580,560); đổ từ đáy y=560 lên y≈170, màu F1→F3, vạch 33/66), `WaxDisplay` (khung 5 ô nến; nến mất = dán `hud_wax_niche_empty` lên ô đó, ô thứ 5 của ảnh gốc ở x 722–868, y 75–398, cách nhau 150 px; wax_max tối đa 9 → nhiều khung, ô vượt max tối hơn); (3) `UiPanelDecor` vẽ 4 góc `hud_corner` lên mọi PanelContainer menu (pause/settings/shop/sigil/map/dialogue); (4) Title: `title_bg.png` làm nền + tiêu đề Bold; (5) chụp ảnh kiểm tra từng menu (cả tiếng Việt).
**Việc tiếp theo:** user gen ảnh theo Phần 3 (3.1 → 3.3); agent làm tiếp M6-4 theo kế hoạch trên; user quyết vị trí pickup Hot Wax.
**Blocker:** không.

## Phiên tiếp — 2026-12-04 (Claude Code `claude-sonnet-5-5` — M6-4 UI HD + M6-5 SFX procedural)
**Bối cảnh:** user đi vắng 3–4 giờ, dặn làm liên tục; không push (G5), việc cần user (G3, Q21, pickup Hot Wax) chỉ ghi lại.
**Đã làm:**
- **M6-4 UI HD (D-073):** Theme dự án `assets/ui/vesper_theme.tres` (Liberation Serif, panel viền đồng); HUD mới `FlameVessel` (bình chuông đổ lửa F1/F2/F3, vạch 33/66, phần vượt cap tối đi) + `WaxDisplay` (khung 5 hốc nến, thêm khung khi wax_max > 5); `UiPanelDecor` vẽ 4 góc ornament cho pause/settings/shop/sigil/map/dialogue/title; Title có nền `title_bg.png` + tiêu đề Bold, menu nằm bên trái. Phát hiện: sprite bình Gemini có **nền đặc** trong lòng chuông → lửa phải vẽ đè lên trên (alpha 0.78). Sửa lỗi góc dưới bị lật sai chỗ (`draw_texture_rect` kích thước âm không chuẩn hoá → dùng `draw_set_transform`).
- Công cụ dev: `tools/ui_shots.tscn` (chụp 7 menu × EN/VI, `godot --path game --resolution 1280x720 res://tools/ui_shots.tscn -- --out=<dir>`), cờ `--wax=N --flame=N` (áp sau khi vào phòng bằng `--room=`).
- **M6-5 SFX (D-074):** 35 SFX tổng hợp thuần Python `tools/audio/synth_sfx.py` → `assets/audio/sfx/` + manifest; autoload `Sfx` (pool, chặn lặp, RNG riêng, giảm theo khoảng cách, bước chân, hook EventBus/Player/combat/telegraph/lever/tường/Gloam Veil/shop/mọi nút UI/boss phase+slam); `default_bus_layout.tres` (Master/Music/SFX/Ambient — trước đó chưa có bus nên slider Music/SFX không tác dụng).
- Docs: D-073, D-074, 09 (M6-4 chờ G3, SFX chờ nghe thử, Nhạc chờ Q21), `CREDITS.md`.
**Kiểm tra:** GUT **46 scripts, 311/311 test, 6133 assert pass** (mới `test_hud_hd.gd` 7, `test_sfx.gd` 10); `tests/art` **40/40**, `tests/audio` **6/6**. Lượt chạy đầu có 7 test fail do **lỗi của mình**: `Sfx._physics_process` ép kiểu `_listener as Player` trước khi kiểm tra `is_instance_valid` (node đã free → "Trying to cast a freed object"); đã sửa (kiểm tra trước khi cast), chạy lại xanh, 0 lỗi. Commit `901cc77` (M6-4) + `173b98c` (M6-5), chưa push. Ảnh chụp HUD/menu đã xem bằng mắt (EN/VI): dấu tiếng Việt hiển thị đúng.
**Việc tiếp theo / cần user:** (1) **G3** duyệt HUD + menu + Title (chạy `tools/ui_shots.tscn` hoặc `godot --path game -- --room=r0_05 --grant=all --wax=3 --flame=80`); (2) **nghe thử SFX** — agent không nghe được, báo âm nào sai/khó chịu (Mẫu C), sửa công thức trong `synth_sfx.py`; (3) **Q21** quyết nguồn nhạc; (4) **G1** pickup Hot Wax đặt ở đâu trong slice; (5) bản đồ than chì HD, SFX ambient/mưa/coffin lift/Barge/Sigil.
**Blocker:** không (các mục trên chờ user).
- **Cập nhật cuối phiên 2026-12-04:** chạy game thật bằng input script (nhảy/lướt/chém) thấy `FxSlashArc` **vẫn** báo `Invalid polygon data, triangulation failed` (21 lần) — bản sửa phiên trước (bỏ tam giác diện tích ≈ 0) chưa đủ vì `draw_polygon` còn triangulate lại và thất bại với tam giác mảnh. Đổi `_tri` sang `draw_primitive` (vẽ thẳng tam giác, không triangulate): 0 lỗi, vệt chém vẫn đúng (screenshot), `test_fx` 22/22. Bản đồ `MapOverlay` kiểm tra với 28 phòng + 2 vùng: vừa khít khung (~510/530 px), không cần sửa bố cục; `ui_shots` giờ đánh dấu toàn bộ phòng đã thăm.
- **Bổ sung:** SFX mưa lặp (`rain_loop`, 4 s, seamless) + `Sfx.set_ambient` + `RainZone` nối (to ngoài trời / 0.3 dưới mái); `test_sfx.gd` 11, `test_sfx_synth.py` 6 (ngưỡng riêng cho âm lặp). Số âm: 36.
- **Ngọn lửa Taper biểu cảm (11 §8):** `FxCandleFlame` thêm 3 kênh — cỡ theo Flame (`fill`, 0.65×→1.3×), bùng khi parry chuẩn (`burst()`, 1.9× giảm dần 0.4 s), run + co lại khi bị đánh (`tremble()`); số liệu ở `fx_tuning.tres` (`candle_flame_min/max_scale`, `burst_*`, `tremble_*`). Nối trong `Player` (`fill` mỗi tick, parry, `player_damaged`). `test_fx.gd` 26 test. GUT **46 scripts, 316/316, 6154 assert pass**. Đã xem ảnh Flame 0 vs 99 (nhỏ vs to); burst/tremble mới kiểm bằng test, chưa xem ảnh.
- **Chụp ảnh không hiện cửa sổ (2026-12-04):** user cài `xvfb`; xác nhận `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path <abs>/game ...` chụp đúng (Mesa llvmpipe, không cửa sổ nào hiện). Xem ảnh game thật (HUD Flame 80, Wax 3) và `tools/flame_shots.tscn` (mới): lửa Taper ở 6 trạng thái — Flame 0 / 50 / 99, parry burst, burst fading, hit tremble — đúng thiết kế. Cập nhật docs: `game/README.md` (mục "Screenshots without a visible window", `-gselect=` thay `-gtest=`, cờ `--wax/--flame/--screenshot`), 08 §7, WORKFLOW §3.5, AGENTS §5. Lưu ý quyền: lệnh phải **bắt đầu** bằng `xvfb-run` (không `cd … &&` phía trước) mới khớp quy tắc cho phép.
- **VFX quái chết (D-075):** `Fx.enemy_death` + `FxWaxPuddle` (tan thành sáp + khói Gloam, 11 §8). Xem bằng `tools/death_shots.tscn` qua xvfb: phát hiện vũng sáp bị tile che do `z_index = -1` → đổi `1`; khung chụp đầu trắng vì chưa render → công cụ chờ 4 frame. `test_fx.gd` 30 test.
- **VFX Taper (D-076):** bụi tiếp đất, bụi trượt tường, mote Remelt. Xem ảnh thật qua xvfb (input script nhảy + chụp quanh frame chạm đất): bụi hiện hai bên chân. Lỗi tự gây & đã sửa: bụi 0 hạt khi chơi thật vì `_update_timers` xoá `air_frames` trước khi state đổi (test đơn vị xanh nhưng sai thứ tự) → thêm `landed_air_frames` + test mô phỏng đúng thứ tự. Bài học: với hiệu ứng phụ thuộc thời điểm, kiểm trong luồng chơi thật (input script) chứ không chỉ gọi hàm trực tiếp.
- **Rà soát hình ảnh bằng xvfb:** chụp r0_01/r1_04/r0_07/r1_19 — nhất quán; thanh máu boss khó đọc trên nền gạch → bọc panel tối viền đồng (`boss_hp_bar.gd`). Phát hiện test phụ thuộc thứ tự (`test_lychgate_sentinel` shockwave) — có sẵn từ trước, ghi vào Backlog.
- **Thanh âm lượng Ambient (07 §5.3):** `SettingsConfig.ambient_volume` + nút trong Cài đặt (EN/VI, đã xem ảnh) + test lưu/đọc/bus. GUT **46 scripts, 324/324, 6232 assert pass**.
- **SFX nối thêm:** âm cửa (chuyển phòng) + âm khắc Sigil; `test_sfx.gd` 12. GUT **46 scripts, 325/325, 6234 assert pass**.

## Phiên tiếp — 2026-12-04 (Claude Code `claude-sonnet-5-5` — quyết định của user + Hot Wax + nhạc)
**Bối cảnh:** user trả lời: SFX ok, G3 UI ok, nhạc tự làm (AI/procedural được), vị trí Hot Wax và telegraph Snuffer tự quyết. Không push (G5).
**Đã làm:**
- **D-079:** ghi nhận SFX + G3 HUD/menu/Title được duyệt; Q21 trả lời (nhạc Claude tự làm, SFX giữ procedural).
- **D-078:** `boss_snuffer_1.telegraph_time` 0.35 → 0.4 s (03 §3.5); `gloam_crow_summon` giữ 0.25 s (đòn nhanh 1 dmg).
- **D-077 Hot Wax:** `pickup:wall_cling` đặt ở `r1_21` (phía r1_20 của cổng Veil, cột 16 trước mirror). Lần đầu đặt phía đông cổng → `validate_map` báo "Sequence break" vì cửa `D` của r1_21 nối thẳng từ hub `r0_05` (đông cổng vào được sớm) → chuyển sang phía tây. `Pickup` nhận `wall_cling`, chuỗi EN/VI, SEQUENCE_RULE + REQUIRED_PICKUPS. Lưu ý: sửa `.txt` phải chạy `godot --headless --path game -s res://src/tools/ascii_room_importer.gd` để sinh `.tscn` (importer đổi `unique_id` ngẫu nhiên ở mọi file → chỉ commit `.tscn` thật sự đổi). Phòng r1_21 đã mirror nên cửa nối r1_20 là `R`.
- **D-080 Nhạc:** `tools/audio/synth_music.py` (4 loop `.ogg`, leitmotif Chuông thiếu nốt cuối), autoload `Music` (crossfade theo vùng + boss), `RoomManager.start()` phát `room_entered`. `test_music.gd` 6, `tests/audio/test_music_synth.py` 7. Đã kiểm tra khách quan (độ dài = số ô nhịp nguyên, không clip, có biến thiên động) nhưng **chưa ai nghe** → cần user nghe thử.
**Việc tiếp theo / cần user:** (1) nghe thử 4 track (`godot --path game` rồi vào title / R0 / R1 / boss `r1_07`) và nói muốn đổi gì (tông, nhịp, độ to; mỗi track chỉnh trong `synth_music.py`); (2) chơi thử Hot Wax ở `r1_21`; (3) backlog nhạc: ducking khi telegraph, layer P3 boss.
**Blocker:** không.
- **Bổ sung:** ducking nhạc (D-081) khi `telegraph`/`parry`/`clash` (−5 dB, giữ 0.35 s, hồi 14 dB/s); `test_music.gd` 8 (thêm test phát thật: ogg loop, fade-in, vị trí phát tiến lên).
- **Sửa bug sóng xung kích Sentinel (D-082):** test `test_lychgate_sentinel` fail khi chạy riêng hóa ra là lỗi dữ liệu (đáy sóng dính mặt nền → sóng chết ngay lúc sinh ra, cả khi chơi thật). Đổi `shockwave_offset_y` 12 → 10 + test hồi quy (xác nhận fail với 12, pass với 10, ổn định 3 lần chạy riêng).
- **SFX nối thêm (D-083):** cổng boss, coffin lift, Barge, đòn Snuffer/Gravewarden (dùng âm sẵn có); `test_sfx.gd` 14.
- **Viết lại `art-inbox/AI_STUDIO_PROMPTS.md` cho paste thẳng:** chỉ còn phần chưa giao — A) Snuffer thế thủ, B) Taper sheet 10 pose, C) tileset HD R1 rồi R0 (10 ảnh); mỗi prompt là một khối hoàn chỉnh (tileset đã ghép sẵn phần chung + chất liệu vùng, hết `{REGION}`), có câu sửa nhanh cho tile không liền mạch. Đợt 1 (quái/boss/UI/nền, đã giao) chuyển sang `AI_STUDIO_PROMPTS_ARCHIVE.md`. Chờ user gen ảnh → nhắn "đã bỏ ảnh <tên>" để thêm vào `hd_art.json`.
- **Import art đợt 3 (D-084):** Snuffer `parry_stance` riêng; Taper sheet 2 (chạy B, bám tường, lượn, niệm phép với lưỡi dao ghép từ ảnh v2, chém lên/xuống, chết 2 giai đoạn, quỳ nghỉ). `hd_import.py` thêm patch `pad`/`paste` và `crop` cho source.
- **Tileset HD (D-085):** `tools/art/hd_tiles.py` + `region_art.gd` nhánh HD (lớp nền + lip/side/edge, atlas lặp theo gương); xem ảnh thật bằng Xvfb ở `r0_05`, `r1_04` — lip, mưa, ván one-way hiển thị đúng, không lỗi script. Test: `test_region_art.gd` 6 (pixel qua `force_pixel` + 2 test HD), `tests/art/test_hd_tiles.py` 5; full suite 337/337 trước khi thêm test HD.
**Việc user nên làm:** xem `assets/hd/review/tiles_{r0,r1}.png` và vào thử R0/R1 để duyệt tile (G3); báo nếu muốn tinh chỉnh độ sáng R0 hoặc cần art riêng cho COVER/spikes.
**Blocker:** không.
- **Playtest fix + art batch 3 (D-087…D-092):** FxRibbon hết `triangulation failed` (D-089, `draw_primitive`), quạ/boss tối được nâng sáng (D-087/D-090), animation chạy Taper ổn định trọng tâm + 12 fps (D-088), toàn màn hình F11/`--fullscreen` (D-086). User gen đợt 3: E2–E5 đạt (28 prop) → import + nối vào 13 loại entity (D-092); E1 chạy 8 pose hỏng → prompt viết lại (4 pose xen kẽ).
**Việc user nên làm:** (1) gen lại **E1** theo prompt mới trong `art-inbox/AI_STUDIO_PROMPTS.md` → `01_taper/taper_run_mid_v1.png`; (2) chơi thử xem bàn thờ/NPC/cổng/tường vỡ/đạn có ổn; (3) báo tên entity nào muốn chỉnh cỡ.
**Blocker:** E1 (chỉ ảnh hưởng độ mượt animation chạy).
- **Soul + phím (D-096):** thêm ô Soul (hit +9, parry +18, max 99; giữ S đầy → +3 Wax; bị đánh mất 33), thay Remelt-bằng-Flame; dồn phím về cụm A S D F / Z X C V, bỏ WASD và phím phụ; HUD `SoulGauge`; Settings có Heal; save lưu Soul. Test mới: `test_soul` 4, `test_input_map` 3, 4 test heal trong `test_player_combat`; sửa test cũ (sigils/save/combat_core).
**Việc user nên làm:** chơi thử nhịp Soul (11 hit ≈ đầy) và thời gian giữ S; báo nếu muốn đổi số (`combat_tuning.tres` nhóm Soul) hoặc muốn thêm phím phụ.
- **Chỉnh Soul (D-097):** mỗi lần hồi +1 Wax tốn 33 Soul (đầy = 3 lần), giữ S 2 s; test đổi (`test_player_combat` thêm "đầy bình = 3 lần hồi").

### Kết thúc phiên 2026-12-04 (Claude)
**Trạng thái:** suite GUT 360/360, 46 test Python art pass; mọi thay đổi đã commit cục bộ (chưa push). Commit cuối: M6-21 (D-097).
**Đã xong trong phiên:** import art đợt 2–4 (Snuffer parry, Taper sheet 2/3 + chạy 8 frame, tileset HD R0/R1, 33 prop + NPC + đạn + Pricket/Sigil), nối vào game; sửa FxRibbon, nâng sáng quái tối, toàn màn hình (F11, lưu setting); Soul heal + dồn phím về A S D F / Z X C V (D-096/097).
**Việc tiếp theo (cần user chơi thử trước):** duyệt G3 art HD (tile, prop, NPC, run cycle); chỉnh nhịp Soul (+9/hit, 2 s giữ S); rồi cân bằng/nội dung: rút gọn `r1_04`, arena Gravewarden 3 tầng, người bán map R0, icon Sigil trong menu.
**Blocker:** không. Không còn mục art nào chờ gen.

## Phiên — 2026-12-04 (Claude Code `claude-sonnet-5-5` — README gốc)
**Bối cảnh:** GitHub không hiển thị README vì repo chỉ có README trong `investigate/` và `game/`, không có file ở thư mục gốc.
**Đã làm:** thêm `README.md` ở gốc (giới thiệu, trạng thái, cách chạy/test, cấu trúc repo, trỏ tới docs). Không đổi code hay quyết định.
**Việc tiếp theo:** user chạy `! git -C /home/haise/Documents/code/vespergrave push` để README lên GitHub (G5).
**Blocker:** không.

## Phiên — 2026-12-05 (Gemini — Collaborator, CI & Branch Protection)
**Đã làm:**
- Mời `hunghuynh118` làm collaborator (`write`) cho `truong0996/vespergrave` (sau khi user mở Public repo để dùng Branch Protection).
- Thêm `.github/workflows/ci.yml`: chạy song song `python-tests` (art + audio unittest) và `godot-tests` (Godot `4.7.2-stable` headless `--import` + GUT `-gexit`) khi có PR/push vào `main`.
- Ghi `D-098` vào `decision-log.md` và bật Branch Protection cho `main`: `enforce_admins=true`, bắt buộc PR (`required_approving_review_count=0`, tự merge được không cần approve), bắt buộc pass `python-tests` & `godot-tests`, chặn force push & xóa nhánh.
**Kiểm tra:** Python tests 46 + 13 pass; GUT với `HOME` sạch test `test_input_map.gd` 3/3 pass (chạy full với `user://settings.cfg` cũ của máy đạt 359/360 do keybind `interact`/`map` cũ); CI trên GitHub Actions đã chạy và xác nhận pass.
**Blocker:** không (`hunghuynh118` chỉ cần accept lời mời collaborator trên GitHub).
