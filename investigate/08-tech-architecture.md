# 08 — Tech & Architecture `[Engine: Godot 4 — CHỐT (D-013, thay cho Phaser ở D-004); chi tiết ĐỀ XUẤT]`

## 1. Stack
| Thành phần | Lựa chọn | Ghi chú |
|---|---|---|
| Engine | **Godot 4.7.x** (bản stable mới nhất tại 2026-11-29 là **4.7.2-stable**, phát hành 2026-08-18) | Dùng bản **standard** (GDScript), không cần .NET. **Agent:** phần lớn kiến thức training là Godot 4.0–4.4 → với API mới (TileMapLayer, physics interpolation, v.v.) hãy kiểm tra docs của đúng version trước khi dùng. **Không** dùng API Godot 3 (`KinematicBody2D`, `TileMap` cũ, `yield`, `export var`...) |
| Ngôn ngữ | **GDScript, static typing bắt buộc** | |
| Physics | Godot 2D physics, **60 ticks/s**; player & quái dùng `CharacterBody2D` | Bật *physics interpolation* để mượt trên màn hình 120/144 Hz |
| Level | ASCII graybox (§6) → **TileMapLayer** (collision) + lớp parallax pixel art đặt theo phòng | |
| Animation | `AnimatedSprite2D`/`SpriteFrames` cho frame-by-frame; **Skeleton2D + Bone2D + AnimationPlayer** cho boss cutout | Art pipeline: `12-ai-art-pipeline.md` |
| Ánh sáng | `PointLight2D` + `CanvasModulate` (phòng tối) + `LightOccluder2D` (tùy chọn) | Hợp tự nhiên với cơ chế Flame = tầm nhìn |
| Test | **GUT** hoặc **gdUnit4** (addon trong `game/addons/`) | Chạy headless |
| Desktop/Steam | Export native Windows/Linux; Steam qua **GodotSteam** (GDExtension) | Steam Deck: export Linux hoặc Proton |
| Save | JSON trong `user://` | |

**Cài đặt (M0):**
- ✅ **Đã cài (2026-11-29)** bằng `winget install GodotEngine.GodotEngine --version 4.7.2` → `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\`.
- Winget không tạo được alias (không có quyền admin) → đã tạo shim trong `%LOCALAPPDATA%\Microsoft\WinGet\Links\` (thư mục đã có trong user PATH):
  - `godot` → `Godot_v4.7.2-stable_win64_console.exe` (CLI có output console — dùng cho headless/test)
  - `godot-editor` → `Godot_v4.7.2-stable_win64.exe` (mở editor)
  - Trong Git Bash gọi `godot.cmd`. Shell mở trước khi cài cần mở lại mới nhận PATH.
- Kiểm tra: `godot --version`; `godot --headless --path game --quit` (project load không lỗi).

**Vì sao hợp với AI agent:** `.gd`, `.tscn`, `.tres`, `project.godot` đều là **text** → agent đọc/sửa trực tiếp; chạy test headless từ CLI. Lưu ý: chỉnh `.tscn` bằng tay phải giữ đúng `[ext_resource]`/`uid` — ưu tiên tạo node bằng code hoặc để importer sinh scene.

## 2. Cấu trúc thư mục `game/`
```
game/
  project.godot
  addons/                          # gut hoặc gdUnit4, godotsteam (sau)
  assets/
    palette/vesper32.json .gpl .hex   # bảng màu chuẩn (11 §4, 12 §3)
    _src/**/*.pxt                     # sprite dạng text (source of truth ≤ 32px)
    _prompts/                         # prompt record cho asset sinh bằng model
    _golden/                          # golden set đã duyệt
    sprites/ backgrounds/ tilesets/ audio/{music,sfx}/ fonts/ shaders/
    CREDITS.md
  data/
    tuning/player_tuning.tres      # PlayerTuning resource — mọi số liệu ở 03
    enemies/*.tres                 # EnemyData
    sigils/*.tres                  # SigilData
    abilities.tres  shop.tres
    strings/strings.csv            # keys,en,vi  (Godot import → Translation)
  rooms/
    ascii/<region>/<room_id>.txt   # graybox source (§6)
    <region>/<room_id>.tscn        # scene phòng (importer sinh, art pass chỉnh tay)
  src/
    autoload/
      game_state.gd     # flags, inventory, abilities, obol, remnant
      save_system.gd    # JSON user://
      event_bus.gd      # signal toàn cục
      room_manager.gd   # load/unload phòng, cửa, fade
      input_manager.gd  # gom input → InputSnapshot mỗi physics frame
      hitstop.gd  audio_manager.gd  debug_tools.gd
    player/
      player.tscn  player.gd
      states/*.gd                  # 1 file/state
    combat/
      hitbox.gd  hurtbox.gd  damage_info.gd  health.gd
    enemies/
      enemy_base.gd
      <enemy_id>/<enemy_id>.tscn + .gd
    bosses/<boss_id>/...
    world/
      room.gd  door.gd  votive_altar.gd  hazard.gd  sconce.gd
      breakable_wall.gd  gloam_veil.gd  lever.gd  water_body.gd  rain_zone.gd
      guttered_remnant.gd  funeral_barge.gd  safe_point.gd  camera_rig.gd
    ui/  hud/  map/  menus/  dialogue/
    tools/
      (art tools Python ở game/tools/art/ — xem 12 §4–5)
      ascii_room_importer.gd       # chạy headless: ASCII → .tscn
      validate_map.gd              # kiểm tra door + gating reachability
  tests/
    unit/  integration/
```

## 3. Kiến trúc cốt lõi

### 3.1 Project settings
| Setting | Giá trị |
|---|---|
| `display/window/size/viewport_width/height` | **640 × 360** (cửa sổ mặc định 1920 × 1080 qua `window_width/height_override`) |
| `display/window/stretch/mode` | `viewport` |
| `display/window/stretch/aspect` | `keep` (letterbox)  · `stretch/scale_mode` = `integer` |
| `rendering/textures/canvas_textures/default_texture_filter` | `Nearest` (pixel art) · `rendering/2d/snap/snap_2d_transforms_to_pixel` = bật |
| `physics/common/physics_ticks_per_second` | 60 |
| `physics/common/physics_interpolation` | bật |
| Renderer | **Compatibility** (OpenGL) hoặc Mobile — nhẹ, đủ cho 2D, chạy tốt trên iGPU/Deck `[TUNE: thử Forward+ nếu cần hiệu ứng]` |

### 3.2 Player — FSM
- `CharacterBody2D`, collision 12×26. Movement tự tính (accel/decel/gravity riêng theo 03) rồi `move_and_slide()`; `floor_snap_length` nhỏ, `floor_max_angle` mặc định (không có dốc trong level).
- `InputManager` tạo `InputSnapshot` mỗi `_physics_process`: `move_x, move_y, jump_pressed, jump_held, attack_pressed, dash_pressed, cast_pressed, cast_held, grapple_pressed, interact_pressed`. Player chỉ đọc snapshot → dễ test, dễ replay, agent inject input được.
- **2 lớp state song song:**
  - Locomotion: `Idle, Run, Jump, Fall, Dash, WallSlide, WallJump, Glide, Swim, Grapple, Swing, CometCharge, Comet, Hurt, Dead, Rest, Cutscene`
  - Action: `None, Attack(dir), Remelt, Cast(spell)`
- Hằng số đọc từ `PlayerTuning` (`class_name PlayerTuning extends Resource`, `@export` từng trường).

### 3.3 Combat
- `Hitbox` / `Hurtbox` = `Area2D`. Collision layers:

| Layer | Dùng cho |
|---|---|
| 1 world | tile, platform |
| 2 player_body | |
| 3 enemy_body | |
| 4 player_hitbox | |
| 5 player_hurtbox | |
| 6 enemy_hitbox | |
| 7 enemy_hurtbox | |
| 8 hazard | |
| 9 interactable | Altar, NPC, cửa |
| 10 pogo_surface | gai, vật pogo được |
| 11 light_sensor | quái săn ánh sáng |

- `DamageInfo` (RefCounted): `amount: int, source: Node, direction: Vector2, knockback: float, kind: Kind {SLASH, SPELL, CONTACT, HAZARD}, can_clash: bool, attack_id: int`.
- Một entity nhận damage 1 lần / `attack_id`.
- **Hitstop:** `Hitstop` autoload tạm dừng `process_mode` (hoặc cờ `frozen`) của các node liên quan N frame — **không** dùng `Engine.time_scale` toàn cục.
- Pogo: hitbox chém xuống chạm `pogo_surface`/quái → `velocity.y = pogo_velocity`, reset dash & double jump.

### 3.4 Room & thế giới
- **Mỗi phòng 1 scene**, root `Room` (`room.gd`): `room_id`, `region_id`, `bounds: Rect2`, `tags: PackedStringArray` (`dark`, `rain`, `boss`...), các `Door` con (`door_id`, `target_room_id`, `target_door_id`), `SafePoint`, entity.
- `RoomManager.enter(room_id, door_id)`: fade out → `queue_free` phòng cũ → instance phòng mới → đặt player ở door đích (giữ velocity) → fade in. Preload phòng kề bằng `ResourceLoader.load_threaded_request`.
- **Persistence:** object thay đổi vĩnh viễn có `persist_id = "<room_id>/<node_name>"`; `_ready()` đọc `GameState.flags`.
- **Respawn quái:** quái thường lưu trong `GameState.session_kills` (xóa khi nghỉ Altar); quái unique lưu vào `flags`.
- **Hazard respawn:** về `SafePoint` gần nhất đã chạm.
- **Phòng tối:** tag `dark` → `CanvasModulate` màu gần đen; Taper có `PointLight2D` với `texture_scale` = f(Flame) theo công thức 03 §5.1; Sconce = `PointLight2D` cố định.

### 3.5 GameState (autoload)
```gdscript
var abilities: PackedStringArray          # "dash","ignite","wall_cling",...
var spells: Dictionary                    # {"spell_shot": 1}
var wax_max: int; var wax: int
var flame: int; var flame_cap: int; var thread_count: int
var wax_shards: int; var pricket_level: int; var inches: int
var sigils_owned: PackedStringArray; var sigils_equipped: PackedStringArray
var obol: int
var remnant: Dictionary                   # {} hoặc {room_id, x, y, obol}
var respawn: Dictionary                   # {room_id, altar_id}
var flags: Dictionary                     # persist_id -> Variant
var session_kills: Dictionary             # persist_id -> true
var map_data: Dictionary                  # {regions_owned, rooms_visited, pins}
var play_time_sec: float; var deaths: int
```

## 4. Save format (JSON) — `user://save_<slot>.json`
```json
{
  "version": 1,
  "saved_at": "2026-11-29T10:00:00Z",
  "play_time_sec": 1234,
  "player": {
    "wax_max": 5, "thread_count": 0, "pricket_level": 0,
    "abilities": ["dash"], "spells": { "spell_shot": 1 },
    "wax_shards": 2, "inches": 3,
    "sigils_owned": ["kindling"], "sigils_equipped": ["kindling"],
    "obol": 340
  },
  "respawn": { "room_id": "r1_02", "altar_id": "altar_a" },
  "remnant": { "room_id": "r1_05", "x": 412, "y": 288, "obol": 120 },
  "flags": { "r0_07/boss_lychgate_sentinel": true, "r1_03/lever_a": true },
  "map": { "regions_owned": ["r0"], "rooms_visited": ["r0_01", "r0_02"], "pins": [] },
  "stats": { "deaths": 3 }
}
```
- Save khi **nghỉ Altar** + autosave sau khi nhận ability/thắng boss.
- Có `version` + hàm migrate.

## 5. Data-driven & i18n
- Tuning, stats quái, Sigil, giá shop → `Resource` `.tres` (chỉnh trong editor; agent cũng sửa được bằng text).
- Text → `data/strings/strings.csv` (`keys,en,vi`), Godot import thành Translation; code dùng `tr("KEY")`. Không hardcode chuỗi.

## 6. ASCII Room Format (graybox) ⭐
Thiết kế phòng bằng text → `ascii_room_importer.gd` sinh `.tscn` (TileMapLayer collision + node đặc biệt). Rất hợp làm việc với AI.

`rooms/ascii/r0/r0_02.txt`:
```
# room: r0_02
# region: r0
# name: Fallen Bridge
# tags:
# doors: L=r0_01:R  R=r0_03:L
# entities: E1=gutterling  S1=safe_point
........................................
........................................
L......................................R
L......................................R
#######.......====.........S1....#######
#######wwwwwwwwwwwwwwwwwwwwwwwwww#######
########################################
```
| Ký tự | Ý nghĩa |
|---|---|
| `.` | trống |
| `#` | tile đặc |
| `=` | one-way platform |
| `^` | gai (hazard, pogo được) |
| `~` | nước nông (không hazard) |
| `w` | nước sâu (hazard nếu chưa có Glass Lantern) |
| `%` | tường phá được |
| `G` | Gloam Veil |
| `C` | sàn nứt (Molten Drop) |
| `H` | Iron Ring / Chandelier (Censer Chain) |
| `m` | mái che (chặn mưa phía dưới; collision như `=`) |
| `L` `R` `U` `D` | cửa cạnh trái/phải/trên/dưới (target trong header `doors`) |
| `P` | player spawn (phòng test) |
| `A` | Votive Altar |
| `o` | Sconce |
| `E1..E9`, `S1..S9` | entity theo header `entities` (2 ký tự, đặt tại ô đầu) |
- 1 ký tự = 1 tile 16×16. 1 màn hình = 40 cột × 22–23 hàng. Mưa: tag `rain` cho cả phòng (mái `m` chặn).
- Chạy: `godot --headless --path game -s res://src/tools/ascii_room_importer.gd -- res://rooms/ascii` → sinh/cập nhật `rooms/<region>/<room_id>.tscn`.
- Importer **chỉ ghi đè** node do nó sinh (đặt trong node con `Generated`); art và chỉnh tay đặt ngoài `Generated` để không bị mất khi import lại.

## 7. Debug tools (chỉ khi `OS.is_debug_build()`)
| Phím | Chức năng |
|---|---|
| F1 | Hiện hitbox/hurtbox/collision + state player (hoặc bật *Visible Collision Shapes*) |
| F2 | God mode |
| F3 | Teleport tới room/door bất kỳ |
| F4 | Bật/tắt toàn bộ ability |
| F5 | +1000 Obol, full Flame |
| F6 | Slow-mo ×0.25 |
| F7 | Reset flags phòng hiện tại |
| F9 | Overlay tuning, chỉnh số runtime |

**Command-line hooks cho agent** (đọc `OS.get_cmdline_user_args()`):
```
godot --path game -- --room=r1_05 --door=L --grant=all --god
godot --path game -- --input-script=res://tests/scripts/jump_gap.json --screenshot=user://shot.png --quit-after=180
```
- `--input-script`: danh sách `{frames, input}` đưa vào `InputManager` → chơi tự động, deterministic.
- `--screenshot`: chụp viewport sau N frame (`get_viewport().get_texture().get_image().save_png()`). **Lưu ý:** chế độ `--headless` không render → chụp màn hình phải có renderer thật nhưng **không cần cửa sổ thật**: chạy dưới màn hình ảo `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path <abs>/game ...` (cài một lần: `sudo apt install xvfb`) → không hiện gì trên desktop của user. Chi tiết + lệnh mẫu: `game/README.md` mục "Screenshots without a visible window". Hoặc dùng `--write-movie` để ghi video/PNG sequence.

## 8. Testing
- **Unit (GUT/gdUnit4, headless):** jump math (cao ≈ 216 px, xa ≈ 276 px), DamageInfo/attack_id, save/load round-trip, logic Remnant, shop, ASCII parser.
- **Integration headless:** load từng room scene không lỗi; mọi door có target hợp lệ & đối xứng; `persist_id` duy nhất.
- **Scripted play:** `--input-script` + assert state cuối (vị trí player, flag) → regression cho movement.
- **`validate_map.gd`:** BFS reachability theo tập ability → phát hiện softlock.
- Lệnh chuẩn (ghi vào `game/README.md` khi tạo): `godot --headless --path game -s res://addons/gut/gut_cmdln.gd -gexit` (GUT; lọc theo file bằng `-gselect=test_x.gd`, KHÔNG phải `-gtest=`) — kiểm tra cú pháp đúng với version addon đã cài.

## 9. Quy ước code
- Static typing bắt buộc (`var speed: float = 0.0`, `func f(x: int) -> void`); bật cảnh báo untyped thành error trong project settings (`debug/gdscript/warnings/untyped_declaration`).
- snake_case file/hàm/biến; PascalCase `class_name`; data id snake_case (`spell_shot`, `lychgate_sentinel`).
- Không logic gameplay trong UI; UI lắng nghe `EventBus`.
- Mỗi state player/AI 1 file, < 150 dòng.
- Comment tiếng Anh; docs thiết kế tiếng Việt.

## 10. Hiệu năng
- 60 FPS ổn định trên laptop iGPU tầm trung & Steam Deck.
- Texture import **Lossless**, không mipmap, filter Nearest.
- Chuyển phòng < 0.3 s (preload phòng kề bằng threaded loading).
