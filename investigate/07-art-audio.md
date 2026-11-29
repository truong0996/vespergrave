# 07 — Art & Audio Direction

> **Art: pixel art 640×360 — CHỐT (D-015, thay cho vẽ tay HD).** Art do **AI agent** tạo (D-017).
> Ngôn ngữ hình ảnh chi tiết: **`11-visual-design-language.md`** (bắt buộc đọc). Quy trình tạo asset: **`12-ai-art-pipeline.md`**.

## 1. Thông số kỹ thuật
| Thứ | Giá trị |
|---|---|
| Độ phân giải nội bộ | 640 × 360, scale nguyên ×2 (720p), ×3 (1080p), ×4 (1440p), ×6 (4K) |
| Tile | 16 × 16 |
| Taper | canvas 32 × 32 |
| Palette | **Vesper 32** (11 §4) |
| Filter | Nearest; không antialias |
| Ánh sáng | Godot `PointLight2D` + `CanvasModulate` (phòng tối); sprite tự có shading theo 11 §5 |
| Parallax | 3–5 lớp nền + 1 lớp tiền cảnh |

**Vì sao đổi từ vẽ tay HD:** game dài 12–15h + AI agent vẽ → pixel art rẻ hơn nhiều lần, palette khóa được bằng tool, agent sửa được bằng text (`.pxt`), dễ nhất quán.

## 2. Taper — animation list
12 fps mặc định, đòn đánh 20–24 fps. Ngọn lửa là lớp riêng.

| Animation | Frames | | Animation | Frames |
|---|---|---|---|---|
| idle | 6 | | attack_side_a / _b | 4 / 4 |
| run (+start/stop) | 8 (+2/3) | | attack_up / attack_down | 4 / 4 |
| jump_up / apex / fall | 2/2/2 | | parry_flash (overlay) | 3 |
| land | 3 | | remelt (loop + end) | 6 + 3 |
| dash | 4 | | cast | 5 |
| wall_slide / wall_jump | 2 / 3 | | hurt / death | 2 / 10 |
| glide / double_jump | 3 / 4 | | swim | 6 |
| grapple_throw / _pull / swing | 3/2/4 | | comet_charge / comet | 4 / 3 |
| rest (ngồi Altar) | 4 + 2 loop | | item_get | 4 |
| look_up / look_down | 2 / 2 | | | |

≈ 135 frame ở 32×32 → khả thi với `.pxt` + key pose.

## 3. UI / HUD
```
┌──────────────────────────────────────────────┐
│ (🔔) ▮▮▮▮▯         [tên boss + thanh HP]      │
│ Flame  Wax                                    │
│ ⊙ 1234 Obol                                   │
└──────────────────────────────────────────────┘
```
- **Flame vessel** hình chuông pha lê chứa lửa; 3 vạch chia 33; bị cap bởi Remnant → phần trên nứt/xám.
- **Wax**: dãy đoạn nến; mất máu = đoạn nến chảy + khói.
- **Obol**: hiện khi thay đổi (fade sau 3 s) hoặc khi mở menu.
- Không minimap; bản đồ nhanh giữ Tab, phong cách than chì trên giấy.
- Font bitmap tự thiết kế, đủ dấu tiếng Việt (11 §9).

## 4. VFX
Tia lửa + giọt sáp khi chém trúng, **tia parry vàng-trắng hình chuông**, khói tím khi quái chết, bụi chân, gợn nước, mưa xiên, tàn tro, vệt dash (vệt lửa), sóng Bell Toll, nổ Molten Drop, Gloam Veil cuộn & cháy.

## 5. Âm thanh
### 5.1 Âm nhạc
- Dark ambient + chamber: **đàn organ** (leitmotif thành phố), **chuông** (leitmotif Chuông Bình Minh — *thiếu nốt cuối* cho tới ending), cello, viola, đàn hạc, hợp xướng không lời, celesta (leitmotif Taper).
- Mỗi vùng 1 theme + layer khám phá/nguy hiểm (crossfade bằng `AudioStreamSynchronized` hoặc volume `AudioStreamPlayer`).
- Boss theme riêng; P3 thêm layer. Belfry/Bellwright: BPM cố định (~90).
- **Nguồn nhạc:** user chưa quyết (Q21) — AI music tool, thư viện CC0/royalty-free, hoặc thuê. Nếu dùng AI → khai báo khi lên Steam.

### 5.2 SFX tối thiểu (slice)
- Player: bước chân theo bề mặt, nhảy, đáp, dash, chém ×2, trúng (sáp/kim loại/đá), **parry "ting" chuông**, clash "keng", pogo, bị trúng, remelt, phép ×3, chết, nhặt Obol, hồi sinh.
- World: Altar thắp/nghỉ, cửa, tường vỡ, cần gạt, coffin lift, mưa (đổi khi đứng dưới mái), Sconce, Funeral Barge, đốt Gloam Veil.
- UI: di chuyển/chọn/hủy, khắc Sigil, mua.
- Mỗi quái: telegraph, tấn công, bị trúng, chết.
- Nguồn: thư viện CC0 + xử lý (pitch/layer) để thống nhất; ghi CREDITS.

### 5.3 Mix
- Telegraph quái/boss & cue parry nghe rõ hơn nhạc (ducking nhẹ).
- Slider: Master / Music / SFX / Ambient.

## 6. Chính sách asset
Chỉ dùng asset tự tạo (AI agent theo pipeline 12), CC0, hoặc license thương mại rõ. Ghi nguồn + đánh dấu asset do AI tạo trong `game/assets/CREDITS.md`.
