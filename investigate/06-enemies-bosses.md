# 06 — Enemies & Bosses `[ĐỀ XUẤT]`

> HP tính theo **damage gốc Pricket = 4**. "Hits" = số hit với vũ khí cấp 0. Khoảng cách/tốc độ theo đơn vị 640×360 (03). Cột **Parry**: ✔ parry được (lóe ấm) · ✖ không (khói tím).
> Mọi telegraph tuân thủ 03 §3.4. Quái chết: tan thành sáp chảy + khói xám (không gore).

## 1. Archetypes
| Archetype | Hành vi | Dạy người chơi |
|---|---|---|
| Walker | Đi tuần, quay đầu ở mép/tường | Chém cơ bản |
| Charger | Thấy người chơi → khựng (telegraph) → lao | Nhảy qua / né |
| Flyer-swoop | Lượn, khóa vị trí → lao chéo | Đánh lên, timing |
| Shielded | Chặn damage 1 hướng | Đánh sau / pogo |
| Ranged | Bắn đạn vòng cung/thẳng | Áp sát, Ember Shot |
| Ambusher | Giả làm trang trí | Cảnh giác |
| Swarm | Đàn nhỏ, 1 hit/con | Chém quét, Bell Toll |
| Elite | 2–3 đòn, poise | Mini-boss thu nhỏ |
| Light-hunter | Phát hiện theo bán kính Flame của người chơi | Quản lý Flame |

## 2. Quái vertical slice (R0 + R1)
| Quái (EN / VN / code id) | Archetype | HP (hits) | Dmg | Obol | Hành vi |
|---|---|---|---|---|---|
| **Gutterling** / Nến Rỉ / `gutterling` | Walker | 8 (2) | 1 | 2 | Cây nến tan chảy bò 40 px/s, quay ở mép, để vệt sáp |
| **Gloam Crow** / Quạ U / `gloam_crow` | Flyer-swoop | 8 (2) | 1 | 3 | Lượn sin; người chơi trong 120 px → đứng khựng 0.5 s (xù lông, kêu) → lao thẳng 260 px/s tới vị trí đã khóa |
| **Reliquary Pilgrim** / Kẻ Hành Hương / `pilgrim` | Shielded | 12 (3) | 1 | 4 | Ôm hộp thánh tích làm khiên phía trước; chỉ chém được từ sau/trên; pogo lên hộp được |
| **Weeping Statue** / Tượng Khóc / `weeping_statue` | Ambusher | 12 (3) | 1 | 5 | Đứng im như tượng mộ; người chơi < 64 px → nứt đá 0.4 s → vung tay; sau đó đi chậm |
| **Coffin Crawler** / Quan Tài Bò / `coffin_crawler` | Charger | 16 (4) | 1 | 8 | Thấy người chơi → nắp hé, rung 0.45 s → lao 240 px/s; đụng tường → bật nắp choáng 0.8 s (punish) |
| **Censer Bearer** / Kẻ Cầm Lư / `censer_bearer` | Ranged | 12 (3) | 1 | 6 | Lắc lư hương 0.5 s → ném cục than vòng cung (clash được); lùi khi bị áp sát |
| **Gloam Rats** / Chuột U / `gloam_rat` | Swarm | 4 (1) | 1 | 1 | Đàn 4–6 con trào ra từ khe mộ |
| **Lychgate Guard** / Lính Cổng / `lychgate_guard` | Elite | 32 (8) | 1 | 20 | Khiên trước (chém khiên = clash); đâm kích (telegraph 0.5 s, kẹt 0.7 s); bị đánh từ sau thì quay lại sau 0.3 s |

## 3. Quái các vùng sau (phác)
| Vùng | Quái |
|---|---|
| R2 Ossuary Deep | Skull Swarm (swarm), Bone Stacker (ambusher, sọ xếp thành tháp đổ xuống), Blind Mourner (light-hunter), Ossuary Bat (flyer treo trần), Lantern Ghoul (ranged — cũng là nguồn sáng khi chết) |
| R3 Chandlery | Molten Gutterling (walker để lại vệt nóng), Mold Golem (elite, đúc quái sáp), Wick Snake (sợi bấc cháy quất), Dripping Ceiling (hazard-enemy) |
| R4 Drowned Cathedral | Drowned Choirboy (ranged sóng âm), Pew Mimic (ambusher hàng ghế), Stained Wisp (flyer kính màu), Font Eel (dưới nước, cần Glass Lantern), Cathedral Knight (elite) |
| R5 Belfry | Bell Imp (tấn công theo tiếng chuông), Clockwork Gargoyle (charger), Rope Hangman (đu dây), Pendulum Blade (hazard-enemy) |
| R6 Mausoleum of Kings | Wax Courtier (elite đôi), Royal Hound, Effigy Guard, bẫy lăng |
| R7 Vigil Spire | Phiên bản Gloam-hóa quái các vùng + Memory Shade (lặp lại di chuyển của người chơi trễ 2 s) |

## 4. Boss — template
1. Arena riêng, camera khóa, cửa đóng khi vào.
2. 2–3 phase theo % HP; phase mới thêm/biến đổi đòn, không chỉ tăng tốc.
3. 3–5 đòn; mỗi đòn: tên, telegraph (hình + âm), thời gian telegraph, hitbox, punish window, cách né.
4. ≥ 1 đòn ✔ parry được và ≥ 1 đòn ✖ mỗi phase (03 §3.2).
5. Chọn đòn có trọng số, không lặp 1 đòn > 2 lần liên tiếp.
6. Stagger sau mỗi X damage (Perfect Parry +25): boss ngã 1.5 s.
7. Lần đầu thắng: 2–4 phút.
8. Intro ≤ 3 s (skip sau lần đầu) + tên boss.

## 5. Boss vertical slice — spec chi tiết

### 5.1 **Lychgate Sentinel** — gatekeeper R0
- **Lore:** Tượng hiệp sĩ đá-sắt canh cổng nghĩa trang, đầu là chiếc đèn lồng sắt đã tắt. Gloam điều khiển bộ giáp.
- **HP** 60 (15 hits). **Stagger** mỗi 20 dmg. **Arena** 1 màn hình, sàn phẳng, 2 bệ đá hai bên cao 4 tile.
- **Phase 2** (≤ 50%): đèn trên đầu bùng lửa tím Gloam, tốc độ +15%.

| Đòn | Telegraph | Hiệu ứng | Punish | Né |
|---|---|---|---|---|
| **Mace Slam** | 0.6 s nâng chùy đèn, rít kim loại | Đập 64 px trước mặt; P2: + sóng chấn 2 bên (cao 1 tile, 200 px/s) — chùy ✔, sóng chấn ✖ | 0.8 s | Lùi / nhảy qua sóng |
| **Shield Charge** | 0.5 s cúi, chân cào đất | ✖ Lao 300 px/s tới tường; đụng tường → choáng 1.0 s; P2: lao 2 lần | 1.0 s | Nhảy qua (cao 2.5 tile) / dash qua |
| **Leap Slam** | 0.4 s khuỵu gối | Nhảy tới x người chơi (khóa lúc cất cánh), đáp sau 0.9 s, AoE 48 px ✖ | 0.6 s | Chạy khỏi điểm đáp |

- Thưởng: mở cổng R1, 100 Obol.

### 5.2 **The Gravewarden** — Warden 1, R1
- **Lore:** Người đào mộ khổng lồ của Vespergrave, giữ Mảnh Chuông trong chiếc đèn bão đeo hông. Từng chôn cất tử tế; giờ "chôn" mọi thứ còn động đậy.
- **HP** 140 (35 hits ở dmg 4). **Stagger** mỗi 35 dmg.
- **Arena:** nghĩa trang mở, rộng 1.5 màn hình, 3 bậc (cao 0/3/6 tile), **mưa** (03 §5) — có 2 mái lăng nhỏ để trú.
- **Phase:** P1 100–60% · P2 60–25% · P3 < 25%.

| Đòn | Phase | Telegraph | Hiệu ứng | Punish | Né |
|---|---|---|---|---|---|
| **Shovel Sweep** | 1+ | 0.55 s vung xẻng ra sau, bùn văng | ✔ Quét ngang 96 px, cao 1.5 tile | 0.7 s | Nhảy qua / lùi |
| **Grave Toss** | 1+ | 0.5 s xúc đất, xẻng sáng lên | ✔ Ném tảng đất vòng cung (Perfect Parry → bật ngược gây dmg boss); P2: ném 2 tảng + 1 bia mộ ✖ | 0.5 s | Theo quỹ đạo; clash |
| **Murder of Crows** | 1+ | 0.6 s giơ đèn bão, tiếng quạ | 3 quạ lần lượt lao vào vị trí người chơi (cách 0.4 s); P2: 5 quạ | 1.2 s lúc gọi | Chạy liên tục; quạ chết 1 hit (+Flame!) |
| **Dig Under** | 2+ | Đào xuống đất; ụ đất nhô dưới chân người chơi 0.7 s | ✖ Trồi lên hất xẻng lên (cao 4 tile) | 0.9 s sau khi trồi | Dash/chạy khỏi ụ đất |
| **Open the Graves** | 3 | Đập xẻng xuống đất 1 s (1 lần khi vào P3) | Mở 3 huyệt: Gutterling bò ra theo đợt; **mưa nặng** (Flame -4/s ngoài mái che); đèn bão rơi Gloam để lại vũng 2 s | — | Ưu tiên giết Gutterling lấy Flame, đứng dưới mái |

- Thưởng: Mảnh Chuông 1, **Ignite**, 200 Obol.

## 6. Các boss khác (phác)
> Mục tiêu full game 12–15h: **~22 boss + mini-boss**. Danh sách dưới đây ~17; thêm mini-boss khi thiết kế từng vùng (mỗi vùng 1–2).
| Boss | Vùng | Ý tưởng |
|---|---|---|
| **The Snuffer** #1/#2/#3 | R1/R4/R7 | Duelist nhanh như người chơi, vũ khí chụp tắt nến cán dài: dash, combo 3 hit ✔ (đấu parry qua lại), **chụp** ✖ (grab — dính thì mất toàn bộ Flame), hắn cũng **parry** đòn Taper nếu Taper chém lúc hắn thủ thế 0.4 s. #1 rút lui ở 50% |
| **Ossuary Hound** | R2 (mini) | Chó săn mù khổng lồ bằng xương; **săn theo ánh sáng** — Flame cao thì nó lao chính xác; Flame thấp thì nó đánh hụt. Người chơi cân bằng giữa hồi máu và ẩn mình. Sconce trong arena dùng làm mồi nhử |
| **Wax Matron** | R3 | Boss khổng lồ cố định; rót "con" sáp từ vạc; sáp rót ra đông thành platform tạm; đánh vào lõi khi lớp sáp ngoài tan |
| **Hollow Choir** | R4 | Nhiều tượng ca sĩ trên ban công; sóng âm hình nốt nhạc (né theo cao độ: thấp = cúi/nhảy, cao = đứng đất); phải phá từng tượng; phase nước dâng |
| **Bellwright** | R5 | Mọi đòn theo **BPM cố định** của chuông; chuông lớn trong arena đung đưa làm platform; tempo tăng mỗi phase |
| **Effigy King** | R6 (optional) | Tượng sáp vua: mỗi phase tan chảy và đúc lại thành hình dạng mới (hiệp sĩ → rắn sáp → vương miện bay) |
| **The Grieving Synod** | R7 (final) | Khối hợp nhất các trưởng lão Synod thành chân nến khổng lồ; 3 phase — chân nến, Gloam trào, phase cuối trong bóng tối hoàn toàn (Flame = tầm nhìn); Archchandler lộ ra ở lõi |
| **The Unmourned** | R7 (ẩn, ending C) | Trái tim Gloam: dùng lại bộ chiêu của người chơi; Flame ngược (người chơi nhận Flame khi *bị trúng* lần đầu mỗi đòn) |
| **The Archivist** | R8 | Kẻ lưu trữ nhiều tay, ném sách (✔ bật lại được), xếp lại kệ sách làm arena đổi hình; phải rung chuông nhỏ để mở lõi |
| **Lock Keeper** | R9 (mini) | Chiến đấu trên thuyền tang đang trôi; mở/đóng cống tạo sóng ✖; đòn sào ✔ |
| **The Gardener** | R10 (optional) | Người làm vườn tượng sáp, cắt tỉa bằng kéo lớn (✔), rải tro mù (✖); dây gai mọc chia arena |
