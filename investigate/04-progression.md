# 04 — Progression: Abilities, Spells, Sigils, Upgrades, Map `[ĐỀ XUẤT]`

## 1. Movement abilities (gate chính)
Mỗi ability **mở vùng mới** + **mở bí mật vùng cũ** (backtracking).

| # | Ability (EN / VN / code id) | Nhận ở đâu | Mở khóa gì |
|---|---|---|---|
| A1 | **Flicker** / Chớp Lửa / `dash` | R1 — sau trận đầu với The Snuffer (hắn đánh rơi) | Gap 5–9 tile → R2, R3 |
| A2 | **Ignite** / Bùng Cháy / `ignite` | R1 — thưởng Mảnh Chuông 1 (Gravewarden) | Đốt **Gloam Veil** khắp bản đồ; thắp Sconce từ xa |
| A3 | **Hot Wax** / Sáp Nóng / `wall_cling` | R2 — mini-boss Ossuary Hound | Trục dọc → sâu R3, nhiều bí mật R1 |
| A4 | **Ash Wings** / Cánh Tro / `double_jump` + `glide` | R3 — Mảnh Chuông 2 (Wax Matron) | Platform cao, luồng khí → R4 |
| A5 | **Glass Lantern** / Lồng Kính / `swim` | R4 — giữa vùng | Nước sâu ở R1/R4 → hầm ngập dưới Belfry (R5) |
| A6 | **Smoke Flicker** / Chớp Khói / `dash_phase` | R4 — Snuffer #2 | Dash xuyên quái & Veil mỏng |
| A7 | **Censer Chain** / Xích Lư Hương / `grapple` | R5 — Belfry | Chandelier/Iron Ring → R6, bí mật trên cao |
| A8 | **Comet** / Sao Chổi / `super_dash` | R6 — Effigy King (optional) | Gap cực dài, phá cửa gỗ mục, shortcut R7 |
| A9 | **Bell Resonance** / Cộng Hưởng Chuông / `bell_resonance` | R8 — The Archivist | Chém/Bell Toll vào **chuông nhỏ** để bật/tắt **cổng chuông** (bell gate) và kệ sách di chuyển → vào R5, nhiều puzzle backtracking |

**Quy tắc:** mỗi ability có ≥ 3 cách dùng: traversal, combat, bí mật. VD Ash Wings: nhảy cao / né đòn quét thấp / lượn theo luồng khí ống organ vào phòng ẩn.

## 2. Phép — tốn 33 Flame
| Phép | Input | Hiệu ứng | Nâng cấp |
|---|---|---|---|
| **Ember Shot** / Đốm Lửa / `spell_shot` | nhấn + ←/→ | Cầu lửa bay ngang, 15 dmg, xuyên 1 quái | **Pyre Shot**: 25 dmg, xuyên vô hạn |
| **Molten Drop** / Giọt Sáp Rơi / `spell_drop` | nhấn + ↓ (trên không) | Lao xuống, i-frame khi lao, AoE 20 dmg khi đáp, phá sàn nứt | **Molten Crash**: AoE ×2, 30 dmg |
| **Bell Toll** / Hồi Chuông / `spell_toll` | nhấn + ↑ | Sóng âm quanh/trên đầu, 3 × 8 dmg, lộ tường ẩn trong bán kính | **Great Toll**: 3 × 13 |

Nhận: Ember Shot ở R1 (bí mật, Grout gợi ý), Bell Toll ở R2, Molten Drop ở R3.

## 3. **Sigils** (Ấn Khắc — hệ charm)
- Sigil được **khắc lên thân nến**; trang bị ở **Votive Altar**.
- Mỗi Sigil tốn **Inch** (chiều dài thân nến: 1–4). Khởi đầu **3 Inch**, tối đa **10** — tăng bằng **Beeswax Ring** (mua từ Engraver / tìm được).
- **Không** có overcharm. `[ĐỀ XUẤT — Q15]`
- Full game ~35 Sigil. Vertical slice: 4 (★).

| Sigil | Inch | Hiệu ứng | Build |
|---|---|---|---|
| ★ **Sigil of Kindling** (Mồi Lửa) | 2 | +4 Flame/hit (11 → 15) | heal/phép |
| ★ **Sigil of Quick Melt** (Chảy Nhanh) | 2 | Remelt nhanh hơn 35% | sinh tồn |
| ★ **Sigil of the Long Spike** (Gai Dài) | 2 | Tầm chém +25% | cận chiến |
| ★ **Sigil of the Grave-Seer** (Mắt Mộ) | 1 | Lộ tường ẩn/sàn nứt trên bản đồ, rung nhẹ khi đứng gần | khám phá |
| Sigil of the Owl (Cú Đêm) | 1 | Bán kính sáng vùng tối +40% | vùng tối |
| Sigil of the Ferryman (Lái Đò) | 1 | Quái rơi gấp đôi Obol | farm |
| Sigil of Thorns (Gai Hồng) | 2 | Bị trúng → gây 10 dmg quanh mình | phòng thủ |
| Sigil of the Last Inch (Tấc Cuối) | 2 | Còn 1 Wax: damage +50% | rủi ro |
| Sigil of the Draft (Gió Lùa) | 2 | Dash cooldown -40% | movement |
| Sigil of Thick Wax (Sáp Dày) | 3 | +2 Wax tạm (vỡ khi chết, sửa ở Smith) | sinh tồn |
| Sigil of Mercy (Từ Bi) | 1 | Remnant sinh ra ở Altar thay vì chỗ chết | accessibility |
| Sigil of the Tolling Hand (Tay Chuông) | 3 | Hit thứ 3 liên tiếp tạo sóng chuông | combo |
| Sigil of Embers (Tàn Bay) | 2 | 2 đốm tàn lửa tự bay đốt quái gần (3 dmg) | hỗ trợ |
| Sigil of Still Water (Nước Lặng) | 1 | Đứng trong nước nông hồi 1 Flame/s | vùng nước |
| Sigil of the Pyre (Giàn Hỏa) | 3 | Phép +50% damage | phép |
| Sigil of Tempered Bronze (Đồng Tôi) | 2 | Cửa sổ Perfect Parry +3 f (6 → 9) | parry |
| Sigil of Riposte (Phản Đòn) | 2 | Sau Perfect Parry: đòn kế tiếp ×2 damage trong 1 s | parry |
| Sigil of the Echo (Tiếng Vọng) | 3 | Perfect Parry phát sóng chuông nhỏ gây 8 dmg quanh mình | parry |

## 4. Nâng cấp vĩnh viễn
| Loại | Số lượng | Hiệu ứng | Nguồn |
|---|---|---|---|
| **Wax Shard** | 16 (=+4 Wax) | 4 mảnh = +1 Wax tối đa | Bí mật, Sexton bán, thưởng NPC |
| **Wick Thread** | 9 (=+3 bình) | 3 sợi = +33 Flame dự trữ | Bí mật, puzzle |
| **Pricket upgrade** | 4 lần | Damage 4→6→8→10→12 | Foundry Smith: Obol + Bell Bronze (1/2/3/4) |
| **Beeswax Ring** | 7 | +1 Inch | Engraver, bí mật |
| **Vigil Memory** | 7 | Lore + điều kiện ending C | Sau thử thách platforming |

## 5. Bản đồ `[ĐỀ XUẤT — Q12]`
- Mua bản đồ từng vùng từ **Charcoal Scribe** (tìm ông trong vùng — nghe tiếng ngân nga).
- Có bản đồ vùng: phòng đã qua **tự hiện ngay** (không cần về Altar).
- Chưa có: chỉ "bản phác" ô thô các phòng đã qua.
- **Vị trí người chơi luôn hiện** (không cần Sigil).
- Ghim: Altar, Funeral Barge, NPC, shop, Remnant, marker tự đặt (mua thêm từ Scribe).

## 6. Fast travel — **Funeral Barge** (Thuyền Tang)
- Bến thuyền trên kênh ngầm dưới hầm mộ; 1–2 bến mỗi vùng.
- Kích hoạt bằng cách thắp đèn mũi thuyền; di chuyển giữa các bến đã kích hoạt (cảnh thuyền trôi 2–3 s).
- Bến đầu ở R1 — không fast travel trong ~10 phút đầu.

## 7. Nhịp tiến trình — mục tiêu **12–15 giờ** `[CHỐT thời lượng — Q9]`
| Mốc | Tiến trình |
|---|---|
| 0:00–0:30 | R0 tutorial, Lychgate Sentinel |
| 0:30–2:00 | R1: Snuffer #1 → Flicker, Ember Shot, Gravewarden → Mảnh Chuông 1 + Ignite |
| 2:00–4:30 | R2 + R3 (thứ tự tự chọn một phần): Hot Wax, Bell Toll, Ossuary Hound, Molten Drop, Wax Matron → Mảnh 2 + Ash Wings |
| 4:30–6:00 | R8: Archivist → Bell Resonance |
| 6:00–8:00 | R4 + R9: Glass Lantern, Snuffer #2 → Smoke Flicker, Lock Keeper, Hollow Choir → Mảnh 3 |
| 8:00–9:30 | R5: Censer Chain, Bellwright → Mảnh 4 |
| 9:30–10:30 | R7: Snuffer #3, Grieving Synod → ending A/B (**critical path ≈ 10h**) |
| +2–5h | Optional: R6 (Comet, Effigy King), R10 (Gardener), Vigil Memories, quest NPC, 100% → ending C (**≈ 13–15h**) |

### Nội dung cần để đạt 12–15h
- 11 vùng (R0–R10), ~250–300 phòng (trung bình ~25/vùng).
- ~22 boss + mini-boss; ~60 loại quái (gồm biến thể).
- ~35 Sigil, 16 Wax Shard, 9 Wick Thread, 7 Beeswax Ring, 7 Vigil Memory.
- **Quest NPC** (thêm thời lượng mà ít tốn art): Grout sợ độ cao (đưa về nóc thánh đường), Charcoal Scribe (hoàn thành bản đồ), Snuffer (hòa giải), Sexton (sự thật về Taper), Engraver (sưu tầm văn bia).
- **Thử thách tùy chọn:** phòng platforming khó thưởng Vigil Memory; "Bell Trials" — đấu lại boss với luật khó (dùng lại asset boss).
