# 05 — World Map & Level Design `[ĐỀ XUẤT]`

## 1. Các vùng (Regions)
| ID | Vùng (EN / VN) | Hình ảnh | Cơ chế đặc trưng | Boss / Mini-boss | Ability nhận | Cần gì để vào |
|---|---|---|---|---|---|---|
| R0 | **Lychgate** / Cổng Nghĩa Trang (hub) + **Vesper Steps** | Cổng mái nghĩa trang, nhà nguyện nhỏ của Sexton, bậc đá phủ sương | Tutorial; hub NPC | **Lychgate Sentinel** (gatekeeper) | — | Bắt đầu |
| R1 | **Weeping Necropolis** / Nghĩa Địa Khóc | Lăng mộ, bia đá, tượng khóc, mưa không dứt | **Mưa** hút Flame khi không có mái che; **thang quan tài** (coffin lift) đi lên/xuống | Snuffer #1 (mini), **Gravewarden** | Flicker, Ember Shot, Ignite | Thắng Sentinel |
| R2 | **Ossuary Deep** / Hầm Hài Cốt | Hầm sọ, tường xương, kênh ngầm đen | **Vùng tối + Sconce**; đống xương sụp | **Ossuary Hound** (mini) | Hot Wax, Bell Toll | Flicker |
| R3 | **The Chandlery** / Xưởng Nến | Vạc sáp sôi, khuôn nến khổng lồ, xích, khói | **Sáp đông**: sáp rót ra đông thành platform rồi tan theo chu kỳ; vạc sôi là hazard; van điều khiển mực sáp | **Wax Matron** | Molten Drop, Ash Wings | Flicker (phần trước) / Hot Wax (sâu) |
| R4 | **Drowned Cathedral** / Thánh Đường Ngập | Gian chính ngập nước, kính màu vỡ, ống đàn organ | **Luồng khí ống organ** (đẩy lên khi glide); **tia sáng kính màu** (đứng trong tia → hồi chậm Flame / làm lộ đường) | Snuffer #2, **Hollow Choir** | Glass Lantern, Smoke Flicker | Ash Wings |
| R5 | **The Belfry** / Tháp Chuông | Tháp đứng cao, chuông khổng lồ đung đưa, bánh răng | **Nhịp chuông**: mỗi tiếng chuông tạo sóng chấn đẩy văng nếu đang đứng đất (nhảy đúng nhịp); chuông lắc = platform di động | **Bellwright** | Censer Chain | Glass Lantern (vào từ hầm ngập dưới tháp) |
| R6 | **Mausoleum of Kings** / Lăng Vương Giả (optional) | Lăng hoàng gia, tượng sáp vua chúa, bẫy | Bẫy lăng (lưỡi lắc, sàn sập), tượng sáp sống | **Effigy King** | Comet | Censer Chain |
| R7 | **Vigil Spire** / Tháp Canh Thức | Ngọn tháp cao nhất, Chuông Bình Minh vỡ, Gloam đặc | Vùng tối toàn phần, sương Gloam che màn hình, phòng ký ức | Snuffer #3, **The Grieving Synod**, (ẩn) **The Unmourned** | — | 4 Mảnh Chuông |
| R8 | **Sunken Archive** / Thư Viện Chìm | Thư viện ghi chép người chết, kệ sách cao, trang giấy bay, thang trượt | **Kệ sách chuyển động** theo chuông nhỏ; trang giấy làm platform tạm | **The Archivist** | **Bell Resonance** (A9) | Hot Wax (từ R2/R3) |
| R9 | **Undercroft Canals** / Kênh Hầm | Kênh ngầm vòm gạch, cống, bến thuyền tang | **Dòng chảy** đẩy người khi bơi; đoạn cưỡi Funeral Barge có chướng ngại | **Lock Keeper** (mini) | Wick Thread, Sigil | Glass Lantern (nối R1, R4, R5) |
| R10 | **Ashen Orangery** / Vườn Kính Tro (optional) | Nhà kính vỡ, hoa ly chết, tro rơi như tuyết | **Bụi tro** che tầm nhìn theo đợt; dây gai mọc theo chu kỳ | **The Gardener** | Vigil Memory, Sigil hiếm | Censer Chain |

## 2. Đồ thị kết nối
```mermaid
graph LR
  R0[R0 Lychgate / Hub] -->|thắng Sentinel| R1[R1 Weeping Necropolis]
  R1 -->|Flicker| R2[R2 Ossuary Deep]
  R1 -->|Flicker| R3a[R3 Chandlery - phần trước]
  R2 -->|Hot Wax| R3b[R3 Chandlery - phần sâu]
  R3a -.->|Hot Wax| R3b
  R3b -->|Ash Wings| R4[R4 Drowned Cathedral]
  R4 -->|Glass Lantern| R5[R5 Belfry]
  R1 -.->|Glass Lantern: kênh ngập| R5
  R5 -->|Censer Chain| R6[R6 Mausoleum of Kings]
  R4 -->|4 Mảnh Chuông| R7[R7 Vigil Spire]
  R6 -.->|Comet: shortcut| R7
  R2 -->|Hot Wax| R8[R8 Sunken Archive]
  R8 -->|Bell Resonance: cổng chuông| R5
  R4 -->|Glass Lantern| R9[R9 Undercroft Canals]
  R9 -.-> R1
  R9 -.-> R5
  R5 -->|Censer Chain| R10[R10 Ashen Orangery - optional]
```
- Nét liền = critical path; nét đứt = shortcut tùy chọn.
- **Phân nhánh mềm** sau Flicker: R2 hoặc phần trước R3.
- Hub nối R1, R2, R4 qua shortcut mở dần.
- **Hướng dọc của thế giới:** Lychgate ở giữa; hầm mộ (R2) và kênh ngầm ở dưới; Belfry và Vigil Spire vươn lên cao → bản đồ có cảm giác "đi xuống để đi lên".

## 3. Critical path
1. R0: tỉnh dậy trên bàn thờ của Sexton → tutorial → Lychgate (hub) → **Lychgate Sentinel**.
2. R1: Altar đầu → Snuffer #1 → **Flicker** → (bí mật) Ember Shot → thang quan tài & mưa → **Gravewarden** → Mảnh Chuông 1 + **Ignite**.
3. R2: vùng tối, Sconce → Bell Toll → **Ossuary Hound** → **Hot Wax**.
4. R3: Foundry Smith → Molten Drop → **Wax Matron** → Mảnh 2 + **Ash Wings**.
4b. R8: **Sunken Archive** → The Archivist → **Bell Resonance** (mở cổng chuông ở Belfry).
5. R4: **Glass Lantern** → Snuffer #2 → **Smoke Flicker** → **Hollow Choir** → Mảnh 3.
5b. R9: Undercroft Canals (nối các bến thuyền, Lock Keeper) — nửa bắt buộc, nửa tùy chọn.
6. R5 (cần Bell Resonance): **Censer Chain** → **Bellwright** → Mảnh 4.
7. (Optional) R6: **Comet**, Effigy King; R10: The Gardener.
8. R7: Snuffer #3 → **Grieving Synod** → ending A/B; (đủ điều kiện) **The Unmourned** → ending C.

## 4. Quy tắc Level Design
### 4.1 Kích thước phòng
- 1 màn hình = **640×360 px = 40 × 22.5 tile** (tile 16 px). Phòng nhỏ nhất 1 màn hình; lớn nhất ~6 màn hình.
- Nối phòng qua **cửa cạnh** hoặc **cửa tương tác**; mỗi cửa có `doorId` duy nhất trong phòng.
- Vị trí cửa trên bản đồ phải khớp hình học hai phòng.

### 4.2 Kích thước platforming (theo 03)
| | Không ability | + Flicker | + Ash Wings |
|---|---|---|---|
| Gap ngang tối đa | 5 tile | 9 tile | 11 tile |
| Độ cao tối đa | 4 tile | 4 tile | 7 tile |
| Khe chui tối thiểu | 2 × 2 tile | | |
- Gate ability chừa biên **1 tile** (gap gate dash = 7 tile).

### 4.3 Checkpoint & nhịp
- **Votive Altar** mỗi 3–6 phút chơi; luôn có Altar ≤ 2 phòng trước boss.
- Runback tới boss ≤ 20 giây.
- Sau mỗi Altar mới nên có shortcut sẽ mở sau, nối về Altar đó.
- Mỗi vùng: 2–4 Altar, 1–2 bến Funeral Barge.

### 4.4 Ngôn ngữ thị giác (toàn game)
| Dấu hiệu | Ý nghĩa |
|---|---|
| Tường có vết nứt + ánh lọt qua | Phá được bằng chém |
| Cửa gỗ mục nẹp sắt | Cần Comet |
| Sàn đá nứt | Cần Molten Drop |
| Màn sương xám-tím dày | **Gloam Veil** — cần Ignite / Smoke Flicker |
| Vòng sắt có tua đỏ / đèn chùm | Điểm Censer Chain |
| Gai sắt đen (chân nến gãy) | Hazard; pogo được |
| Ánh cam ấm | An toàn / phần thưởng / NPC |
| Xám-tím | Gloam / nguy hiểm |
| Mái che (hiên, mái lăng) ở R1 | Chỗ trú mưa |
- Wall cling: **mọi tường** bám được, trừ tường **kính/kim loại ướt** (có hoa văn riêng) `[ĐỀ XUẤT — Q14]`.

### 4.5 Bí mật
- Mỗi phòng lớn có ≥ 1 thứ đáng khám phá.
- Tường giả luôn có gợi ý (vết nứt, gió lùa làm lửa nghiêng, quạ bay vào, tiếng vọng).
- Không đặt Wax Shard sau bí mật không có gợi ý.

### 4.6 Template 1 vùng
1 cơ chế đặc trưng (dạy → thử thách → kết hợp); 6–10 loại quái (3–4 mới); 1 NPC/sự kiện; 1 dịch vụ; 1 boss/mini-boss; 1 ability/phép; 3–6 bí mật lớn; 2–4 Altar; nhạc riêng.

## 5. Vertical slice — R0 + R1 (~28 phòng) `[ĐỀ XUẤT]`
> Quy mô phòng sau nâng cấp M4-16 (D-055): phòng khám phá chính rộng `116–160` cột × `34–54` hàng (`2.9–4.0` màn hình ngang × `1.5–2.4` màn hình cao), trung bình `112.4` tile ngang (`14` mega-room `>= 120` cột); phòng nghỉ/Altar/Shrine `56–84` cột. Sinh từ `game/tools/build_slice_rooms.py`.
Ký hiệu: `[A]` Altar, `[B]` boss, `[M]` mini-boss, `[N]` NPC, `[$]` shop, `[★]` bí mật, `[F]` Funeral Barge.

**R0 — Lychgate & Vesper Steps (7 phòng)**
| Room id | Tên | Nội dung |
|---|---|---|
| r0_01 | Sexton's Chapel | Tỉnh dậy, dạy di chuyển + nhảy |
| r0_02 | Fallen Bridge | Nhảy xa; rơi xuống kênh = hazard respawn |
| r0_03 | Pricket Rack | Nhặt the Pricket, dạy chém, 2 Gutterling |
| r0_04 | Rooftop Gutter | Pogo trên gai, Gloam Crow; `[★]` Wax Shard trên mái (cần pogo) |
| r0_05 | **The Lychgate** `[A][N][$]` | Hub: Sexton, Engraver, Altar 1 |
| r0_06 | Gate Road | 1 Lychgate Guard (elite) |
| r0_07 | Sentinel's Arch `[B]` | **Lychgate Sentinel** |

**R1 — Weeping Necropolis (21 phòng)**
| Room id | Tên | Nội dung |
|---|---|---|
| r1_01 | Rain Gate | Vào vùng; dạy mưa (mái che); quái mới: Weeping Statue |
| r1_02 | Mourner's Altar `[A]` | Altar 2 |
| r1_03–r1_05 | Low Graves | Coffin Crawler, Censer Bearer; dạy coffin lift |
| r1_06 | Collapsed Bell-house `[N]` | Grout lần đầu, gợi ý Ember Shot |
| r1_07 | Crow Field `[M]` | **Snuffer #1** (thua hay thắng đều được; hắn rút lui, đánh rơi **Flicker**) |
| r1_08–r1_10 | Sunken Rows | Dạy dash qua gap; lần đầu thấy gap 7 tile & Gloam Veil (chưa qua được) |
| r1_11 | Forgotten Crypt `[★]` | **Ember Shot** (sau tường giả có gợi ý) |
| r1_12 | Canal Steps `[F]` | Funeral Barge đầu tiên |
| r1_13 | Epitaph Market `[N]` | Charcoal Scribe bán bản đồ R1 |
| r1_14–r1_17 | High Mausoleums | Dash + mưa + coffin lift kết hợp, Gloam Rats, `[★]` Wax Shard, Sigil of the Grave-Seer |
| r1_18 | Hilltop Altar `[A]` | Altar 3 (trước boss) |
| r1_19 | The Open Grave `[B]` | **Gravewarden** |
| r1_20 | Bell Shard Shrine | Nhận Mảnh Chuông 1 + **Ignite**; dạy đốt Gloam Veil ngay |
| r1_21 | Veiled Shortcut | Shortcut (Gloam Veil) về r0_05 → kết thúc slice |

Phụ trong slice: 2 Wax Shard, 1 Beeswax Ring, 4 Sigil (★ ở 04), ~1500 Obol.
