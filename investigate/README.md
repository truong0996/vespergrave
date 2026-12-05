# VESPERGRAVE (working title) — Design Investigation

> Game 2D **metroidvania**, side-scrolling, **soulslike-lite**, lấy cảm hứng *thể loại* từ Hollow Knight / Dark Souls / Blasphemous / Ori.
> Bối cảnh: **gothic dark fantasy** — một cây nến sống đi xuyên thành phố nghĩa địa chìm trong hoàng hôn vĩnh cửu.

| Thuộc tính | Giá trị |
|---|---|
| Phase hiện tại | **Pre-production / Design** — CHƯA có code |
| Engine | **Godot 4.7.x** (GDScript, static typing) |
| Art | **Pixel art 640×360**, palette 32 màu, do **AI agent** tạo theo art bible |
| Thời lượng | **12–15 giờ** |
| Ngày tạo | 2026-11-29 |
| Ngôn ngữ docs | Tiếng Việt (thuật ngữ kỹ thuật & tên riêng in-game giữ tiếng Anh) |
| Ngôn ngữ code | **English** — map tên EN ↔ VN ↔ code id trong `glossary.md` |

---

## Elevator pitch

*Bạn là **Taper**, một cây nến nhỏ được rót từ mẩu sáp sạch cuối cùng của **Vespergrave** — thành phố nơi người chết được giữ lại dưới dạng nến canh thức. Chuông Bình Minh đã bị đập vỡ, đêm canh không bao giờ kết thúc, và **the Gloam** — nỗi đau không được buông bỏ — đang nuốt chửng thành phố. Hãy đi qua nghĩa địa mưa, hầm hài cốt, xưởng nến, thánh đường ngập nước và tháp chuông để thu 4 Mảnh Chuông... và khám phá: bạn là ngọn nến của ai?*

**Twist cốt lõi:** **Flame là tài nguyên duy nhất** — vừa để hồi máu (Remelt), vừa để dùng phép, vừa là **tầm nhìn** trong vùng tối. Mỗi lần tự chữa lành là một lần thế giới tối lại.

---

## Mục lục (đọc theo thứ tự)

| # | File | Nội dung | Trạng thái |
|---|---|---|---|
| 0 | [AGENTS.md](AGENTS.md) | Hướng dẫn cho AI agent tiếp theo (Codex/Gemini/Claude) | ✅ |
| 0b | [WORKFLOW.md](WORKFLOW.md) | **Cách mở phiên agent (câu lệnh mẫu)**, giao thức mỗi phiên, Gate human-in-the-loop | ✅ |
| 1 | [01-vision-pillars.md](01-vision-pillars.md) | Tầm nhìn, pillars, "soulslike-lite" nghĩa là gì, non-goals | 🟡 |
| 2 | [02-world-story.md](02-world-story.md) | Vespergrave, lore, Taper, NPC, Warden, 3 ending | 🟡 |
| 3 | [03-core-mechanics.md](03-core-mechanics.md) | Di chuyển, chiến đấu, Wax/Flame, vòng lặp chết, **số liệu tuning** | 🟡 |
| 4 | [04-progression.md](04-progression.md) | Ability gating, phép, Sigil, nâng cấp, bản đồ, fast travel | 🟡 |
| 5 | [05-world-map-levels.md](05-world-map-levels.md) | 11 vùng, đồ thị gating, critical path, quy tắc level design, **danh sách phòng vertical slice** | 🟡 |
| 6 | [06-enemies-bosses.md](06-enemies-bosses.md) | Quái, boss, spec chi tiết Lychgate Sentinel & Gravewarden | 🟡 |
| 7 | [07-art-audio.md](07-art-audio.md) | Thông số art, animation list, HUD, VFX, âm nhạc/SFX | 🟡 |
| 8 | [08-tech-architecture.md](08-tech-architecture.md) | Godot setup, kiến trúc, cấu trúc thư mục, save format, **ASCII room format**, debug/test hooks | 🟡 |
| 9 | [09-roadmap-backlog.md](09-roadmap-backlog.md) | Milestones M0–M8, backlog có acceptance criteria | 🟡 |
| 10 | [10-open-questions.md](10-open-questions.md) | Câu hỏi đã trả lời + **còn mở** | 🟠 Q20, Q22 |
| 11 | [11-visual-design-language.md](11-visual-design-language.md) | **Art bible**: ý tưởng hình ảnh, màu lửa = phe, shape language, palette Vesper 32, quy tắc pixel, checklist chống AI slop | 🟡 chờ duyệt |
| 12 | [12-ai-art-pipeline.md](12-ai-art-pipeline.md) | Quy trình AI agent tạo art: `.pxt`, quantize, validator, golden set, tiết kiệm token | 🟡 |
| — | [decision-log.md](decision-log.md) | Nhật ký quyết định | living doc |
| — | [sessions/](sessions/) | Nhật ký phiên: mỗi phiên 1 file `YYYY-MM-DD-<login>-<slug>.md` (WORKFLOW §9) | living doc |
| — | [glossary.md](glossary.md) | Thuật ngữ EN ↔ VN ↔ code id | living doc |

**Trạng thái:** ✅ xong · 🟡 đề xuất, chờ user review · 🔴 chờ quyết định · ⛔ bỏ
**Nhãn trong docs:** `[CHỐT]` user đã đồng ý · `[ĐỀ XUẤT]` agent đề xuất · `[TODO]` chưa thiết kế · `[TUNE]` số khởi điểm, chỉnh khi playtest.

---

## Các quyết định chính (chi tiết: decision-log.md)

| Hạng mục | Hiện tại | Trạng thái |
|---|---|---|
| Thể loại | Metroidvania 2D side-scroll, soulslike-lite | **CHỐT** |
| Tính nguyên bản | Chỉ lấy cảm hứng cơ chế; không copy tên/nhân vật/art/level/nhạc | **CHỐT** |
| Engine | Godot 4.7.x, GDScript (đã thử chọn Phaser rồi đổi sang Godot) | **CHỐT** |
| Art | Pixel art 640×360, tile 16 px, AI agent vẽ (đã thử chọn vẽ tay HD rồi đổi) | **CHỐT** |
| Bối cảnh | Nến Gothic — Vespergrave / Taper (không dùng chủ đề Việt Nam) | **CHỐT** hướng |
| Cơ chế lõi | Flame = hồi máu + phép + tầm nhìn (chỉ phòng tối) | **CHỐT** |
| Parry | Chém đúng lúc = parry, không nút riêng | **CHỐT** |
| Chết | Mất Obol, chạm Remnant để lấy lại | **CHỐT** |
| Thời lượng | 12–15h (11 vùng, ~22 boss) | **CHỐT** |
| Art bible | Tranh khắc gỗ dưới ánh nến; màu lửa = phe | ĐỀ XUẤT |
| Vertical slice | R0 Lychgate + R1 Weeping Necropolis, ~28 phòng, 30–45 phút | ĐỀ XUẤT |

## Bước tiếp theo
1. User duyệt hướng art bible (`11`) và chọn công cụ sinh ảnh (Q20, Q22).
2. Bắt đầu **M0** (cài Godot 4.7.2, tạo project `game/` trong thư mục gốc `F:\temp\my-stuff\vespergrave\`) — xem `09-roadmap-backlog.md`.
