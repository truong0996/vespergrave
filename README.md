# Vespergrave (working title)

Game **metroidvania 2D** side-scrolling, **soulslike-lite**, bối cảnh gothic dark fantasy. Làm bằng **Godot 4.7 (GDScript)**.

Bạn là **Taper**, một cây nến nhỏ được rót từ mẩu sáp sạch cuối cùng của **Vespergrave**, thành phố nơi người chết được giữ lại dưới dạng nến canh thức. Chuông Bình Minh đã bị đập vỡ, đêm canh không bao giờ kết thúc, và **the Gloam** (nỗi đau không được buông bỏ) đang nuốt chửng thành phố. Hãy đi qua nghĩa địa mưa, hầm hài cốt, xưởng nến, thánh đường ngập nước và tháp chuông để thu 4 Mảnh Chuông.

## Điểm nhấn thiết kế
- **Wax / Flame / Soul** là hệ tài nguyên cốt lõi. Flame cấp phép và tầm nhìn trong vùng tối. Hồi máu dùng Soul: giữ nút hồi 2 s, mỗi 33 Soul đổi lấy +1 Wax.
- **Parry** bằng cách chém đúng lúc, không có nút riêng.
- **Chết** thì mất Obol, chạm Remnant để lấy lại.
- Thời lượng dự kiến 12–15 giờ, 11 vùng. Bản vertical slice hiện tại gồm R0 Lychgate và R1 Weeping Necropolis (28 phòng, 5 quái, 3 boss).

## Trạng thái
Đang ở **M6 — Slice art & audio**. M0–M5.5 đã xong. Game chạy được: có 28 phòng, chiến đấu, 4 NPC, Sigil, bản đồ, menu, SFX và nhạc procedural, art HD do AI tạo. Chi tiết và việc tiếp theo ở [`investigate/session-log.md`](investigate/session-log.md) và [`investigate/09-roadmap-backlog.md`](investigate/09-roadmap-backlog.md).

## Chạy thử
Cần **Godot 4.7.x** (lệnh `godot`). Chạy từ thư mục gốc repo:

```bash
godot-editor game/project.godot     # mở editor, nhấn F5
godot --path game                   # chạy thẳng
godot --path game -- --room=r1_05 --grant=all --god   # vào thẳng một phòng (debug)
```

Chạy test (GUT, headless) và test công cụ Python:

```bash
godot --headless --path game --import
godot --headless --path game -s res://addons/gut/gut_cmdln.gd -gexit
python3 -m unittest discover -s game/tests/art && python3 -m unittest discover -s game/tests/audio
```

Cờ dòng lệnh, phím debug, chụp ảnh bằng `xvfb-run` và cách import art HD: xem [`game/README.md`](game/README.md).

## Cấu trúc repo
| Thư mục | Nội dung |
|---|---|
| `game/` | Project Godot: `src/` (code), `data/` (tuning `.tres`), `rooms/`, `assets/`, `tests/`, `tools/` |
| `investigate/` | Tài liệu thiết kế (tiếng Việt): vision, cơ chế, map, quái/boss, art bible, kiến trúc, roadmap, decision-log, session-log |
| `art-inbox/` | Ảnh thô và prompt sinh ảnh, nằm ngoài Godot, đưa vào game qua `game/tools/art/hd_import.py` |

Điểm vào của tài liệu thiết kế là [`investigate/README.md`](investigate/README.md). Mọi quyết định đã chốt nằm ở [`investigate/decision-log.md`](investigate/decision-log.md).

## Tính nguyên bản
Game chỉ lấy cảm hứng *thể loại* từ Hollow Knight, Dark Souls, Blasphemous, Ori... và không dùng tên, nhân vật, cốt truyện, art, nhạc hay layout của game có sẵn.

## Làm việc với AI agent
Dự án được phát triển cùng AI agent theo từng task nhỏ. Agent cần đọc [`AGENTS.md`](AGENTS.md) và [`investigate/WORKFLOW.md`](investigate/WORKFLOW.md) trước khi làm.
