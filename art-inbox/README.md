# art-inbox — nơi bỏ ảnh Gemini vào

Thư mục này nằm **ngoài `game/`** nên Godot không import ảnh thô. Agent sẽ xử lý (xoá nền, cắt, canh tỉ lệ, rig) rồi đưa bản sạch vào `game/assets/`.
Prompt nằm ở `PROMPTS.md`. Quyết định liên quan: **D-071** (art gốc HD 1920×1080).

## Quy trình mỗi asset
1. Mở **một chat Gemini mới cho mỗi nhân vật/quái** (giữ nhất quán trong chat đó).
2. Dán **STYLE PREAMBLE** (PROMPTS.md §0) rồi dán prompt của asset. Từ ảnh thứ hai trở đi, **đính kèm ảnh anchor đã duyệt** và thêm câu "Match the attached reference exactly (same character, same line weight, same palette)".
3. Sinh vài biến thể, chọn bản đẹp nhất. Nếu sai thiết kế (vd quái có màu cam ấm), bảo Gemini sửa ngay trong chat thay vì làm lại từ đầu.
4. Lưu ảnh vào đúng thư mục con, đặt tên `<asset>_<pose>_v<số>.png` (ví dụ `taper_idle_v1.png`, `gutterling_attack_v2.png`). PNG, giữ nguyên độ phân giải Gemini trả về (không tự nén/resize).
5. Nhắn mình: "đã bỏ ảnh `<asset>`". Mình xoá nền, kiểm tra, ghép contact sheet cạnh các asset đã duyệt để bạn duyệt **G3**.

## Thứ tự khuyến nghị
1. `00_style_anchor/` — **Taper anchor** (PROMPTS §1). Duyệt xong mới làm tiếp, vì mọi thứ sau đều lấy ảnh này làm tham chiếu phong cách.
2. `01_taper/` — bộ pose Taper (§2).
3. `02_enemies/` — 8 quái (§3), mỗi quái 1 ảnh "pose sheet".
4. `03_bosses/` — 3 boss (§4).
5. `04_ui_vfx/`, `05_environment/` — sau khi nhân vật ổn (§5).

## Quy ước chung
- Nền ảnh: **xanh lá phẳng `#00FF00`** (Gemini không xuất được nền trong suốt; mình sẽ tách bằng chroma key). Không đổ bóng xuống đất, không có cảnh nền.
- Nhìn **ngang, quay sang phải**, một pose/ô, tỉ lệ ô vuông 1:1, nhân vật không chạm mép ảnh.
- **Taper và quái không có lửa trong ảnh** nếu prompt nói vậy: ngọn lửa là lớp động do code/shader vẽ (bám đúng bấc, run, nghiêng theo vận tốc).
- Quy tắc màu lửa = phe (11 §2): lửa cam ấm chỉ của Taper/NPC/đồ tương tác; quái và boss chỉ có lửa/khói **tím xám** (Gloam). Nếu ảnh quái có cam/vàng → yêu cầu sửa.
- Không chữ, không watermark, không ký hiệu tôn giáo có thật, không neon tím-xanh.
- Ảnh nào là phiên bản bạn **duyệt cuối**, thêm hậu tố `_APPROVED` vào tên để mình biết dùng bản nào.
