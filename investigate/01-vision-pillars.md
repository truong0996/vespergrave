# 01 — Vision & Design Pillars

## 1. High concept
- **Thể loại:** 2D metroidvania, side-scrolling, soulslike-lite. `[CHỐT]`
- **Bối cảnh:** gothic dark fantasy — thành phố nghĩa địa **Vespergrave** chìm trong hoàng hôn vĩnh cửu. `[CHỐT hướng, chi tiết ĐỀ XUẤT]`
- **Nhân vật:** **Taper**, một cây nến sống nhỏ.
- **Art:** pixel art 640×360, do AI agent tạo theo art bible (11, 12). `[CHỐT]` · **Tech:** Godot 4.7 (GDScript). `[CHỐT]`
- **Cảm giác mục tiêu:** cô độc, u buồn nhưng đẹp; chiến đấu chặt và công bằng; khám phá đầy bí mật; thắng boss là cảm giác "mình đã giỏi lên".
- **Một câu:** *"Một ngọn nến nhỏ đi xuyên thành phố của người chết — nơi mỗi lần tự chữa lành là một lần thế giới tối đi."*

## 2. Nguồn cảm hứng (chỉ ở mức cơ chế thể loại)
| Game | Lấy cảm hứng gì | KHÔNG lấy |
|---|---|---|
| Hollow Knight | Combat cận chiến nhanh, pogo, checkpoint + hệ charm theo slot, bản đồ khám phá, kể chuyện bằng môi trường | Côn trùng, tên/nhân vật/kỹ năng/charm, art style đen-trắng nét phẳng, cấu trúc "3 Dreamers", tên "notch" |
| Dark Souls | Checkpoint hồi quái, mất tiền khi chết + chạy về nhặt, shortcut, boss học pattern, lore rời rạc | Stamina, equip load, RPG stats, cốt truyện "nối lửa" |
| Blasphemous | Combat + gothic dark fantasy | Hình tượng Công giáo/sám hối |
| Ori | Movement mượt | — |
| Celeste | Coyote time, jump buffer, input forgiving | — |
| Dead Cells | Game-feel (hitstop, screenshake) | Roguelite |
| Candleman (puzzle 3D, nhân vật cây nến) | — (chỉ lưu ý: concept "nhân vật nến" đã có; ta khác ở thể loại, cơ chế, cốt truyện) | Mọi thứ |

## 3. Design Pillars `[ĐỀ XUẤT]`
Mọi tính năng mới phải phục vụ ít nhất 1 pillar; mâu thuẫn → pillar trên thắng.

1. **Ngọn lửa là cái giá của mọi thứ** — Một tài nguyên duy nhất (**Flame**) dùng để hồi máu, dùng phép, và chiếu sáng vùng tối. Luôn phải chọn: *hồi máu hay nhìn thấy đường? Phép hay an toàn?*
2. **Chiến đấu chặt, công bằng, đọc được** — Đòn mạnh có telegraph rõ (≥0.4s), hitbox trung thực, input phản hồi ngay.
3. **Tò mò luôn được thưởng** — Tường lạ, lối rẽ, đường cụt đều có thể chứa bí mật, shortcut, hoặc lore.
4. **Thành phố tự kể chuyện về nỗi đau và sự buông bỏ** — Ít cutscene; kể bằng môi trường, văn bia, mô tả item. Gothic, trang nghiêm, có chút hài đen.

## 4. "Soulslike-lite" nghĩa là gì `[ĐỀ XUẤT]`
**CÓ:** checkpoint (**Votive Altar**) hồi quái thường; chết → mất toàn bộ **Obol**, để lại **Guttered Remnant** tại chỗ chết, chạm để lấy lại, chết lần nữa thì mất; boss pattern rõ; shortcut một chiều; lore ẩn.
**KHÔNG:** stamina bar; level/stat point (tăng sức qua item tìm được); equip load; nhiều loại vũ khí (1 vũ khí + 3 phép + Sigil); mất item/ability khi chết.

## 5. Điểm khác biệt (USP)
1. **Flame = máu hồi + mana + tầm nhìn** (03 §5). Vùng tối biến việc hồi máu thành quyết định chiến thuật; boss mù săn theo ánh sáng (người chơi tự "tắt bớt" để ẩn).
2. **Thế giới nến & tang lễ:** mưa dập lửa, sáp nóng đông lại thành platform, đèn chùm làm điểm móc, chuông làm nhịp gameplay.
3. **Movement gắn chất liệu nến:** Hot Wax (bám tường bằng sáp chảy), Glass Lantern (lặn dưới nước không tắt lửa), Censer Chain (móc đèn chùm).
4. **Chủ đề:** nhớ khác với níu giữ — ending thật là ending "buông bỏ".

## 6. Mục tiêu sản phẩm
| Hạng mục | Mục tiêu |
|---|---|
| Platform | **PC** (Windows, Linux) qua export native của Godot → Steam (GodotSteam); kiểm tra Steam Deck |
| Input | Controller-first, keyboard đầy đủ |
| Thời lượng vertical slice | 30–45 phút |
| Thời lượng full game | **12–15 giờ** (critical path ≈ 10h) `[CHỐT]` |
| Ngôn ngữ | English + Tiếng Việt (string table) |
| Độ khó | Khó nhưng công bằng; có assist option (Q7) |
| Team | User (định hướng, duyệt) + AI agents (code + art); ưu tiên tiết kiệm token |

## 7. Non-goals
Multiplayer; procedural/roguelite; 3D/2.5D; crafting/farming; dialogue tree phức tạp (chỉ 3 ending).
