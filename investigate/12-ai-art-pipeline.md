# 12 — AI Art Pipeline `[ĐỀ XUẤT]`

> ⚠️ **2026-11-30 (D-071): art gốc HD 1920×1080; ảnh do user cấp từ Codex/Gemini.** Quy trình `.pxt`/quantize/validator dưới đây áp dụng cho **art pixel cũ (placeholder)**; quy trình HD (nhận ảnh → cắt/rig → tích hợp, kiểm tra bằng screenshot 1080p) sẽ viết ở task art HD đầu tiên.
>
> User quyết định (Q16): **AI agent vẽ art**. File này quy định *cách* agent tạo asset để giữ đúng `11-visual-design-language.md`, tiết kiệm token, và tái lập được.
> Tool trong file này **chưa được code** — sẽ làm ở M5 (xem 09).

## 1. Nguyên tắc
1. **Palette-locked:** mọi asset cuối cùng là ảnh **indexed theo Vesper 32**. Output nào của model sinh ảnh cũng phải qua *quantize → validate*.
2. **Text là nguồn gốc (source of truth) cho asset nhỏ:** asset ≤ 32×32 lưu dạng **lưới ký tự** (`.pxt`) → agent nào cũng đọc/sửa được bằng text, diff được trong git, rẻ token.
3. **Golden set trước, sản xuất sau:** không sản xuất hàng loạt cho tới khi user duyệt golden set.
4. **Không sinh lại thứ đã duyệt.** Mọi prompt/tham số được lưu lại để tái lập.
5. **Model-agnostic:** Claude/Codex/Gemini hay model sinh ảnh nào cũng được, miễn đầu ra qua đúng pipeline.

## 2. Golden set (M5) — "bộ mẫu chuẩn"
Bộ asset được user duyệt; mọi asset sau phải đặt cạnh để so sánh:
- Taper: idle (6 frame), run (8), attack_side (4) + ngọn lửa
- 1 quái nhỏ (Gutterling) + 1 elite (Lychgate Guard)
- Tileset R1 (đá, mép sáng, one-way, gai, mái che) ~24 tile
- 1 phòng R1 hoàn chỉnh: 3 lớp parallax + mưa + Altar + Sconce
- HUD + 10 glyph font + 4 icon
Lưu ở `game/assets/_golden/` + ảnh contact sheet `investigate/golden-set.png` (sau khi duyệt).

## 3. Định dạng `.pxt` (palette-indexed text sprite)
```
# asset: gutterling_walk
# size: 24x16
# palette: vesper32
# tags: enemy, gloam
# frames: 2
--- frame 0 ---
........................
.........0000...........
........0qrr00..........
...
--- frame 1 ---
...
```
Bảng ký hiệu Vesper 32 (1 ký tự = 1 màu; `.` = trong suốt):
| Ramp | Ký hiệu (tối → sáng) |
|---|---|
| N Night | `0 1 2 3` |
| S Stone | `4 5 6 7 8 9` |
| W Wax | `w x y z` |
| F Flame | `f g h i j` |
| G Gloam | `p q r s` |
| B Bronze | `b c d` + `e` (patina) |
| T Water | `t u v` |
| R Rose | `k` |
| M Moss | `m` |

> Bảng chuẩn duy nhất sẽ nằm ở `game/assets/palette/vesper32.json` (ký hiệu ↔ hex). Nếu bảng ở đây và file JSON lệch nhau → file JSON thắng, sửa doc.

## 4. Quy trình theo loại asset
| Loại | Kích thước | Phương pháp | Ghi chú |
|---|---|---|---|
| Tile, icon, font glyph | 8–16 px | **Agent viết `.pxt` trực tiếp** | Rẻ & chính xác nhất. Tile phải khớp mép (kiểm tra tiling 3×3) |
| Prop nhỏ, pickup | ≤ 32 px | `.pxt` trực tiếp, hoặc sinh ảnh → quantize → chuyển `.pxt` để sửa | |
| Taper & NPC | 32–48 px | Key pose bằng sinh ảnh (có tham chiếu golden set) → quantize → `.pxt` → **agent tự vẽ inbetween bằng sửa text** | Ngọn lửa là lớp riêng (particle/sprite nhỏ) |
| Quái | 16–64 px | Sinh ảnh → quantize → cleanup → `.pxt` (≤ 32) hoặc PNG indexed (> 32) | Silhouette test bắt buộc |
| Boss | 96–160 px | Sinh ảnh 1 pose chuẩn → quantize → **cắt thành bộ phận** → animate bằng Godot `Skeleton2D`/`AnimationPlayer` (cutout) | Ít frame vẽ tay, chuyển động bằng xương → tiết kiệm lớn |
| Nền parallax | 640×360/lớp | **Vẽ "value study" grayscale** (sinh ảnh hoặc dựng bằng khối) → **gradient map** sang ramp của vùng → filter gạch bóng/dither có trật tự → quantize | Kỹ thuật kiểu Dead Cells: đổi vùng = đổi gradient map |
| VFX | 8–32 px | `.pxt` frame ngắn (3–6 frame) + particle Godot | |

### Bước xử lý ảnh sinh từ model (`tools/art/`)
1. **Phát hiện lưới pixel** & downscale nearest về đúng kích thước đích (model hay sinh "pixel giả" không đều).
2. **Quantize** về Vesper 32 (khoảng cách màu OKLab, **không dither**), giới hạn số màu theo loại asset (11 §4).
3. **Alpha nhị phân** (ngưỡng 50%).
4. **Lint:** xóa pixel mồ côi, đường răng cưa lẻ, ép outline N0 cho nhân vật.
5. **Validate** (§5) → fail thì sửa (ưu tiên sửa `.pxt` bằng tay) hoặc sinh lại.
6. **Contact sheet:** đặt cạnh golden set ở 1× và 4× để review.

## 5. Validator (`tools/art/validate_art.py`) — chạy cho mọi asset
- Chỉ màu thuộc Vesper 32; số màu ≤ giới hạn loại asset.
- Alpha chỉ 0/255; kích thước đúng khai báo; tile là bội số 16.
- Tag `enemy`/`gloam` → **không chứa ramp F**; tag `friendly`/`interactable` → không chứa ramp G (11 §2).
- Tag `character` → pixel viền ngoài chỉ là N0 hoặc màu sáng (outline chọn lọc).
- Tên file `snake_case`, có file `.pxt` hoặc prompt record tương ứng.

## 6. Prompt template cho model sinh ảnh
Phần đầu cố định (lưu ở `game/assets/_prompts/_style_preamble.md`):
> *Side-view 2D pixel art sprite for a gothic metroidvania. Strict orthographic side view. Limited palette (cold blue-grey stone, ivory wax, warm orange candle flame as the only saturated color, desaturated violet for corruption). Large dark shapes, woodcut-engraving horizontal hatching in deep shadows (backgrounds only). Single pixel scale, no anti-aliasing, no soft glow, no gradients, no text. Transparent background.*

Sau đó: mô tả asset theo **hình gốc** (giọt sáp/vòm nhọn/chuông/Gloam xói mòn — 11 §3), màu lửa theo phe, kích thước đích, pose. Đính kèm golden set làm ảnh tham chiếu style (nếu model hỗ trợ).
Mỗi asset có file `game/assets/_prompts/<asset>.md`: model, prompt, seed (nếu có), ngày, ai duyệt.

## 7. Công cụ sinh ảnh (chọn ở M5 — Q20)
| Lựa chọn | Ưu | Nhược |
|---|---|---|
| **Chỉ `.pxt` do agent viết** | Miễn phí, kiểm soát tuyệt đối, hợp asset nhỏ | Chậm và khó cho nền lớn/boss |
| **PixelLab** (model chuyên pixel art, có MCP server cho Claude Code) | Ra pixel art thật, có công cụ animation/skeleton, dùng ảnh tham chiếu | Trả phí theo credit; cần tài khoản |
| Model ảnh tổng quát (của Codex/Gemini/khác) | Sẵn có trong agent | Thường ra "pixel giả", cần quantize/cleanup nhiều |

**CHỐT (D-021): hybrid, ưu tiên miễn phí.** `.pxt` cho tile/icon/font/VFX/inbetween (và mọi thứ làm được bằng text); model sinh ảnh cho key pose, quái, boss, value study nền — dùng model **có sẵn trong subscription** của user (Codex/Gemini) hoặc chạy local miễn phí. **Không** dùng dịch vụ trả phí (PixelLab...) nếu user chưa đồng ý.

## 8. Tiết kiệm token
- Ưu tiên `.pxt` (text) cho mọi thứ ≤ 32 px; sửa bằng diff thay vì sinh lại.
- Review ảnh ở contact sheet nhỏ, gom nhiều asset một lần; chỉ xem 4× khi cần soi.
- Boss dùng cutout/skeleton thay vì vẽ từng frame.
- Nền dùng gradient map → một value study dùng cho nhiều biến thể phòng.
- Không sinh lại asset đã duyệt; mọi thay đổi style đi qua decision-log.

## 9. Pháp lý
- Không dùng ảnh moodboard/asset của game khác làm input img2img.
- Ghi rõ asset nào do AI tạo trong `game/assets/CREDITS.md`; khi lên Steam phải **khai báo nội dung AI** theo chính sách của Steam.
