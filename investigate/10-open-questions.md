# 10 — Open Questions

> Agent: khi user trả lời, chuyển câu hỏi sang bảng "Đã trả lời" + thêm entry `decision-log.md`.
> Ưu tiên: 🔴 chặn việc bắt đầu code · 🟠 cần trước vertical slice · 🟢 quyết sau được

## Đã trả lời
| ID | Câu hỏi | Quyết định | Decision |
|---|---|---|---|
| Q1 | Engine? | **Godot 4** (lúc đầu chọn TypeScript + Phaser, sau đổi sang Godot) | D-013 |
| Q2 | Art style? | Lúc đầu chọn vẽ tay HD → **đổi sang pixel art 640×360** vì quá tốn công | D-015 |
| Q3 | Bối cảnh? | **Không** dùng chủ đề Việt Nam → **Nến Gothic** (Vespergrave, Taper) | D-006 |
| Q4 | Parry? | **Có**, bằng cách **chém đúng lúc**, không có nút riêng | D-018 |
| Q5 | Lấy lại tiền khi chết? | **Chạm vào Remnant** là lấy lại | D-009 |
| Q6 | Flame = tầm nhìn? | **Chỉ trong phòng tối** | D-007 |
| Q9 | Quỹ thời gian / thời lượng | Agent chạy thoải mái tới khi hết token nhưng **ưu tiên tiết kiệm**; game dài **12–15h** | D-016 |
| Q16 | Ai vẽ art? | **AI agent** | D-017 |
| Q20 | Công cụ sinh ảnh | **Hybrid, ưu tiên miễn phí** | D-021 |
| Q22 | Duyệt hướng art bible (tranh khắc gỗ dưới ánh nến, màu lửa = phe, Vesper 32) | **Đồng ý** | D-019 |
| — | Design hình ảnh | Phải có **ngôn ngữ chung**, không mang dáng dấp "AI slop"; được mượn ý tưởng (Pinterest...) | D-019 → `11-visual-design-language.md` |

## Còn mở
| ID | Ưu tiên | Câu hỏi | Lựa chọn | Đề xuất của agent | TT |
|---|---|---|---|---|---|
| Q21 | 🟢 | Nguồn **nhạc & SFX** | AI music tool / thư viện CC0-royalty free / thuê | Thư viện CC0 cho SFX; nhạc quyết sau M4 | ✅ **User (2026-12-04): nhạc Claude tự làm (AI/procedural OK); SFX giữ procedural (D-079)** |
| Q7 | 🟢 | Hỗ trợ độ khó | (a) Một độ khó · (b) Assist mode · (c) Chọn đầu game | **(b)** | ⏳ |
| Q8 | 🟢 | Ngôn ngữ | (a) EN + VN · (b) EN · (c) VN | **(a)** | ⏳ |
| Q10 | 🟢 | Platform | PC (Windows/Linux) + Steam Deck; console sau | Như đề xuất | ⏳ |
| Q11 | 🟢 | Stamina? | Không / Có | **Không** | ⏳ |
| Q12 | 🟢 | Hệ bản đồ | (a) Mua map vùng + tự cập nhật ngay · (b) Chỉ cập nhật ở Altar · (c) Tự động | **(a)** | ⏳ |
| Q13 | 🟢 | Tên game | Vespergrave / khác | Giữ **Vespergrave** | ⏳ |
| Q14 | 🟢 | Wall cling | (a) Mọi tường trừ kính/kim loại ướt · (b) Chỉ tường đặc biệt | **(a)** | ⏳ |
| Q15 | 🟢 | Overcharm? | Có / Không | **Không** | ⏳ |
| Q17 | 🟢 | Renderer Godot | Compatibility / Mobile / Forward+ | **Compatibility** | ⏳ |
| Q18 | 🟢 | Test framework | GUT / gdUnit4 | **GUT** | ⏳ |
| Q19 | 🟢 | Story: Taper là nến của con Archchandler; ending C "buông bỏ" | Ok / chỉnh | Giữ | ⏳ |
| Q23 | 🟢 | 3 vùng mới cho 12–15h: Sunken Archive, Undercroft Canals, Ashen Orangery | Ok / đổi | Giữ | ⏳ |
