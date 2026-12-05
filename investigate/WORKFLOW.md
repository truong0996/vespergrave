# WORKFLOW — Làm việc với AI agent & Human-in-the-loop (2 người)

> Dành cho **người** (cách giao việc) và **agent** (cách nhận việc). Agent: đọc §3, §4 và §8 mỗi phiên.
> Repo có **2 contributor**: `truong0996` (chủ repo, **PM**) và `hunghuynh118` (D-098, D-099). "User" trong docs = người đang mở phiên agent.

---

## 1. Nguyên tắc
1. **1 phiên = 1 task nhỏ = 1 branch = 1 PR** (task lấy từ `09-roadmap-backlog.md`). Xong task → mở phiên mới. Tiết kiệm token, ít lạc đề, dễ chuyển agent.
2. **Docs là bộ nhớ chung.** Agent không nhớ gì giữa các phiên, và memory riêng của agent (Claude memory, `~/.claude/CLAUDE.md`…) **không** chia sẻ cho người kia. Mọi thứ cần nhớ phải nằm trong `investigate/` hoặc git.
3. **`main` bị khóa** (D-098): không ai push thẳng; mọi thay đổi qua PR, CI (`python-tests` + `godot-tests`) phải xanh, branch phải cập nhật theo `main` mới nhất. Merge kiểu **squash** (GitHub chỉ bật squash; commit trên `main` lấy tiêu đề + mô tả PR) → trên `main` mỗi task vẫn là 1 commit, nên **đặt tiêu đề PR đúng dạng message commit**.
4. **Human quyết "cảm giác" và "hướng đi", agent quyết "cách làm".** Quyết định thiết kế lớn cần **cả 2 người** (§4).

## 2. Cách mở phiên agent mới (copy-paste)

### Mở agent ở đâu?
Mở agent ở **thư mục gốc của repo đã clone** (chứa cả `investigate/` và `game/`), để agent đọc được docs **và** ghi được code.
Thư mục gốc có sẵn `AGENTS.md` (Codex), `CLAUDE.md` (Claude Code), `GEMINI.md` (Gemini CLI) trỏ về `investigate/AGENTS.md` → agent tự đọc khi mở.

### Mẫu A — Làm task tiếp theo (dùng nhiều nhất)
```
Đọc investigate/AGENTS.md và investigate/WORKFLOW.md rồi làm theo.
Task: làm task chưa xong tiếp theo trong investigate/09-roadmap-backlog.md mà chưa ai nhận.
```
Muốn chỉ định task: thay dòng Task bằng `Task: M6 — bản đồ than chì HD`.

### Mẫu B — Bàn thiết kế (chưa code)
```
Đọc investigate/AGENTS.md. Mình muốn bàn thiết kế: <chủ đề, vd boss The Archivist>.
Chưa code. Đưa 2–3 phương án ngắn gọn + đề xuất, chờ mình chọn rồi ghi vào docs và decision-log (PR nhãn design).
```

### Mẫu C — Phản hồi sau khi chơi thử
```
Đọc investigate/AGENTS.md. Mình vừa chơi thử bản build của task <tên task / PR #số>. Feedback:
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

### Mẫu E — Review PR (của người kia hoặc agent khác)
```
Đọc investigate/AGENTS.md. Review PR #<số> (gh pr view <số>; gh pr diff <số>) so với docs liên quan:
có sai spec, bug, vi phạm quy tắc art/code, hay đổi [CHỐT] mà không có nhãn design không? Chỉ báo cáo, chưa sửa.
```

### Mẫu F — Hết token giữa chừng / agent bị ngắt
```
Đọc investigate/AGENTS.md. Phiên trước bị ngắt giữa chừng khi làm <task>.
Xem branch hiện tại, git status/git diff, PR nháp đang mở và file session mới nhất, đánh giá phần đã làm, rồi làm tiếp.
```

## 3. Giao thức mỗi phiên (agent PHẢI làm, dù user chỉ gõ câu ngắn)
1. **Biết mình là ai & đọc tối thiểu:**
   - `gh api user --jq .login` → `<login>` (dùng trong tên branch và file session).
   - `AGENTS.md` → **2 file mới nhất** trong `investigate/sessions/` (`ls investigate/sessions | tail -2`) → `gh pr list` (người kia đang làm gì) → task trong `09` → **chỉ** các mục docs mà task tham chiếu (vd "03 §2"). Không đọc toàn bộ docs.
2. **Kiểm tra trạng thái:** `git status` + `git fetch --prune origin` (branch đã merge tự bị xoá trên GitHub; branch local có upstream `[gone]` trong `git branch -vv` → xoá bằng `git branch -D <tên>`). Có thay đổi chưa commit từ phiên trước → báo user trước khi làm. Đang ở branch của task khác → hỏi user.
3. **Nhận task (giữ chỗ):**
   - Chọn task chưa `[x]` trong `09` và **không trùng PR đang mở** (`gh pr list --state open`).
   - Tạo branch từ `main` mới nhất: `git switch -c <login>/<slug> origin/main` (vd `hunghuynh118/m6-graphite-map`).
   - Commit rỗng + **mở draft PR** ngay để người kia thấy task đã có người nhận:
     `git commit --allow-empty -m "<task>: start"` → `git push -u origin HEAD` → `gh pr create --draft --title "<task>" --body "<kế hoạch ngắn>"`.
   - Push bị chặn (vd Claude ở auto mode) → nhờ user chạy `! git -C <repo> push -u origin HEAD`, rồi mới tạo PR.
4. **Kế hoạch ngắn** (≤ 10 dòng): làm gì, file nào tạo/sửa, kiểm tra bằng cách nào.
   - Task thuộc loại **Gate** (§4) → **dừng chờ user OK**.
   - Task thường → làm luôn (vẫn in kế hoạch để user theo dõi).
5. **Làm** đúng phạm vi task; thấy việc ngoài phạm vi → ghi vào Backlog trong `09`, không tự làm. Đụng "file nóng" (§8) → nói trong PR.
6. **Tự kiểm tra:** chạy test headless, validator (map/art), chạy game bằng `--input-script`/`--screenshot` nếu task có hình ảnh/chuyển động. **Không bao giờ mở cửa sổ Godot trên màn hình của user:** test luôn `--headless`; chụp ảnh luôn qua `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path <đường dẫn tuyệt đối>/game ...` (lệnh phải BẮT ĐẦU bằng `xvfb-run`, không `cd … &&` phía trước; mẫu ở `game/README.md`). Chưa có `xvfb-run` → nhờ user `! sudo apt install xvfb`, không tự `sudo`, không chụp bằng cửa sổ thật.
7. **Báo cáo** ngắn: đã làm gì, kết quả test (pass/fail thật), user cần thử gì (lệnh chạy cụ thể + phòng nào + phím nào).
8. **Ghi nhớ:**
   - Đánh `[x]` trong `09`.
   - **Tạo file session mới** `investigate/sessions/YYYY-MM-DD-<login>-<slug>.md` (mẫu ở §9). Không sửa file session của phiên khác.
   - Quyết định mới → thêm **1 dòng ở cuối bảng** `decision-log.md`, ID = số lớn nhất trên `origin/main` + 1.
   - `AGENTS.md §3` chỉ sửa khi **trạng thái dự án đổi** (xong milestone/task lớn, đổi hướng) — sửa đúng dòng liên quan, không viết lại cả mục.
9. **Commit + đồng bộ:**
   - `git add` đúng file, message tiếng Anh: `M6: graphite map overlay (D-0xx)`.
   - `git fetch origin && git rebase origin/main`. Nếu ID `D-xxx` của mình trùng với ID vừa merge → **đổi số của mình** sang số kế tiếp (sửa cả chỗ nhắc tới nó trong docs/commit của mình).
   - Chạy lại test + `python3 .github/scripts/check_docs.py`, rồi push (`git push --force-with-lease` sau khi rebase; chỉ trên branch của mình).
   - `gh pr ready` khi xong. **Agent không tự merge** — người merge (§4).

## 4. Human-in-the-loop — các cổng (Gate) cần người
| Gate | Khi nào | Ai duyệt | Người làm gì | Thời gian |
|---|---|---|---|---|
| **G1 Thiết kế** | Cơ chế mới, đổi thứ đã `[CHỐT]`, thêm vùng/boss/ability, story, đổi quy trình | Người mở phiên chọn phương án → PR gắn nhãn **`design`** → **người kia approve** trước khi merge | Chọn phương án / review PR | 5 phút |
| **G2 Cảm giác** | Cuối M1, M2, mỗi boss, mỗi ability mới | Người làm task; người kia chơi thử nếu có thời gian | Chơi thử 5–10 phút, feedback (Mẫu C) | 10–15 phút |
| **G3 Art** | Palette/tileset mỗi vùng mới, design sheet mỗi boss/NPC | Người làm task; contact sheet đính vào PR để người kia xem | Duyệt contact sheet: OK / sửa gì | 5 phút |
| **G4 Milestone** | Cuối mỗi milestone | **Cả 2 người** | Chơi trọn bản build, quyết đi tiếp hay sửa | 30–60 phút |
| **G5 Tiền & bên ngoài** | Tool trả phí, dịch vụ online, publish/release, đổi cài đặt repo (quyền, branch protection, public/private) | **Chủ repo `truong0996`** (+ báo người kia) | Đồng ý / từ chối | 1 phút |

**Merge PR (D-099, E/F):**
- PR thường (code, art, tuning, bug, docs nhỏ): người mở PR **tự squash-merge** khi CI xanh (`gh pr merge <số> --squash`; GitHub tự xoá branch sau khi merge); `main` yêu cầu branch đã cập nhật (`strict`) → bấm "Update branch" hoặc rebase rồi chờ CI lại.
- PR nhãn **`design`** (G1): **phải có approve của người kia** trước khi merge. Đây là quy ước giữa 2 người (GitHub để `required_approving_review_count=0` nên không chặn cứng) — đừng merge khi chưa có approve.
- Quyết định G1 nằm trong PR chưa merge = **ĐỀ XUẤT**; chỉ thành **CHỐT** khi PR được merge.

**Agent tự quyết (không cần hỏi):** chi tiết code, refactor trong phạm vi task, viết test, sửa bug đúng spec, tạo asset nhỏ theo art bible đã duyệt, tuning trong lúc chờ feedback (ghi rõ đã đổi số nào), **push branch của mình + mở/cập nhật PR** sau khi user giao task.

## 5. Nhịp làm việc gợi ý
```
[Người] Mẫu A ─► [Agent] nhận task: branch + draft PR ─► kế hoạch ─► (Gate? chờ OK)
        ─► code + test ─► session file ─► rebase + push ─► PR ready ─► CI xanh
        ─► (nhãn design? người kia approve) ─► người squash-merge
[Cả 2] chơi thử khi tới Gate G2/G4 ─► Mẫu C (feedback) ─► ... ─► milestone xong ─► G4
```
- Hai người làm **song song 2 task khác nhau**, mỗi người 1 branch. Ưu tiên task ít đụng chung file (§8).
- Dùng **review chéo** cho việc quan trọng: người/agent A làm, người/agent B review PR (Mẫu E). Rẻ hơn sửa bug muộn.

## 6. Cách chơi thử
- Mở editor: gõ `godot-editor game/project.godot` → nhấn **F5**.
- Hoặc chạy thẳng: `godot --path game`.
- Thử PR của người kia: `gh pr checkout <số>` rồi chạy như trên.
- Vào thẳng phòng cần thử: `godot --path game -- --room=<room_id> --grant=all`.
- Phím debug (08 §7): F1 hitbox, F2 bất tử, F3 teleport, F4 ability, F9 chỉnh số realtime.

## 7. Mẹo tiết kiệm token
- Mở phiên mới cho mỗi task; đừng kéo dài 1 phiên qua nhiều task.
- Chỉ định task cụ thể + mục docs (vd "theo 03 §3.2") để agent khỏi đọc lan man.
- Feedback cụ thể, có số liệu ("nhảy cao quá, giảm còn ~4 tile") → ít vòng sửa.
- Việc cơ học (viết `.pxt`, test, refactor nhỏ) có thể dùng model rẻ hơn; việc thiết kế/kiến trúc/review dùng model mạnh.

## 8. Làm song song 2 người — tránh conflict
- **PR nhỏ, merge sớm** (≤ 1–2 ngày). Branch sống lâu = conflict lớn. Rebase lên `origin/main` mỗi đầu phiên.
- **File nóng** — một lúc chỉ một người sửa; ghi "đang sửa `<file>`" trong mô tả draft PR, người kia thấy thì tránh hoặc chờ merge:
  - `game/project.godot` (autoload, input map, cài đặt project)
  - `game/data/strings/strings.csv`, `investigate/glossary.md`
  - `game/assets/_src/hd/hd_art.json`, `art-inbox/` (một đợt art = một người)
  - file **binary** (PNG, OGG, WAV, font) và cùng một `.tscn`/`.tres` — git **không merge được**, ai merge sau phải làm lại phần của mình.
- **Không bao giờ conflict:** file session (mỗi phiên một file).
- **`decision-log.md`** có `merge=union` (`.gitattributes`): khi rebase/merge **trên máy**, git giữ cả 2 dòng mới thay vì báo conflict → nếu trùng ID, CI (`check_docs.py`) báo đỏ → đổi số của mình. (Nút merge trên web GitHub không dùng `union` → cứ rebase trên máy.)
- **`09-roadmap-backlog.md`** conflict → sửa tay, giữ `[x]` của cả hai.
- **Test không phụ thuộc máy:** GUT không đọc `user://settings.cfg` của người chạy (dùng `user://gut_settings.cfg`), nên keybind/âm lượng riêng không làm test đỏ.
- **Quy ước chung phải nằm trong `investigate/`**, không chỉ trong memory/cấu hình agent riêng của một người.

## 9. Mẫu file session
Tên: `investigate/sessions/YYYY-MM-DD-<login>-<slug>.md` (vd `2026-12-06-hunghuynh118-graphite-map.md`). Lịch sử trước 2026-12-05 nằm ở `sessions/2026-12-05-archive-session-log.md`.
```markdown
# YYYY-MM-DD — <login> (<agent/model>) — <task>
**Branch/PR:** `<login>/<slug>` · #<số>
**Đã làm:** …
**File đổi:** …
**Kiểm tra:** test nào, pass/fail thật
**Quyết định:** D-xxx (nếu có)
**Việc tiếp theo:** …
**Blocker:** …
```
