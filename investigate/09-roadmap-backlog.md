# 09 — Roadmap & Backlog `[ĐỀ XUẤT]`

> Nguyên tắc: **graybox trước, art sau** ; art chỉ sản xuất hàng loạt sau khi golden set được duyệt. Ưu tiên **tiết kiệm token** (12 §8).
> Mỗi milestone kết thúc bằng bản chơi được + playtest + cập nhật session-log. Đánh `[x]` khi xong.

## Tổng quan
| M | Tên | Mục tiêu | Ước lượng* |
|---|---|---|---|
| M0 | Setup | Cài Godot 4.7, tạo project, cấu trúc thư mục, test headless chạy được, debug khung | 1–3 ngày |
| M1 | Movement prototype | Di chuyển "đã tay" trong 5 phòng test graybox | 1–2 tuần |
| M2 | Combat prototype | Chém, pogo, hit/hurt, 3 quái, Flame, Remelt, Ember Shot | 1–2 tuần |
| M3 | Soulslike loop | Altar, chết/Remnant, save/load, persistence, Obol, chuyển phòng | 1–2 tuần |
| M4 | Vertical slice (graybox) | R0 + R1 (28 phòng), 2 boss + Snuffer #1, Flicker, Ignite, map, shop, 4 Sigil, HUD, menu, mưa | 3–5 tuần |
| M5 | Art bible & golden set | Tool art (`.pxt`, quantize, validate), palette Vesper 32, golden set (12 §2) → user duyệt | 1–2 tuần |
| M6 | Slice art & audio | Art R0+R1 theo pipeline, Taper đủ animation, 8 quái, 2 boss, nhạc, SFX | 2–4 tuần |
| M7 | Playtest, polish, export | 5+ người chơi thử; export Windows/Linux; Steam Deck | 2 tuần |
| M8+ | Production | R2 → R10 (9 vùng), mỗi vùng 1 milestone (graybox → art) | ~2–4 tuần/vùng |
\* Thô, cho solo part-time + AI agents; cập nhật sau M1.

---

## M0 — Setup
- [x] Cài Godot 4.7.2-stable (08 §1), lệnh `godot`; `godot --version` → `4.7.2.stable.official.ed1daf0bf` (2026-11-29)
- [x] Tạo project `game/` theo cấu trúc 08 §2; project settings theo 08 §3.1 (640×360 viewport, cửa sổ 1920×1080, stretch `viewport` + `keep` + `integer`, Nearest, snap 2D, 60 ticks, physics interpolation, Compatibility) — 2026-11-29; có `src/main.tscn` placeholder
- [x] Input Map theo 03 §10 (keyboard + joypad) — 12 action: `move_left/right/up/down`, `jump`, `attack`, `dash`, `cast`, `grapple`, `interact`, `map`, `pause` (2026-11-29, D-023)
- [x] Collision layers đặt tên theo 08 §3.3 (2026-11-29; `[layer_names]` trong project.godot)
- [x] Autoload rỗng: `GameState`, `EventBus`, `RoomManager`, `SaveSystem`, `InputManager`, `Hitstop`, `DebugTools` (2026-11-29; `src/autoload/*.gd`)
- [x] Cài GUT hoặc gdUnit4; 1 test mẫu chạy headless — GUT 9.7.1, `tests/unit/test_cmdline_args.gd` 7/7 pass (2026-11-29, D-024)
- [x] Đọc `OS.get_cmdline_user_args()` khung (`--room`, `--grant`, `--god`, `--quit-after`) — `src/tools/cmdline_args.gd` + `DebugTools`; `--quit-after` hoạt động, các cờ khác mới parse (2026-11-29)
- [x] `git init` + `.gitignore` cho Godot (`.godot/`, `*.translation`, export_presets.cfg) — làm ở phiên 4; `*.import` được commit theo template chính thức
- [x] `game/README.md`: lệnh chạy game, chạy test, chạy importer (importer ghi "chưa có", làm ở M1)
- **Done khi:** `godot --headless --path game --quit` không lỗi; test mẫu pass headless; mở game thấy màn hình scale đúng khi đổi kích thước cửa sổ. ✅ **M0 xong (2026-11-29)** — lưu ý: scale kiểm bằng giá trị `Window.content_scale_*` (640×360, viewport/keep/integer) + chạy có cửa sổ không lỗi, chưa kéo cửa sổ bằng mắt (scene Main còn trống).

## M1 — Movement prototype
- [x] `PlayerTuning` resource (`data/tuning/player_tuning.tres`) với toàn bộ số liệu 03 §2 — `src/player/player_tuning.gd` (+ `gravity_up()/jump_velocity()/gravity_fall()` suy ra), 6 test (2026-11-29)
- [x] `InputManager`: Input Map + joypad, rebind-ready, `InputSnapshot` mỗi `_physics_process`; hỗ trợ `--input-script` — `src/autoload/input_manager.gd`, `src/input/{input_snapshot,input_script}.gd`, 16 test; mẫu `tests/scripts/walk_right.json` (2026-11-29, D-026)
- [x] Player FSM: Idle/Run/Jump/Fall + coyote, buffer, jump cut, apex hang — `src/player/player.gd` + `states/*.gd` + `player.tscn`; 14 test chuyển động headless (2026-11-29, D-027). Chưa có placeholder hình ảnh, chưa có ability
- [x] **Hot Wax có pickup trong slice (D-077, 2026-12-04):** `pickup:wall_cling` ở `r1_21` phía r1_20 của cổng Veil (tùy chọn, không chặn tuyến); khi làm R2 thì chuyển về Ossuary Hound.
- [x] Flicker, Hot Wax (wall cling/jump), Ash Wings (double jump/glide) — bật/tắt qua F4 — `Ability` + `GameState.abilities` + `--grant=`; states `flicker`/`wall_slide`/`glide` (double & wall jump qua `Player.JumpKind`); F4 trong `DebugTools`; 26 test mới (2026-11-29, D-028). Chưa có luồng khí (updraft) cho glide — cần world object, làm cùng phòng R3
- [x] `CameraRig`: follow, look-ahead, deadzone, room clamp, look up/down — `src/world/camera_rig.gd` + `camera_tuning.gd` + `data/tuning/camera_tuning.tres`; 13 test (2026-11-29, D-029). Chưa gắn vào scene nào (chờ phòng test/RoomManager); khóa boss arena = `set_bounds(arena_rect)`
- [x] `ascii_room_importer.gd` headless → `.tscn` với TileMapLayer (tối thiểu `.` `#` `=` `^` `w` `L/R/U/D` `P` `S1`), ghi vào node `Generated`
- [x] 5 phòng test: phẳng, bậc, gap 5/7/9 tile, tường cao, gai + nước sâu — nguồn `game/rooms/ascii/test/*.txt` → `game/rooms/test/*.tscn`; 10 test (`test_test_rooms.gd`) (2026-11-29, D-031). **Hành vi** hazard respawn chưa có (chỉ layout + `Hazard` Area2D) — xong ở task chuyển phòng (D-032)
- [x] Chuyển phòng qua cửa cạnh, fade, giữ vận tốc — `RoomManager` (autoload) + `Door`/`Hazard` signals + `RoomTuning` (`data/tuning/room_tuning.tres`) + `main.gd` (`--room=`/`--door=`); gồm hazard respawn (về safe point đã chạm gần nhất, hoặc điểm vào phòng); 13 test `test_room_manager.gd` (2026-11-29, D-032)
- [x] Debug F1/F3/F4/F9 — `src/debug/` (`DebugOverlay`, `TeleportMenu`, `TuningPanel`) nối vào `DebugTools`; 10 test `test_debug_panels.gd` (2026-11-29, D-033)
- [x] Unit test: nhảy cao ≈ 72 px (±4), nhảy xa (chạy + nhảy) ≈ 92 px (±8) với tuning mặc định *(số cũ 216/276 là hệ 1920×1080 — đã quy về 640×360 theo 03 §2, D-025)* — đo được: **72.33 px**, **98.0 px** (mép trên dung sai do apex hang; xem session-log), nhảy ngắn 17.2 px
- [x] Placeholder Taper: `ColorRect`/`Polygon2D` trắng ngà **12×26** (số cũ 36×78 là hệ 1920×1080; khớp 03 §1) + ngọn lửa cam (chỉ hướng) — trong `player.tscn`, có test hướng (2026-11-29)
- **Done khi:** số liệu đúng; không kẹt góc; user chơi thử và đồng ý "cảm giác ổn". ✅ **G2 qua (2026-11-29):** user chơi thử, báo "mọi thứ mượt" (sau khi sửa bug cửa + đổi phím D-034). M1 xong.

## M2 — Combat prototype
- [x] Hitbox/Hurtbox (`Area2D`) + collision layers, `DamageInfo`, `attack_id` — `src/combat/{combat_layers,damage_info,hitbox,hurtbox,health}.gd` + `CombatTuning` (`data/tuning/combat_tuning.tres`), 5 test (`test_combat_core.gd`) (2026-11-29)
- [x] Chém ngang/lên/xuống, luân phiên A/B, buffer, recoil, **pogo** reset dash/double jump — `src/player/player_combat.gd`, pogo trên quái & gai (`t_combat`/`t_hazards`)
- [x] Hitstop, screenshake, flash trắng — `Hitstop` (autoload, không dùng `time_scale`; `InputManager` latch input trong hitstop), `CameraRig.shake`, `HitFlash` shader (2026-11-29)
- [x] Player hurt: knockback, i-frames, nhấp nháy — `PlayerStateHurt` + `PlayerStateDead` + `RoomManager` hazard 1 dmg & death respawn + F2 god mode (2026-11-29)
- [x] Flame (+11/hit), Remelt (giữ 0.85 s; bị đánh → hủy & mất 33) — `GameState` + `PlayerStateRemelt` + tap-vs-hold trên nút `cast` (`L`) (2026-11-29)
- [x] Ember Shot — `Projectile` (`src/combat/projectile.gd`), 15 dmg, xuyên 1 quái, mở sẵn `spell_shot: 1` cho prototype M2 (sẽ chuyển sang pickup ở R1 tại M4) (2026-11-29)
- [x] `enemy_base.gd` + Gutterling, Gloam Crow, Reliquary Pilgrim — `src/enemies/{enemy_base,enemy_data,enemy_factory,gutterling,gloam_crow,pilgrim}.gd` + `data/enemies/*.tres` + `ObolDrop` + `Room` tự spawn `E#` (2026-11-29)
- [x] **Parry bằng chém đúng lúc** (03 §3.2): cờ `parryable`, cửa sổ 6 f, Perfect Parry/Clash, đánh bật đạn, lóe ấm/khói tím telegraph — Perfect Parry trên Gloam Crow swoop & `Projectile`/`ParryTotem` (phòng `t_combat`); Reliquary Pilgrim dùng khói tím không parry được (2026-11-29)
- [x] HUD tạm: Wax + Flame + Obol — `src/hud/combat_hud.gd` nối `EventBus`, gắn trong `main.tscn`/`main.gd` (2026-11-29)
- **Done khi:** đánh 3 quái "đã tay"; pogo liên tục trên chuỗi gai được; mọi số liệu từ `.tres`. ✅ **G2 qua (2026-11-29):** user chơi thử `t_combat`, báo combat đã tay và duyệt tuning trọng lực + wall jump (D-038). M2 xong.

## M3 — Soulslike loop
- [x] Votive Altar: thắp, nghỉ (hồi Wax, respawn point, save, hồi quái) — `src/world/votive_altar.gd` (`W`/`↑` thắp/nghỉ, không hồi Flame, hồi quái thường, giữ quái unique) (2026-11-29)
- [x] Chết → Altar, mất Obol, sinh Guttered Remnant (đủ case hazard & phòng boss — 03 §6) — `src/world/guttered_remnant.gd` + `RoomManager.respawn_after_death()` (chết thường / hazard → safe point / tag `boss` → ngoài cửa boss; tối đa 1 Remnant) (2026-11-29)
- [x] Flame cap 66 khi có Remnant — `GameState.effective_flame_cap()` + thanh `CombatHud` khóa đoạn `66..99` (2026-11-29)
- [x] Persistence `persist_id` (tường vỡ, cần gạt, quái unique) — `BreakableWall` (`%`), `Lever`, `Gate`, `EnemyBase.is_unique` (`unique_*`), `EntityFactory`, `DebugTools` F7 reset flags phòng (2026-11-29)
- [x] SaveSystem JSON `user://` (08 §4) + Continue/New Game + 3 slot — `SaveSystem` (`save_1..3.json`, `version=1` + `migrate`), `TitleMenu`, `PauseMenu` (Esc) (2026-11-29)
- [x] Obol rơi + hút về player — `ObolDrop` hút trong bán kính `72 px` sau `0.3 s` (2026-11-29)
- [x] Unit test: save/load round-trip, logic Remnant — `test_save_system.gd` (3) + `test_soulslike_loop.gd` (6) + 2 phòng test `t_soulslike` ↔ `t_soulslike_boss` (2026-11-29)
- **Done khi:** chết → về Altar → chạy lại lấy Remnant → thoát game → vào lại đúng trạng thái. ✅ **G4 qua (2026-11-29):** user chơi thử M3 báo "khá tốt", thêm tụt one-way `↓ + Nhảy` (D-041) và chuyển sang M4. M3 xong.

## M4 — Vertical slice (graybox)
- [x] 28 phòng R0+R1 (05 §5) bằng ASCII — `rooms/ascii/{r0,r1}/*.txt` → `rooms/{r0,r1}/*.tscn` (`r0_01..07`, `r1_01..21`); sửa `_door_arrival("U"/"D")` trong `RoomBuilder` + hop lên khi qua cửa `D` trong `RoomManager`; 3 test (432 asserts) trong `tests/integration/test_slice_rooms.gd` (2026-11-29)
- [x] Quái: Weeping Statue, Coffin Crawler, Censer Bearer, Gloam Rats, Lychgate Guard — `src/enemies/{weeping_statue,coffin_crawler,censer_bearer,gloam_rat,lychgate_guard}.gd` + `data/enemies/*.tres` + `Projectile.arc_gravity`; 5 test (`test_m4_enemies.gd`) pass (2026-11-29)
- [x] Boss framework (arena lock, phase, stagger, HP bar, intro) + **Lychgate Sentinel** (06 §5.1) — `src/bosses/{boss_base,lychgate_sentinel}.gd`, `src/hud/boss_hp_bar.gd`, `data/enemies/boss_lychgate_sentinel.tres`, `test_lychgate_sentinel.gd` (2/2 pass); ✅ **G2 qua (2026-11-29)** (2026-11-29)
- [x] **Snuffer #1** (mini, 06 §6, 05 §5) — `src/bosses/snuffer.gd` + `data/enemies/boss_snuffer_1.tres` + `tests/unit/test_snuffer.gd` (3/3 pass); ✅ **G2 qua (2026-11-29)** (2026-11-29)
- [x] **Gravewarden** (06 §5.2) — `src/bosses/gravewarden.gd` + `data/enemies/boss_gravewarden.tres` + `tests/unit/test_gravewarden.gd` (2/2 pass, 21 asserts); mở gate `r1_19` sang `r1_20` (2026-11-29)
- [x] Mưa (RainZone + mái che, Flame drain) + coffin lift — `src/world/{rain_zone,coffin_lift}.gd`, tự gắn theo tag `"rain"` & `EntityFactory`, `Gravewarden` P3 phối hợp `RainZone.drain_rate = 4.0`, `tests/unit/test_rain_and_coffin_lift.gd` (2/2 pass) (2026-11-29)
- [x] Pickup: Flicker, Ignite (đốt Gloam Veil), Ember Shot (phòng bí mật) — `src/world/{pickup,gloam_veil}.gd`, `Ability.IGNITE`, `GameState.spells` khởi tạo rỗng mở qua `r1_11`, `Flicker` rớt sau `Snuffer #1`, `CombatHud` banner, `test_pickups_and_gloam_veil.gd` (3/3 pass) (2026-11-29)
- [x] NPC + dialogue box (Sexton, Grout, Charcoal Scribe, Engraver); string table EN/VN — `data/strings/strings.csv` (EN/VN), `src/ui/dialogue_box.gd`, `src/world/npc_actor.gd`, `tests/unit/test_npc_and_dialogue.gd` (2/2 pass, 26 asserts) (2026-11-29)
- [x] Shop (Sigil, bản đồ, Wax Shard) — `ShopItemData`/`ShopCatalog` (`data/shops/npc_{sexton,engraver,scribe}.tres`), `ShopMenu`, tích hợp `DialogueBox`, `GameState.{spend_obol,grant_wax_shard,grant_region_map}`, `tests/unit/test_shop.gd` (1/1 pass, 31 asserts) (2026-11-29)
- [x] Sigil: 4 cái, 3 Inch, menu khắc ở Altar — `SigilData` + 4 `.tres` (`sigil_{kindling,quick_melt,long_spike,grave_seer}`), không overcharm (3 Inch), `SigilMenu` mở tại `VotiveAltar`, hiệu ứng thật trong `PlayerCombat`/`Remelt`/`BreakableWall`, `tests/unit/test_sigils.gd` (2/2 pass, 20 asserts) (2026-11-29)
- [x] Bản đồ: mua map R0/R1, phòng đã qua tự hiện, vị trí người chơi, pin — `MapLayout` (28 ô R0+R1), `MapOverlay` (`Tab`, sketch vs bản mua đủ nối cửa, vị trí Taper + Remnant + Altar/Boss/NPC/Barge + gợi ý `Grave-Seer` + custom Pin `[P]`), `tests/unit/test_map.gd` (2/2 pass, 45 asserts) (2026-11-29)
- [x] Funeral Barge (R1 ↔ hub) — `src/world/funeral_barge.gd`, thêm bến `r0_05` (`E3`), `RoomManager.travel_to_barge()` (khóa bến hub tới khi thắp đèn tại `r1_12`), `tests/unit/test_funeral_barge.gd` (1/1 pass, 15 asserts) (2026-11-29)
- [x] Tường giả, 2 Wax Shard, 1 Beeswax Ring — `BreakableWall` bổ sung gợi ý gió lùa (`_draw`) + vỡ dây chuyền ô `%` chồng nhau, `wax_shard_{1,2}` (`r0_04`, `r1_16`), `beeswax_ring_1` (`r1_09`), `tests/unit/test_secrets_and_upgrades.gd` (2/2 pass, 20 asserts) (2026-11-29)
- [x] `validate_map.gd`: không softlock, door hợp lệ — `src/tools/validate_map.gd` (`godot -s` + `test_validate_map.gd` pass: 28 phòng R0+R1, 9 pickup, `persist_id` duy nhất, trục dọc leo được, 0 lỗi) (2026-11-29)
- [x] Menu: pause, settings (âm lượng, rebinding, screenshake), ngôn ngữ EN/VN — `SettingsConfig` (`user://settings.cfg`), `SettingsMenu` (Master/Music/SFX, Shake, EN/VI, rebind + reset mặc định), dịch `TitleMenu`/`PauseMenu`, `Main.default_room = "r0_01"`, `tests/unit/test_settings_and_menus.gd` (2/2 pass, 19 asserts) (2026-11-29)
- [x] Nâng cấp quy mô 28 phòng R0+R1 lên cỡ Hollow Knight (`56–160` cột × `26–54` hàng, trung bình `112.4` tile, 14 mega-room ≥3 màn hình) + `MapOverlay` tỉ lệ thực + tracker vị trí Taper trong phòng + `RainZone` camera-relative — `tools/build_slice_rooms.py`, `validate_map.gd` (`errors=0`), toàn suite **33/33 script, 208/208 test, 2959 asserts pass** (2026-11-29)
- **Done khi:** người chơi mới chơi hết slice trong 30–45 phút không cần hướng dẫn ngoài; không bug chặn tiến trình. ✅ **G4 qua (2026-11-29):** user chốt kết thúc M4, chuyển sang **M5 — Art bible & golden set**. M4 xong.

## M5 — Art bible & golden set
- [x] `game/assets/palette/vesper32.json` (+ `.gpl`, `.hex`) theo 11 §4 và bảng ký hiệu 12 §3 — đủ 32 màu/9 ramp/ký hiệu `.pxt`, kèm `limits`/`rules`/`regions`; `test_vesper32_palette.gd` 4/4 pass (2026-11-29, D-056)
- [x] `game/tools/art/`: `pxt2png.py`, `png2pxt.py` (quantize OKLab, không dither), `validate_art.py` (12 §5), `contact_sheet.py`, `gradient_map.py` — kèm `palette_lib.py`; stdlib + Pillow 9.0.1; `game/tests/art/test_art_tools.py` **5/5 pass** (2026-11-29, D-057)
- [x] Chọn công cụ sinh ảnh (Q20); tạo `_prompts/_style_preamble.md` — theo Q20/D-021 hybrid ưu tiên miễn phí (`.pxt` + `image-generator`/procedural + `tools/art/`), thêm `game/assets/CREDITS.md` (2026-11-29, D-058)
- [x] Golden set (12 §2): Taper idle/run/attack, Gutterling, Lychgate Guard, tileset R1, 1 phòng R1 đầy đủ, HUD, 10 glyph font, 4 icon — 19 `.pxt` (`_src/golden/`), 22 PNG + `contact_sheet_golden.png` (`_golden/`), 3 lớp parallax R1 qua `gradient_map.py` (`_prompts/r1_bg_*.md`); `validate_art.py` 19/19 & `test_golden_set.py` pass (8/8 suite) (2026-11-29, D-059)
- [x] Đưa golden set vào game, chụp màn hình bằng `--screenshot` — `DebugTools` hỗ trợ `--screenshot=<path>` (`test_screenshot_hook.gd` 2/2 pass); gắn sprite Golden Set cho `Player`, `Gutterling`, `LychgateGuard`, `VotiveAltar`, `Sconce`, `CombatHud`, `R1GoldenArt` (`ParallaxBackground` 3 lớp + `R1VisualTiles` 28 tile + mưa Vesper 32); chụp 3 ảnh `assets/_golden/screenshots/*.png`; toàn suite GUT **35/35 script, 214/214 test, 3924 asserts pass** & art **8/8 pass** (2026-11-29, D-060)
- [x] User duyệt → lưu `investigate/golden-set.png`, chỉnh 11 nếu cần (decision-log) — ✅ **G3 qua (2026-11-29):** user duyệt ("khá ổn rồi"), lưu `investigate/golden-set.png`, chốt D-056..D-061
- **Done khi:** user duyệt golden set; mọi asset golden pass `validate_art.py`. ✅ **G3 qua (2026-11-29):** user duyệt Golden Set; toàn bộ asset pass `validate_art.py` (`19/19` & `8/8` suite). **M5 xong.**

## M5.5 — Dọn nợ kỹ thuật M2–M5 (review 2026-11-29)
- [x] Sửa bug gameplay: hitbox thấy overlap ngay frame kích hoạt, Pilgrim chặn chém lên từ phía trước, Ember Shot gắn vào phòng, chuyển phòng xóa hitstop, khiên chặn cả nhát kế tiếp, Gravewarden trả lại mưa thường khi chết, intro boss không skip lần đầu, save atomic + `saved_at` ISO, `ProgressionTuning` (D-063), focus bàn phím/tay cầm cho menu — `test_m55_fixes.gd` (M5.5-1)
- [x] Toàn bộ chữ người chơi thấy qua `strings.csv` EN/VI + `{act:}` theo phím đang gán (D-064) — `test_localization.gd` (M5.5-2)
- [x] `.pxt` là nguồn sự thật, `build_assets.py`, `validate_art.py` lấy metadata từ nguồn (D-062) (M5.5-3)
- [x] Số tuning còn hardcode trong AI quái/boss, parry, projectile, Obol, Sigil → `.tres` (D-063) (M5.5-4)
- [x] `ValidateMap` flood fill + sequence rules (D-065); `R1GoldenArt` ẩn graybox bằng `visible`, vẽ tile sau entity, tileset hiển thị không có physics
- [x] **G1:** đường tắt kênh `r1_02 D → r1_12 → r1_13 → r1_09` bỏ qua Snuffer #1 + khe dash → khóa 1 chiều bằng cửa sập + cần gạt trong `r1_12` (D-066)
- [x] **G1:** bản đồ R1 không vẽ phẳng được → lật vòng dưới `r1_14→r1_21` chạy về phía tây + 2 đường hầm nét đứt trên map (D-067)

## M6 — Slice art & audio
- [x] Taper đủ animation (07 §2) — 28 strip `assets/taper/` + `anims.json`, `TaperAnimator`, lửa bám bấc, overlay parry (D-068); `test_taper_animator.gd` 10 test, `tests/art/test_taper_anims.py` 6 test. Chờ user xem `contact_sheet_taper.png` / chơi thử
- [x] Tileset + parallax R0, R1 (value study → gradient map, 12 §4) — 4 tile `.pxt` R0 (`assets/_src/tiles/`, cùng layout atlas R1), 6 value study `assets/_src/backgrounds/*.png` + sidecar `.json` → `build_assets.py` → `assets/backgrounds/`; R1 vẽ lại vòm nhọn; `RegionArt` (`Parallax2D`, neo đáy phòng) thay `R1GoldenArt` (D-069); `test_region_art.gd` 4, `tests/art/test_region_art.py` 7. **G3 qua** 2026-11-30 (`assets/backgrounds/contact_sheet_region_art.png` + `screenshots/`)
- [x] 8 quái + Sentinel + Gravewarden + Snuffer — 6 quái mới (Gloam Crow, Gloam Rat, Pilgrim, Weeping Statue, Coffin Crawler, Censer Bearer; Gutterling + Lychgate Guard giữ bản Golden) = 18 strip `assets/enemies/` + 3 boss = 23 strip `assets/bosses/` (nguồn `.pxt` ở `assets/_src/{enemies,bosses}/`, header mới `# anchor_foot`), `EnemyAnim` (`src/enemies/enemy_anim.gd`) chọn strip theo state AI, ghim chân vào đáy thân va chạm, giữ windup, lửa/đèn boss bám `anchor_flame` (D-070); `test_enemy_anim.gd` 9, `tests/art/test_enemy_art.py` 8. **G3 qua 2026-11-30**: user đã duyệt `assets/enemies/contact_sheet_enemies.png`, `assets/bosses/contact_sheet_bosses.png` + screenshot
- [x] Art HD từ Gemini vào game (D-071/D-072) — `tools/art/hd_import.py` + `assets/_src/hd/hd_art.json` → `assets/hd/` (Taper 27 strip, 8 quái, 3 boss, 6 nền, 5 UI); `ArtMode` (HD mặc định, `--pixel-art`), `FxCandleFlame`, rim light quái; `test_hd_art.gd` 7, `tests/art/test_hd_art.py` 6. **Chờ G3** (`assets/hd/review/poses_*.png`, `backgrounds.png`, `ui.png`, `screenshots/`)
- [ ] UI: HUD, menu, bản đồ than chì, font đủ dấu tiếng Việt — **xong 2026-12-04 (D-073, chờ G3):** theme + font Liberation Serif, `FlameVessel` + `WaxDisplay` HD, góc ornament mọi menu, Title có nền; `test_hud_hd.gd`. **Còn lại:** bản đồ than chì HD (`MapOverlay` chỉ mới có khung), `panel_frame.png` lớn cho shop/dialogue nếu muốn
- [x] SFX (07 §5.2) — 36 âm tổng hợp bằng code + autoload `Sfx` (D-074, 2026-12-04); `test_sfx.gd` 9, `tests/audio/test_sfx_synth.py` 6. **User đã duyệt SFX (D-079).** Đã nối cả bước chân + mưa lặp (dưới mái nhỏ đi) + boss roar/slam Sentinel. Đã nối thêm cửa + Sigil. Đã nối thêm (D-083): cổng boss mở, coffin lift (thunk hai đầu), thắp Barge, đòn Snuffer/Gravewarden. Chưa nối: bước chân theo bề mặt, âm riêng cho coffin lift/Barge (đang mượn `lever`/`sconce`)
- [x] Nhạc: title, hub, R1, boss — Q21 đã trả lời (D-079): Claude tự soạn bằng code `tools/audio/synth_music.py` + autoload `Music` (D-080, 2026-12-04); `test_music.gd` 6, `tests/audio/test_music_synth.py` 7. **Chờ user nghe thử (G2).** Ducking khi telegraph/parry xong (D-081). Chưa làm: layer P3 boss, layer khám phá/nguy hiểm, nhạc ending/Barge/shop

## M7 — Playtest & polish
- [ ] Playtest 5+ người: chỗ chết nhiều, chỗ lạc, thời gian từng đoạn
- [ ] Chỉnh độ khó, vị trí Altar, runback
- [ ] Game-feel checklist (03 §11)
- [ ] Export Windows + Linux; thử Steam Deck

## Backlog (chưa xếp lịch)
- [x] **Test phụ thuộc thứ tự — ĐÃ SỬA (D-082, 2026-12-04):** không phải lỗi thứ tự mà là lỗi dữ liệu thật: sóng xung kích Phase 2 của Lychgate Sentinel sinh ra với đáy chạm đúng mặt nền (`shockwave_offset_y` 12 + nửa cao sóng 8 = nửa cao boss 20) nên đụng tile và biến mất ngay trong một số lần chạy (cả khi chơi thật). Đổi sang 10; thêm test hồi quy `test_phase2_shockwaves_travel_along_the_floor...`.
- Art quái/boss M6-3 còn thiếu: `parry_totem` (chưa có sprite), strip chết/hurt riêng (hiện HitFlash + hiệu ứng tan thành sáp `Fx.enemy_death`, D-075), VFX đạn/sóng xung kích (`Projectile`, shockwave, mound) vẫn là Polygon2D, Snuffer (áo tối) khó đọc trên nền R1 tối — cân nhắc viền sáng chọn lọc / rim light
- Art HD còn thiếu: ~~tileset HD R0/R1~~ → **đã có (D-085, chờ G3)**, HUD/menu dùng `assets/hd/ui/` (M6-4), ~~Taper thiếu pose / Snuffer thế thủ~~ → **đã vào game (D-084, 2026-12-04):** Taper có sheet 2 (chạy B, bám tường, lượn, niệm phép, chém lên/xuống, chết 2 giai đoạn, quỳ nghỉ), Snuffer có `parry_stance` riêng; còn thiếu pose `remelt`/`look_down` riêng (đang dùng `land`), Gutterling pose 2–3 hơi giống người (chỉ dùng pose 1), quái chưa có pose chết/hurt, overlay parry flash vẫn pixel
- Hitbox boss nhỏ hơn sprite (sprite ~42–47 px, thân 40–44 px) — duyệt ở G3, nếu cần chỉnh `body_size` trong `.tres` (D-063)
- Gravewarden arena 3 tầng (06 §5.2); arena Sentinel 1 màn hình + bệ (06 §4)
- Mega-room nhiều khoảng trống (vd `r1_04` 34/51 hàng trống) — rút gọn / thêm nội dung
- Telegraph đòn quái: **đã đối chiếu 03 (2026-12-04) — đúng spec**, không phải lỗi: lóe ấm 6 frame = 0.10 s trước hitbox (03 §3.2), thời gian telegraph phần lớn 0.4–0.6 s (≥ 0.4 s theo 03 §3.5). Chỉ `boss_snuffer_1` = 0.35 s (< 0.4) và `gloam_crow_summon` = 0.25 s (đòn nhanh ⇒ chỉ được gây 1 damage) — **Đã quyết (D-078, user giao quyền):** Snuffer #1 nâng lên 0.4 s; crow_summon giữ 0.25 s
- Map R0 chỉ bán ở R1 — thêm người bán map R0 hoặc cho sẵn
- Taper: `grapple_throw/_pull/swing`, `swim`, `comet_charge/comet` (07 §2) — vẽ khi làm ability tương ứng (D-068)
- [x] Ngọn lửa Taper biểu cảm (11 §8): cỡ theo Flame, nghiêng theo vận tốc, bùng khi parry, run khi bị đánh — xong 2026-12-04 (chưa xem burst/tremble bằng ảnh)
- VFX thay programmer art: `SlashVisual`/`ParrySpark` (Polygon2D) → art chém cỡ đúng hitbox (07 §4)
- Export (M7): thêm `assets/taper/anims.json` vào include filter (đọc bằng `FileAccess`, không phải resource)
- Golden art còn là programmer art (`taper_run` thực chất 4 pose, outline chọn lọc lỗi, Sconce chưa có `PointLight2D`) — sửa tay trên `.pxt` ở M6 (vòm nhọn nền R1 đã sửa ở M6-2)
- Tile R0/R1 lặp nhịp 16 px dễ thấy trên tường lớn — thêm biến thể (rêu, đá vỡ, hốc) + chọn ngẫu nhiên theo hash ô
- Nền parallax theo phòng: phòng trong nhà (`r0_01` Sexton's Chapel, hầm) vẫn dùng nền ngoài trời của vùng — cần bộ nền "interior" + chọn theo tag phòng
- R0 "sương thấp" mới là lớp nền tĩnh — thêm hạt sương trôi (như `RainZone`) nếu cần
- Chưa có playtest người chơi mới (Done của M4); G2 cho Gravewarden, Flicker, Ignite chưa làm
- Smoke Flicker, Glass Lantern, Censer Chain (+ swing), Comet
- Vùng tối + Sconce + Ossuary Hound (light-hunter AI)
- Pricket upgrade (Foundry Smith)
- Accessibility: assist mode (Q7), giảm flash, colorblind check
- Steam qua GodotSteam (achievements, cloud save)
- Input replay regression tests
- Speedrun timer
