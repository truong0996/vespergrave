# WORKFLOW — Làm việc với AI agent & Human-in-the-loop

> Dành cho **user** (cách giao việc) và **agent** (cách nhận việc). Agent: đọc §3 và §4 mỗi phiên.

---

## 1. Nguyên tắc
1. **1 phiên = 1 task nhỏ** (lấy từ `09-roadmap-backlog.md`). Xong task → mở phiên mới. Tiết kiệm token, ít lạc đề, dễ chuyển agent.
2. **Docs là bộ nhớ chung.** Agent không nhớ gì giữa các phiên; mọi thứ cần nhớ phải nằm trong `investigate/` hoặc git.
3. **Git là lưới an toàn.** Mỗi task = 1 commit (hoặc 1 branch). Agent sai → revert, không mất gì.
4. **Human quyết "cảm giác" và "hướng đi", agent quyết "cách làm".**

## 2. Cách mở phiên agent mới (user copy-paste)

### Mở agent ở đâu?
Mở agent ở **thư mục gốc dự án `F:\temp\my-stuff\vespergrave\`** — chứa cả `investigate/` và `game/` — để agent đọc được docs **và** ghi được code (Codex ở chế độ sandbox chỉ ghi được trong thư mục đang mở).
Thư mục gốc có sẵn `AGENTS.md` (Codex), `CLAUDE.md` (Claude Code), `GEMINI.md` (Gemini CLI) trỏ về `investigate/AGENTS.md` → agent tự đọc khi mở. Câu lệnh mẫu vẫn nhắc lại cho chắc.

### Mẫu A — Làm task tiếp theo (dùng nhiều nhất)
```
Đọc investigate/AGENTS.md và investigate/WORKFLOW.md rồi làm theo.
Task: làm task chưa xong tiếp theo trong investigate/09-roadmap-backlog.md.
```
Muốn chỉ định task: thay dòng Task bằng `Task: M1 — Player FSM Idle/Run/Jump/Fall + coyote, buffer, jump cut`.

### Mẫu B — Bàn thiết kế (chưa code)
```
Đọc investigate/AGENTS.md. Mình muốn bàn thiết kế: <chủ đề, vd boss The Archivist>.
Chưa code. Đưa 2–3 phương án ngắn gọn + đề xuất, chờ mình chọn rồi ghi vào docs và decision-log.
```

### Mẫu C — Phản hồi sau khi chơi thử
```
Đọc investigate/AGENTS.md. Mình vừa chơi thử bản build của task <tên task>. Feedback:
- [Cảm giác] <vd: nhảy hơi lơ lửng, rơi chậm>
- [Bug] <vd: kẹt vào góc tường khi wall jump ở phòng test_04>
- [Ý tưởng] <vd: muốn có tiếng sáp nhỏ giọt khi đứng yên>
Phân loại, đề xuất cách sửa (số liệu cụ thể nếu là tuning), chờ mình OK rồi sửa.
```

### Mẫu D — Task art
```
Đọc investigate/AGENTS.md, investigate/11-visual-design-language.md, investigate/12-ai-art-pipeline.md.
Task art: <vd: tileset R1 — đá, mép sáng, one-way, gai, mái che>.
Làm theo pipeline, chạy validator, xuất contact sheet cạnh golden set để mình duyệt.
```

### Mẫu E — Agent khác review (cross-review)
```
Đọc investigate/AGENTS.md. Review commit cuối (git show HEAD) so với docs liên quan:
có sai spec, bug, hay vi phạm quy tắc art/code không? Chỉ báo cáo, chưa sửa.
```

### Mẫu F — Hết token giữa chừng / agent bị ngắt
```
Đọc investigate/AGENTS.md. Phiên trước bị ngắt giữa chừng khi làm <task>.
Xem git status/git diff và entry cuối session-log.md, đánh giá phần đã làm, rồi làm tiếp.
```

## 3. Giao thức mỗi phiên (agent PHẢI làm, dù user chỉ gõ câu ngắn)
1. **Đọc tối thiểu:** `AGENTS.md` → entry cuối `session-log.md` → task trong `09` → **chỉ** các mục docs mà task tham chiếu (vd "03 §2"). Không đọc toàn bộ docs.
2. **Kiểm tra trạng thái:** `git status`; nếu có thay đổi chưa commit từ phiên trước → báo user trước khi làm.
3. **Kế hoạch ngắn** (≤ 10 dòng): làm gì, file nào tạo/sửa, kiểm tra bằng cách nào.
   - Task thuộc loại **Gate** (§4) → **dừng chờ user OK**.
   - Task thường → làm luôn (vẫn in kế hoạch để user theo dõi).
4. **Làm** đúng phạm vi task; thấy việc ngoài phạm vi → ghi vào Backlog trong `09`, không tự làm.
5. **Tự kiểm tra:** chạy test headless, validator (map/art), chạy game bằng `--input-script`/`--screenshot` nếu task có hình ảnh/chuyển động. **Không bao giờ mở cửa sổ Godot trên màn hình của user:** test luôn `--headless`; chụp ảnh luôn qua `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path <đường dẫn tuyệt đối>/game ...` (lệnh phải BẮT ĐẦU bằng `xvfb-run`, không `cd … &&` phía trước; mẫu ở `game/README.md`). Chưa có `xvfb-run` → nhờ user `! sudo apt install xvfb`, không tự `sudo`, không chụp bằng cửa sổ thật.
6. **Báo cáo** ngắn: đã làm gì, kết quả test (pass/fail thật), user cần thử gì (lệnh chạy cụ thể + phòng nào + phím nào).
7. **Ghi nhớ:** đánh `[x]` trong `09`, append `session-log.md`, thêm `decision-log.md` nếu có quyết định mới, cập nhật `AGENTS.md §3` nếu trạng thái dự án đổi.
8. **Commit** (`git add` đúng file, message: `M1: player jump with coyote time and buffer`). Không push nếu user chưa yêu cầu.

## 4. Human-in-the-loop — các cổng (Gate) cần user
| Gate | Khi nào | User làm gì | Thời gian |
|---|---|---|---|
| **G1 Thiết kế** | Cơ chế mới, đổi thứ đã `[CHỐT]`, thêm vùng/boss/ability, story | Chọn phương án | 5 phút |
| **G2 Cảm giác** | Cuối M1 (di chuyển), M2 (chiến đấu), mỗi boss, mỗi ability mới | Chơi thử 5–10 phút, gửi feedback (Mẫu C) | 10–15 phút |
| **G3 Art** | Golden set (M5), palette/tileset mỗi vùng mới, design sheet mỗi boss/NPC | Duyệt contact sheet: OK / sửa gì | 5 phút |
| **G4 Milestone** | Cuối mỗi milestone | Chơi trọn bản build, quyết đi tiếp hay sửa | 30–60 phút |
| **G5 Tiền & bên ngoài** | Cài tool trả phí, dịch vụ online, publish, push lên GitHub | Đồng ý / từ chối | 1 phút |

**Agent tự quyết (không cần hỏi):** chi tiết code, refactor trong phạm vi task, viết test, sửa bug đúng spec, tạo asset nhỏ theo art bible đã duyệt, tuning trong lúc chờ user feedback (ghi rõ đã đổi số nào).

## 5. Nhịp làm việc gợi ý
```
[User] Mẫu A ─► [Agent] kế hoạch ─► (Gate? chờ OK) ─► code + test ─► báo cáo + commit
                                                                     │
[User] chơi thử khi tới Gate G2/G4 ◄─────────────────────────────────┘
   │
   └─► Mẫu C (feedback) ─► [Agent] sửa ─► ... ─► milestone xong ─► G4
```
- Task không có Gate: user chỉ cần mở phiên mới với Mẫu A liên tục; mỗi vài task chơi thử 1 lần.
- Dùng **2 agent chéo nhau** cho việc quan trọng: agent X làm, agent Y review (Mẫu E). Rẻ hơn sửa bug muộn.

## 6. Cách chơi thử (user)
- Mở editor: gõ `godot-editor game/project.godot` → nhấn **F5**.
- Hoặc chạy thẳng: `godot --path game`.
- Vào thẳng phòng cần thử: `godot --path game -- --room=<room_id> --grant=all` (khi M1 có hook này).
- Phím debug (08 §7): F1 hitbox, F2 bất tử, F3 teleport, F4 ability, F9 chỉnh số realtime.

## 7. Mẹo tiết kiệm token
- Mở phiên mới cho mỗi task; đừng kéo dài 1 phiên qua nhiều task.
- Chỉ định task cụ thể + mục docs (vd "theo 03 §3.2") để agent khỏi đọc lan man.
- Feedback cụ thể, có số liệu ("nhảy cao quá, giảm còn ~4 tile") → ít vòng sửa.
- Việc cơ học (viết `.pxt`, test, refactor nhỏ) có thể dùng model rẻ hơn; việc thiết kế/kiến trúc/review dùng model mạnh.
