# Decision Log

> Thêm entry mới ở **cuối bảng**, ID tăng dần. Trạng thái: **CHỐT** (user đồng ý) · **ĐỀ XUẤT** (chờ user) · **BỎ** (đã hủy, ghi lý do) · **THAY THẾ bởi D-xxx**.

| ID | Ngày | Quyết định | Trạng thái | Ai | Lý do / ghi chú |
|---|---|---|---|---|---|
| D-001 | 2026-11-29 | Thể loại: metroidvania 2D side-scrolling, hơi soulslike | **CHỐT** | User | Yêu cầu ban đầu |
| D-002 | 2026-11-29 | Chỉ lấy cảm hứng cơ chế thể loại; không copy tên/nhân vật/art/level/nhạc/tên kỹ năng của Hollow Knight hay game khác | **CHỐT** | User + Claude | Tính nguyên bản & pháp lý |
| D-003 | 2026-11-29 | Thiết kế lưu trong `investigate/` để chuyển giao giữa các AI agent; quy trình trong AGENTS.md | **CHỐT** | User | Yêu cầu ban đầu |
| D-004 | 2026-11-29 | Engine: TypeScript + Phaser 4 | THAY THẾ bởi D-013 | User | User chọn lúc đầu, sau đó đổi ý |
| D-005 | 2026-11-29 | Art: **vẽ tay HD**, độ phân giải tham chiếu 1920×1080, collision tile 48 px | THAY THẾ bởi D-015 | User | Đề xuất ban đầu của agent là pixel art 640×360 — user không chọn. Rủi ro chi phí art → M5 art style test, Q16 |
| D-006 | 2026-11-29 | Bối cảnh: **Nến Gothic** — thành phố **Vespergrave**, nhân vật **Taper** (cây nến sống), Gloam, Chuông Bình Minh | **CHỐT** (hướng) | User | User từ chối bối cảnh dân gian Việt Nam ("Đèn Tàn") → chọn trong 4 phương án mới. Chi tiết story vẫn ĐỀ XUẤT |
| D-007 | 2026-11-29 | Tài nguyên trung tâm: **Flame** = hồi máu (Remelt) + phép + tầm nhìn — tầm nhìn **chỉ trong phòng tag `dark`** | **CHỐT** | User | Q6 |
| D-008 | 2026-11-29 | Không stamina, không stat level-up | ĐỀ XUẤT | Claude | Q11 |
| D-009 | 2026-11-29 | Chết: mất Obol, Guttered Remnant tại chỗ chết, **chạm để lấy lại**, Flame cap 66 | **CHỐT** | User | Q5 |
| D-010 | 2026-11-29 | Phòng = scene riêng (room-based); graybox bằng ASCII room format | ĐỀ XUẤT | Claude | Thân thiện agent; 08 §6 |
| D-011 | 2026-11-29 | Code tiếng Anh; docs tiếng Việt; tên riêng in-game tiếng Anh; text qua string table EN/VN | ĐỀ XUẤT | Claude | Q8 |
| D-012 | 2026-11-29 | Vertical slice = R0 Lychgate + R1 Weeping Necropolis (~28 phòng, Lychgate Sentinel, Snuffer #1, Gravewarden) | ĐỀ XUẤT | Claude | 05 §5, 09 M4 |
| D-013 | 2026-11-29 | Engine: **Godot 4.7.x** (stable mới nhất 4.7.2), GDScript static typing; test GUT/gdUnit4 headless; export native + GodotSteam | **CHỐT** | User | User yêu cầu chuyển từ Phaser sang Godot. Thay D-004 |
| D-014 | 2026-11-29 | Milestone **M5 Art bible & golden set** trước khi sản xuất art hàng loạt | ĐỀ XUẤT | Claude | Giữ nhất quán art do AI tạo |
| D-015 | 2026-11-29 | Art: **pixel art 640×360**, tile 16 px, palette khóa 32 màu (Vesper 32). Mọi số liệu tuning quy về đơn vị 640×360 | **CHỐT** | User | Vẽ tay HD quá tốn công cho game 12–15h; user đồng ý theo đề xuất ban đầu. Thay D-005 |
| D-016 | 2026-11-29 | Thời lượng mục tiêu **12–15h** (critical path ≈ 10h); thêm 3 vùng R8 Sunken Archive, R9 Undercroft Canals, R10 Ashen Orangery (optional); ability A9 Bell Resonance; ~22 boss/mini-boss | **CHỐT** thời lượng; nội dung ĐỀ XUẤT | User + Claude | Q9 |
| D-017 | 2026-11-29 | Art do **AI agent** tạo theo pipeline `12-ai-art-pipeline.md` (`.pxt` text sprite, quantize, validator, golden set) | **CHỐT** (pipeline ĐỀ XUẤT) | User | Q16 |
| D-018 | 2026-11-29 | **Parry bằng chém đúng lúc**: không nút riêng; cửa sổ 6 f từ khi hitbox địch bật; Perfect Parry (+22 Flame, choáng, đánh bật đạn) vs Clash; đòn parry được lóe ấm, không parry được có khói tím | **CHỐT** cơ chế; số liệu [TUNE] | User | Q4; thay cơ chế "clash tự nhiên" cũ |
| D-019 | 2026-11-29 | Art bible: "tranh khắc gỗ dưới ánh nến"; **màu lửa = phe** (cam = thân thiện, tím = Gloam, không lửa = trơ); shape language giọt sáp / vòm nhọn / chuông; checklist chống AI slop | **CHỐT** (hướng; chi tiết chốt ở golden set) | User | Yêu cầu "ngôn ngữ chung, không AI slop" — `11-visual-design-language.md`, Q22 |
| D-020 | 2026-11-29 | Ưu tiên **tiết kiệm token** trong mọi quy trình agent (asset nhỏ bằng text, không sinh lại thứ đã duyệt, review gộp) | **CHỐT** | User | Q9 |
| D-021 | 2026-11-29 | Công cụ art: **hybrid, ưu tiên miễn phí** — `.pxt` do agent viết cho asset nhỏ; ảnh lớn dùng model ảnh **đã có sẵn** trong subscription của user (Codex/Gemini) hoặc chạy local miễn phí; PixelLab (trả phí) chỉ khi user đồng ý | **CHỐT** | User | Q20 |
| D-022 | 2026-11-29 | `game/project.godot` theo 08 §3.1 (640×360, stretch `viewport`/`keep`/`integer`, Nearest, Compatibility). Dòng task M0 trong 09 từng ghi 1920×1080/canvas_items/Linear (lỗi thời từ D-005) → đã sửa theo 08. Thêm `src/main.tscn` rỗng làm main scene tạm (Godot không chạy `--quit` nếu thiếu main scene) | ĐỀ XUẤT | Claude | Theo D-015; 09 M0 |
| D-023 | 2026-11-29 | Input Map (03 §10) trong `project.godot`: 12 action (`move_left/right/up/down`, `jump`, `attack`, `dash`, `cast`, `grapple`, `interact`, `map`, `pause`); phím dùng `physical_keycode`, mọi event `device=-1`; deadzone 0.25 (di chuyển) / 0.5 (còn lại). **Phím A bỏ khỏi `cast`** (trùng đi trái WASD) → `cast` = L / pad B. `interact` gán cùng phím ↑/W với `move_up` (logic chọn theo ngữ cảnh). Trigger pad (RT=dash, LT=grapple) bind bằng trục | ĐỀ XUẤT | Claude | 03 §10 |
| D-024 | 2026-11-29 | Test framework = **GUT 9.7.1** (không gdUnit4): addon chép vào `game/addons/gut`, bật trong `[editor_plugins]`, cấu hình `game/.gutconfig.json`. `debug/gdscript/warnings/untyped_declaration=2` (error) theo 08 §9 (addon được loại trừ mặc định). File `.uid` do Godot sinh được commit (khuyến nghị chính thức). `--quit-after` = số **physics frame** | ĐỀ XUẤT | Claude | 08 §1, §8, §9 |
| D-025 | 2026-11-29 | Sửa số liệu lỗi thời trong 09 (M1 unit test): nhảy cao 216→**72 px**, nhảy xa 276→**≈92 px** (tolerance ±4 / ±8) — là hệ 1920×1080 cũ nhân 3; 03 §2 (640×360, D-015) là chuẩn | ĐỀ XUẤT | Claude | 03 §2, 09 M1 |
| D-026 | 2026-11-29 | Input: `InputSnapshot` (08 §3.2) tạo mỗi physics frame bởi autoload `InputManager` (priority -1000). `--input-script` = JSON `[{frames, input}]`, `input` mô tả nút **đang giữ** (move_x/move_y, jump/attack/dash/cast/grapple/interact); cạnh nhấn `*_pressed` được suy ra tự động → cùng dạng với input thật; sau khi hết script trả snapshot rỗng. Autoload `DebugTools` đặt **đầu** danh sách để các autoload khác đọc được cờ cmdline trong `_ready` | ĐỀ XUẤT | Claude | 08 §3.2, §7 |
