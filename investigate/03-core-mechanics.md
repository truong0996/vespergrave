# 03 — Core Mechanics & Tuning `[ĐỀ XUẤT trừ khi ghi CHỐT]`

> Tất cả con số là **giá trị khởi điểm `[TUNE]`**. Khi code, đặt trong `data/tuning/player_tuning.tres` (PlayerTuning resource), không hardcode.
> **Đơn vị:** pixel ở **độ phân giải nội bộ 640×360** (pixel art, D-015), **tile = 16 px** → 1 màn hình = **40 × 22.5 tile**. Logic **60 Hz fixed timestep**. "f" = frame @60fps.
> Trục Y hướng xuống (chuẩn Godot): vy âm = đi lên.

---

## 1. Nhân vật — kích thước
| Thuộc tính | Giá trị |
|---|---|
| Collision box | 12 × 26 px |
| Hurtbox | 10 × 22 px (nhỏ hơn thân → "né sát" công bằng) |
| Sprite canvas | 32 × 32 px (ngọn lửa là lớp riêng, không tính vào hurtbox) |

## 2. Di chuyển
| Tham số | Giá trị | Ghi chú |
|---|---|---|
| `run_speed` | 159 px/s | ≈ 9.94 tile/s (G2 tuning, D-038) |
| `ground_accel` / `ground_decel` | 2800 / 3500 px/s² | gần như tức thì |
| `air_accel` / `air_decel` | 2600 / 2600 px/s² | (G2 tuning, D-038) |
| `jump_height_max` | 72 px (4.5 tile) | giữ nút |
| `jump_time_to_apex` | 0.33 s | → `gravity_up` ≈ 1322 px/s², `jump_velocity` ≈ -436 px/s (D-038) |
| `gravity_fall_multiplier` | 1.9 | → `gravity_fall` ≈ 2512 px/s² (D-038) |
| `max_fall_speed` | 480 px/s | (D-038) |
| `jump_cut_multiplier` | 0.4 | thả nút khi đang lên → `vy *= 0.4`; nhảy ngắn ≈ 20 px |
| `apex_hang` | \|vy\| < 40 → gravity × 0.85 | (D-038) |
| `coyote_time` / `jump_buffer` | 0.10 s / 0.12 s | `↓ + nhảy` trên one-way (`=`/`m`) tụt xuống dưới (D-041) |
| Nhảy xa (chạy + nhảy) | ≈ 92 px ≈ 5.7 tile | → **level rule: gap tối đa 5 tile khi chưa có ability** |

### Ability movement (mở dần — 04)
| Ability | Tham số |
|---|---|
| **Flicker** (dash) | 0.18 s, 360 px/s (≈ 65 px ≈ 4 tile), tắt gravity, cooldown 0.35 s, 1 lần/trên không (reset khi chạm đất/tường/pogo/parry). Không i-frame |
| **Smoke Flicker** | xuyên quái & Gloam Veil mỏng, i-frame 0.18 s, cooldown 1.2 s |
| **Hot Wax** (wall cling) | trượt tường 70 px/s; wall jump vx 175, vy -405, khóa input ngang 0.07 s (D-038) |
| **Ash Wings** | double jump `vy = -375` (≈ 53 px); glide: rơi ≤ 60 px/s, ngang 120 px/s; luồng khí đẩy lên (D-038) |
| **Glass Lantern** | chưa có: nước sâu = hazard (dập lửa → safe point). Có: bơi 100 px/s, lặn vô hạn |
| **Censer Chain** | bán kính 112 px (7 tile), kéo 420 px/s; đu (swing) trên đèn chùm |
| **Comet** | nạp 0.6 s, lao 480 px/s tới khi đụng tường/hủy; phá cửa gỗ mục |

## 3. Chiến đấu

### 3.1 Đòn đánh — the Pricket
| Tham số | Giá trị |
|---|---|
| Startup / Active | 2 f (0.033 s) / 5 f (0.083 s) |
| Cooldown (tổng chu kỳ) | 0.36 s |
| Input buffer | 0.15 s |
| Hitbox ngang | 40 × 26 px |
| Hitbox lên / xuống (xuống chỉ trên không) | 28 × 40 px |
| Damage | Iron 4 → Honed 6 → Bronze 8 → Silvered 10 → Consecrated 12 |

### 3.2 Parry bằng cách chém đúng lúc `[CHỐT — Q4]` ⭐
**Không có nút parry riêng.** Đòn chém của Taper *chính là* parry nếu trúng đòn của địch đúng thời điểm.

| Trường hợp | Điều kiện | Kết quả |
|---|---|---|
| **Perfect Parry** | Hitbox chém (active) của Taper chạm hitbox đòn địch có cờ `parryable` trong **6 f đầu (0.10 s)** kể từ khi hitbox đòn địch bật | Taper **không mất máu**; **+22 Flame** (= 2 hit); hitstop 0.12 s; tia lửa vàng-trắng + tiếng **"ting" chuông** đặc trưng; quái thường **choáng 1.0 s**; elite bị ngắt combo; boss **+25 stagger**; **đạn vật lý bị đánh bật lại** (damage ×2 lên kẻ bắn); reset dash & double jump |
| **Clash** | Chạm đòn `parryable` nhưng **sau** cửa sổ 6 f | Không mất máu, hai bên bị đẩy lùi 60 px/s × 0.1 s, hitstop 0.05 s, tiếng "keng" đục; **không** nhận Flame |
| **Không parry được** | Đòn có cờ `parryable = false` | Chém vào không có tác dụng; Taper vẫn trúng đòn |
| Chém hụt | — | Không phạt thêm ngoài cooldown 0.36 s (rủi ro tự nhiên) |

**Ngôn ngữ thị giác (11 §2):**
- Đòn **parry được**: 1 khung **lóe ấm** (ramp F) ở đầu vũ khí/đạn **~0.10 s trước** khi hitbox bật.
- Đòn **không parry được** (đòn Gloam, vồ/grab, AoE mặt đất, laser): **khói tím** (ramp G) quanh vũ khí trong lúc telegraph.

**Quy tắc thiết kế:**
- Mỗi boss có ≥ 1 đòn parry được và ≥ 1 đòn không parry được ở mỗi phase.
- Chém xuống (pogo) cũng parry được đạn/đòn từ dưới lên.
- The Snuffer cũng biết parry (đòn Taper bị đánh bật nếu chém đúng lúc hắn thủ thế).
- Tuning: `parry_window_frames = 6`, `parry_flame_gain = 22`, `parry_hitstop = 0.12`, `parry_stun_small = 1.0`, `parry_boss_stagger = 25`.
- Sigil liên quan (04): *Tempered Bronze* (+3 f cửa sổ parry), *Riposte* (sau Perfect Parry, đòn kế tiếp ×2 damage trong 1 s).

### 3.3 Phản hồi khi đánh trúng (game-feel)
| Sự kiện | Phản hồi |
|---|---|
| Trúng quái | hitstop 0.04 s, flash trắng 0.06 s, quái nhẹ bị đẩy 120 px/s × 0.1 s, tia lửa + giọt sáp |
| Recoil | chém ngang trúng → Taper bị đẩy ngược 60 px/s × 0.08 s |
| **Pogo** | chém xuống trúng quái/gai/vật pogo-able → `vy = -380`, reset dash + double jump |
| Giết quái | hitstop 0.08 s, screenshake nhẹ, quái tan thành sáp + khói, rơi Obol |

### 3.4 Bị đánh
| Tham số | Giá trị |
|---|---|
| Damage thường / đòn nặng boss | 1 / 2 Wax |
| Hitstop | 0.08 s + screenshake vừa |
| Knockback | vx 180 (ra xa nguồn), vy -200 |
| Mất điều khiển / I-frames | 0.15 s / 1.0 s (nhấp nháy) |
| Hazard (gai, nước sâu, sáp sôi, Gloam đặc) | 1 damage + về **safe point** gần nhất |

### 3.5 Quy tắc combat
- Đòn quái mạnh phải **telegraph ≥ 0.4 s**; đòn nhanh (< 0.3 s) chỉ gây 1 damage.
- Contact damage = 1. Không friendly fire, không stamina.

## 4. Máu — **Wax**
- Khởi đầu **5**, tối đa **9**. 4 **Wax Shard** = +1. Hồi máu bằng **Soul** (§5.2).
- HUD: dãy đoạn nến; mất máu = đoạn nến chảy/vỡ.

## 5. **Flame** — tài nguyên trung tâm ⭐
| Tham số | Giá trị |
|---|---|
| Max Flame | 99 (3 nấc × 33); **Wick Thread**: 3 sợi = +33 dự trữ (tối đa +99) |
| Nhận Flame | +11 mỗi hit vào **quái**; **+22 mỗi Perfect Parry** |
| ~~Remelt tốn Flame~~ | **Đã thay bằng Soul (D-096, §5.2):** Flame chỉ còn dùng cho Phép + tầm nhìn |
| Phép | tốn 33 |
| Nghỉ ở Altar | **không** hồi Flame |
| **Mưa** (R1) | đứng dưới mưa không có mái che: -2 Flame/s (không gây damage) |

### 5.2 **Soul** — ô hồi máu `[CHỐT — D-096 + D-097, user yêu cầu 2026-12-04]`
| Tham số | Giá trị |
|---|---|
| Max Soul | 99 = 3 ngăn × 33 (mỗi ngăn = 1 lần hồi) |
| Nhận Soul | +9 mỗi hit vào quái; **+18 mỗi Perfect Parry** (≈ 11 hit để đầy) |
| **Hồi máu (Remelt)** | **giữ nút Heal (S) 2 s**, đứng yên, trên đất; cần ≥ 33 Soul và Wax chưa đầy: tốn **33 Soul → +1 Wax**. Bình đầy = **3 lần hồi** (mỗi lần giữ S lại) |
| Hủy | nhả nút / di chuyển / rơi: không mất gì. **Bị đánh khi đang hồi → hủy, lần hồi đó không thành và mất 33 Soul** |
| Chết / hồi sinh | Soul = 0 (như Flame); Altar không hồi Soul; **Soul được lưu** cùng save |
| Sigil Quick Melt | thời gian giữ ngắn hơn 35% (2 s → 1.3 s) |
- HUD: thanh Soul 3 ngăn xanh lơ ngay dưới dãy Wax; có ≥ 1 ngăn và thiếu Wax thì hiện phím Heal; đầy thì thanh nhấp nháy. Config: `CombatTuning` nhóm "Soul & Remelt heal" (`soul_heal_cost`, `soul_heal_amount`, `remelt_hold_time`).

### 5.1 Tầm nhìn trong vùng tối `[CHỐT — Q6: chỉ phòng tối]`
- Chỉ áp dụng ở phòng có tag `dark`.
- Bán kính sáng: `radius = 48 + Flame × 1.2` px → 0 Flame: 48 px (3 tile); 99: ~167 px (10.4 tile).
- **Sconce**: chém để thắp → nguồn sáng cố định vĩnh viễn (flag). Thắp hết = phòng sáng hẳn.
- Quái săn ánh sáng (Ossuary Hound...): Flame càng cao càng dễ bị phát hiện.
- Config: `light_vision_enabled`.

## 6. Vòng lặp chết `[CHỐT — Q5: chạm để lấy lại]`
1. Hết Wax → lửa tắt (~1.2 s) → fade.
2. Hồi sinh ở **Votive Altar** nghỉ gần nhất: đầy Wax, Flame = 0.
3. Mất toàn bộ **Obol**; sinh **Guttered Remnant** tại chỗ chết (chết do hazard → safe point gần nhất; chết trong phòng boss → ngoài cửa phòng boss).
4. Khi Remnant còn tồn tại: **Max Flame giới hạn 66**.
5. **Chạm vào Remnant** → lấy lại Obol + gỡ giới hạn.
6. Chết lần nữa trước khi lấy → Remnant cũ mất vĩnh viễn, sinh cái mới. Tối đa 1.

## 7. **Votive Altar** (checkpoint)
- Lần đầu: thắp (kích hoạt). **Nghỉ:** hồi đầy Wax, **save**, đặt điểm hồi sinh, **hồi quái thường** (không hồi boss/mini-boss/quái unique).
- Chỉ ở Altar mới đổi **Sigil**. Mỗi 3–6 phút chơi hoặc trước mỗi boss có 1 Altar.

## 8. Tiền — **Obol**
- Nguồn: quái (1–10), boss (50–200), hũ tro/hộp quyên góp (chém vỡ), rương ẩn.
- Dùng: bản đồ, Sigil, Wax Shard, Wick Thread, nâng cấp Pricket (+ Bell Bronze), cửa thu phí.

## 9. Camera
| Tham số | Giá trị |
|---|---|
| Follow | lerp 0.12/frame, look-ahead 48 px theo hướng mặt |
| Deadzone dọc | 32 px |
| Room bounds | clamp trong phòng |
| Nhìn lên/xuống | giữ ↑/↓ đứng yên 0.5 s → pan 64 px |
| Chuyển phòng | fade đen 0.25 s, giữ vận tốc |
| Boss arena | khóa khung arena |
- Camera bám **pixel nguyên** (snap) để không rung pixel.

## 10. Input mapping `[CHỐT — D-096]`
Tất cả hành động dồn vào cụm tay trái **A S D F / Z X C V**; di chuyển chỉ bằng phím mũi tên (không WASD).
| Hành động | Keyboard | Controller (Xbox) |
|---|---|---|
| Di chuyển | ← → ↑ ↓ | Left stick / D-pad |
| Nhảy | X | A |
| Chém (cũng là parry) | C | X |
| Dash | Z | RB / RT |
| Phép (nhấn; ←/→ Ember Shot, ↓ trên không Molten Drop, ↑ Bell Toll) | D | B |
| **Hồi máu (giữ 2 s, tốn 1 ngăn Soul → +1 Wax)** | **S** | LB |
| Tương tác | A (hoặc ↑ khi đứng gần) | ↑ / Y |
| Censer Chain | V | LT |
| Bản đồ nhanh (giữ) | F (hoặc Tab) | View |
| Menu | Esc | Start |
- Rebinding đầy đủ bắt buộc (Settings có cả Heal). Không còn phím phụ ngoài cụm (Space, J, K, L, I, Shift, WASD đã bỏ).

## 11. Game-feel checklist (trước vertical slice)
- [ ] Coyote time + jump buffer + jump cut
- [ ] Hitstop trúng/bị trúng/parry (3 mức khác nhau)
- [ ] Parry: lóe ấm báo trước, "ting" chuông, tia lửa, Taper bùng lửa
- [ ] Screenshake theo cường độ (option tắt)
- [ ] Flash trắng khi quái bị trúng
- [ ] Particle: bụi chạy/đáp, tia lửa + giọt sáp, khói khi quái chết
- [ ] Squash & stretch nhảy/đáp
- [ ] Ngọn lửa Taper phản ứng vận tốc & Flame
- [ ] SFX mọi hành động (kể cả chém trượt)
- [ ] Rumble nhẹ (`Input.start_joy_vibration`)
- [ ] Input không bị "nuốt"
