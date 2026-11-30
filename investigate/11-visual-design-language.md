# 11 — Visual Design Language (Art Bible) `[ĐỀ XUẤT — chờ user duyệt "golden set" ở M5]`

> ⚠️ **2026-11-30 (D-071): art gốc chuyển sang HD 1920×1080.** §1–§3, §5 (ánh sáng), §8 (nguyên tắc animation) và §11 (chống AI slop) vẫn là định hướng; **§4 (palette khoá 32 màu, giới hạn số màu), §6 (quy tắc pixel), §7 (kích thước px) đang chờ viết lại cho HD** — tới lúc đó coi Vesper 32 là *màu gốc* (cho phép gradient/alpha), kích thước ở §7 nhân 3. Quy tắc **màu lửa = phe (§2)** giữ nguyên.
>
> Mục tiêu: **mọi asset (dù agent nào vẽ) trông như do cùng một họa sĩ làm**, có chủ đích, không "AI slop".
> Đọc file này **trước khi tạo bất kỳ asset nào**. Quy trình sản xuất asset bằng AI: `12-ai-art-pipeline.md`.

---

## 1. Ý tưởng hình ảnh trong một câu
**"Tranh khắc gỗ dưới ánh nến"** (*woodcut by candlelight*) — pixel art 640×360 với **khối tối lớn**, **gạch bóng ngang kiểu tranh khắc** trong vùng tối, và **ánh lửa ấm là màu bão hòa duy nhất** trong khung hình.

Khác biệt có chủ đích:
| Game | Đặc trưng của họ | Ta làm khác |
|---|---|---|
| Hollow Knight | Nhân vật đen-trắng nét phẳng, nền màu đơn sắc, vẽ tay | Pixel art; nhân vật có khối sáng-tối từ ánh nến; gạch bóng khắc gỗ |
| Blasphemous | Pixel art baroque dày chi tiết, đỏ/vàng bão hòa, hình tượng Công giáo | Ít chi tiết hơn, khối lớn, palette lạnh + 1 màu ấm, tín ngưỡng hư cấu (chuông + nến) |
| Gothicvania/asset pack chung | Gothic "mặc định": tím-xanh neon, đầu lâu khắp nơi | Không neon, đầu lâu dùng tiết chế (chỉ ở Ossuary) |

## 2. Nguyên tắc thống nhất: **Màu ngọn lửa cho biết phe** ⭐
Mọi thứ "sống" ở Vespergrave đều cháy bằng một ngọn lửa. **Màu lửa = thông tin gameplay**:
| Lửa | Ý nghĩa | Ai/cái gì |
|---|---|---|
| **Cam ấm** (ramp F) | Sống, thân thiện, an toàn, tương tác được, nhặt được | Taper, NPC, Votive Altar, Sconce, pickup, **tia lóe parry được** |
| **Tím xám** (ramp G) | Bị Gloam chiếm, thù địch | Mọi quái, boss, Gloam Veil, **đòn không parry được** |
| **Không có lửa** (bấc đen) | Chết, trơ, trang trí | Nến tắt, tượng, đồ nền |

→ Người chơi đọc được tình huống chỉ bằng màu lửa. **Không bao giờ** dùng màu ramp F cho quái/hazard, và không dùng ramp G cho thứ thân thiện.

## 3. Shape language (ngôn ngữ hình khối)
Ba hình gốc + một quy tắc biến dạng:
| Hình gốc | Mô tả | Gán cho | Cảm xúc |
|---|---|---|---|
| **Giọt sáp** (drip) | Đỉnh tròn, chảy xuống thuôn nhọn, không đối xứng nhẹ | Taper, NPC, vật thân thiện, nền tảng an toàn | Mềm, mong manh, sống |
| **Vòm nhọn** (lancet) | Thẳng đứng, kéo dài, đỉnh nhọn | Kiến trúc, Synod, lính gác, quái "trật tự" | Uy quyền, lạnh, đe dọa từ trên |
| **Chuông** (bell) | Đường cong loe ra, đối xứng, chắc chắn | Altar, Mảnh Chuông, nâng cấp, UI quan trọng | Thiêng, an toàn, phần thưởng |
| *Quy tắc Gloam* | Lấy hình gốc rồi **làm mòn/xé cạnh** bằng khói, chảy ngược lên trên, mất đối xứng | Mọi thứ bị Gloam chiếm | Sai, bệnh, bất an |

- Kiến trúc: tỷ lệ dọc **1:3**; nhịp cột/cửa sổ vòm mỗi **6–10 tile**. **Phá nhịp = gợi ý bí mật** (một cột thiếu, một cửa sổ bị trát).
- Mọi vật thể tương tác được (Altar, Sconce, cần gạt, bến thuyền) đều đứng trên **một chân nến sắt có gai (pricket) + đĩa sáp** → nhận ra tức thì (giống cách Dead Cells dùng một khuôn chung cho đồ tương tác).
- Pickup/nâng cấp luôn hiện trên **nền hình chuông** phát sáng ấm.

## 4. Master palette — **"Vesper 32"** `[TUNE ở M5]`
Toàn game dùng **đúng 32 màu**. Không được thêm màu nếu chưa ghi vào decision-log.

| Ramp | Màu (tối → sáng) | Dùng cho |
|---|---|---|
| **N** Night (4) | `#0d0b14` `#1a1726` `#27243a` `#37344f` | N0 = **màu outline duy nhất**; bóng sâu, nền xa |
| **S** Stone (6) | `#3e4657` `#545e6f` `#6d7889` `#8c96a3` `#b0b7bd` `#d3d6d2` | Đá, kiến trúc, mưa, sương |
| **W** Wax (4) | `#6b5a4a` `#a38d72` `#d4c3a3` `#f2ead6` | Thân nến, Taper, giấy, xương |
| **F** Flame (5) | `#7a2a17` `#c4501f` `#f08a2c` `#ffc857` `#fff4c2` | **Chỉ** lửa sống, ánh sáng, tương tác, pickup, tia parry |
| **G** Gloam (4) | `#2e2236` `#4b3754` `#6e5578` `#9a84a0` | **Chỉ** Gloam, quái, đòn không parry được |
| **B** Bronze (4) | `#3d3020` `#6e5634` `#a8844a` `#4f7a6a` (patina) | Chuông, kim loại, xích, Bell Shard |
| **T** Water (3) | `#1d3a40` `#2f5e5e` `#5d8f86` | Nước, kính màu lạnh |
| **R** Rose (1) | `#8e2c3a` | Hoa tang, ruy băng, dấu khắc Sigil (điểm nhấn hiếm) |
| **M** Moss (1) | `#4a5a3a` | Rêu, cây cỏ chết |

Giới hạn số màu:
| Loại asset | Tối đa màu (trong 32) |
|---|---|
| Tile 16×16 | 6 |
| Nhân vật/quái nhỏ | 8 |
| Boss | 12 |
| 1 lớp nền parallax | 6 |
| Toàn màn hình 1 vùng | 16 (palette con của vùng) |

### Palette theo vùng (mỗi vùng = 1 ramp chủ đạo + 1 điểm nhấn + 1 motif + 1 hiệu ứng thời tiết)
| Vùng | Ramp chủ đạo | Điểm nhấn | Motif kiến trúc | Hạt/thời tiết |
|---|---|---|---|---|
| R0 Lychgate | S + M | F (nến Sexton) | Cổng mái gỗ, hàng rào sắt | Sương thấp |
| R1 Weeping Necropolis | S | R (hoa tang) | Lăng vòm nhọn, tượng khóc | **Mưa xiên** |
| R2 Ossuary Deep | N + W (xương) | F (Sconce) | Hốc sọ xếp nhịp, vòm thấp | Bụi rơi |
| R3 Chandlery | B + W | F đậm (sáp sôi) | Khuôn nến, xích, vạc | Khói bốc lên |
| R4 Drowned Cathedral | T + S | Kính màu (F/R/T) | Ô cửa hoa hồng (rose window), ống organ | Bụi nước lấp lánh |
| R5 Belfry | B (patina) + S | B2 vàng đồng | Bánh răng, chuông, xà gỗ | Gió, lông quạ |
| R6 Mausoleum of Kings | N + S5 cẩm thạch | B2 | Quan tài đá, vương miện | Tro vàng |
| R7 Vigil Spire | G | F4 (bình minh cuối game) | Vòm vỡ, chuông khổng lồ | Gloam cuộn |
| R8–R10 | xem 05 | | | |

## 5. Ánh sáng & giá trị (value)
- **Ba mặt phẳng giá trị** (ưu tiên đọc, dựa theo nguyên tắc của Dead Cells):
  1. **Nền** (background): tương phản thấp (≤ 2 bậc ramp), tối, lạnh; không outline; được phép gạch bóng.
  2. **Mặt chơi** (collision): khối đặc rõ ràng; **mép trên của mọi nền đứng được có 1 px sáng** (S4, hoặc W2 nếu gần lửa) → người chơi luôn thấy chỗ đứng.
  3. **Nhân vật, tương tác, mối nguy**: tương phản cao nhất; outline N0. Mối nguy (đòn đánh, đạn) là thứ **sáng/tương phản nhất** màn hình.
- **Nguồn sáng chính:** mỗi phòng có **1 "đèn trọng tâm"** (cửa sổ, chân nến lớn, vạc sáp) quyết định bố cục. Ánh sáng môi trường mặc định từ **trên xuống**, lạnh; ánh lửa ấm là động (Godot `PointLight2D`).
- Đổ bóng trên sprite: nguồn sáng giả định **trên-trước** (không phải trên-trái kiểu mặc định) để sprite lật trái/phải vẫn đúng.
- Không "pillow shading" (tô sáng ở giữa, tối dần ra viền đều mọi phía).

## 6. Quy tắc pixel
| Quy tắc | Chi tiết |
|---|---|
| Một kích thước pixel | Mọi thứ ở 640×360, scale nguyên. **Cấm mixel** (pixel to nhỏ lẫn lộn), cấm scale/rotate sprite trong engine (trừ đạn/hạt được chỉ định) |
| Alpha | Chỉ 0 hoặc 255 trong sprite. Phát sáng = ánh sáng engine, **không** vẽ halo bán trong suốt |
| Outline | Nhân vật/quái/tương tác: outline ngoài N0, **outline chọn lọc** (bỏ outline ở cạnh hướng về nguồn sáng, thay bằng màu sáng). Môi trường: **không** outline, tách khối bằng giá trị |
| Dither | Chỉ **dither có trật tự** (checker 2×2 hoặc Bayer 4×4), chỉ trên nền và chuyển màu lớn. **Không** dither trên nhân vật. Không noise ngẫu nhiên |
| **Gạch bóng khắc gỗ** (chữ ký của game) | Trong bóng sâu của nền: đường ngang 1 px cách 1 px (hoặc 2 px), màu bậc kế tiếp; đường đi theo hình khối (cong theo vòm). Dùng tiết chế: ≤ 20% diện tích nền |
| Đường thẳng & cong | Đường chéo theo nhịp pixel đều (1:1, 1:2, 2:1); không đường răng cưa ngẫu nhiên; không pixel mồ côi |
| Phối cảnh | **Side-view trực giao tuyệt đối**. Cấm đồ vật vẽ góc 3/4 từ trên xuống |
| Chữ trong art | Không vẽ chữ giả/ký tự vô nghĩa trong sprite. Văn bia hiển thị bằng font của game |

## 7. Kích thước & tỷ lệ
| Thứ | Kích thước |
|---|---|
| Tile | 16 × 16 |
| Taper | canvas 32 × 32, thân ~26 px cao (collision 12 × 26), ngọn lửa là lớp riêng |
| NPC | canvas 32–48 |
| Quái nhỏ / vừa / elite | 16–32 / 32–48 / 48–64 |
| Boss | 96–160 (cao tối đa ~ 1/2 màn hình) |
| Prop | bội số 8 px |
| Nền parallax | 640 × 360 mỗi lớp (lặp ngang), 3–5 lớp |

- **Silhouette test:** mọi quái phải nhận ra được khi tô đặc 1 màu N0 ở 1×. Hai quái cùng vùng không được trùng silhouette.
- Taper luôn là vật có **giá trị sáng nhất** trong khung (sáp W3 + lửa F4) trừ tia parry/đòn đánh.

## 8. Animation
- 12 fps mặc định; đòn đánh 20–24 fps.
- **Giữ khung anticipation** (telegraph) lâu hơn: khung "chuẩn bị" của quái giữ 3–6 frame logic → đọc được.
- Smear frame cho đòn chém (1 frame dải màu F/W hình lưỡi liềm).
- Ngọn lửa của Taper là **kênh biểu cảm**: kích thước theo Flame, nghiêng theo vận tốc, bùng khi parry, run khi bị đánh.
- Chuyển động phụ: giọt sáp nhỏ rơi khi chạy nhanh, áo liệm phất 2 frame.
- Quái chết: tan thành sáp (3–5 frame) + khói G → không gore.

## 9. UI & typography
- Khung UI dựa trên **vòm nhọn** (lancet) và **chuông**; nền giấy da W2, chữ N0; viền bronze B1/B2.
- HUD tối giản: Flame vessel (chuông pha lê), dãy đoạn nến (Wax), Obol.
- Bản đồ: phong cách **than chì trên giấy** (chỉ N + W).
- **Font:** bitmap pixel serif **tự thiết kế** (agent vẽ theo `12` §4), body cao 8 px + dấu tiếng Việt (dòng 12 px), tiêu đề vùng dùng chữ hoa lấy cảm hứng blackletter 16 px. Bắt buộc đủ dấu tiếng Việt.
- Icon 16×16, cùng outline N0, cùng nguồn sáng.

## 10. Tham khảo (mượn tinh thần, không sao chép)
| Nguồn | Mượn gì | Ghi chú bản quyền |
|---|---|---|
| Gustave Doré — tranh khắc (Dante, Poe, Kinh Thánh…) | Sáng-tối mạnh, gạch bóng ngang, khối tối khổng lồ | Mất 1883 → public domain |
| Harry Clarke — minh họa Poe (1919), kính màu | Hình người kéo dài, hoa văn kính màu, hoa văn trang trí | Mất 1931; kiểm tra từng tác phẩm theo luật nước sở tại |
| Tranh tĩnh vật *vanitas* (Hà Lan thế kỷ 17) | Nến, đồng hồ cát, hoa héo — bố cục "memento mori" | Public domain |
| Văn hóa tang lễ Victoria (thiệp tưởng niệm, trang sức tang, văn bia) | Motif ruy băng, hoa, chữ khắc, khung oval | Lịch sử |
| Kiến trúc Gothic (tracery, lancet, rose window, flying buttress) | Ngữ pháp kiến trúc | Lịch sử |
| Ảnh nghĩa trang Highgate, Père Lachaise | Bố cục lăng mộ, cây phủ, tượng khóc | Chỉ tham khảo |
| *Bloodless* (bài deep dive) | Kỷ luật palette: mỗi màu thêm vào phải được bàn bạc; mỗi vật ≤ 5 màu | Chỉ tham khảo phương pháp |
| *Dead Cells* (bài deep dive) | Thứ tự ưu tiên tương phản: collision > tương tác > nền; mối nguy sáng nhất; một khuôn chung cho đồ tương tác; vẽ nền grayscale rồi gradient map theo vùng | Chỉ tham khảo phương pháp |

**Moodboard:** user có thể thả ảnh tham khảo (Pinterest, v.v.) vào `investigate/moodboard/` kèm 1 dòng ghi chú trong `moodboard/NOTES.md` ("mượn gì từ ảnh này"). Agent **không** dùng ảnh moodboard làm input img2img (tránh sao chép); chỉ đọc để hiểu hướng.

Từ khóa Pinterest gợi ý cho user: `gothic woodcut engraving`, `Gustave Doré engraving`, `Harry Clarke illustration`, `vanitas still life candle`, `gothic tracery window`, `victorian mourning card`, `cemetery angel statue`, `melting candle drip study`, `1-bit pixel art cathedral`, `limited palette pixel art night`.

## 11. Checklist chống "AI slop" (mọi asset phải qua)
- [ ] Chỉ dùng màu trong Vesper 32; đúng giới hạn số màu (§4)
- [ ] Đúng màu lửa theo phe (§2)
- [ ] Hình khối theo §3 (giọt sáp / vòm nhọn / chuông / Gloam xói mòn) — không có trang trí "chung chung" không thuộc motif nào
- [ ] Một kích thước pixel, alpha nhị phân, không mixel, không halo bán trong suốt
- [ ] Side-view trực giao, nguồn sáng trên-trước nhất quán
- [ ] Không noise/hạt ngẫu nhiên; dither chỉ có trật tự và chỉ ở nền
- [ ] Không chi tiết thừa: ở 1× vẫn đọc rõ; nếu bỏ một chi tiết mà không ai nhận ra → bỏ
- [ ] Không chữ giả, không ký hiệu tôn giáo có thật, không neon tím-xanh, không bóng loáng (specular) trên mọi thứ
- [ ] Silhouette test pass; không trùng silhouette với quái cùng vùng
- [ ] Đặt cạnh **golden set** (12 §2) ở 1× và 4×: trông cùng một họa sĩ
