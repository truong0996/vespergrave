# 2026-12-05 — truong0996 (Claude Code `claude-opus-5-5`) — Quy trình cho 2 người (D-099)
**Branch/PR:** `truong0996/workflow-2p` (PM tự merge, không chờ approve: PR dựng quy trình ban đầu, trước khi quy tắc nhãn `design` có hiệu lực)
**Đã làm:**
- `WORKFLOW.md` viết lại cho 2 người: branch + draft PR giữ task, rebase/đổi số D-ID, ai duyệt Gate nào, quy tắc merge (§4), file nóng & conflict (§8), mẫu file session (§9).
- `AGENTS.md`: quy tắc branch/PR/session file/commit; §3 rút gọn còn vài dòng; bỏ đường dẫn `F:\…`.
- `session-log.md` → `sessions/2026-12-05-archive-session-log.md`; từ nay mỗi phiên 1 file.
- `.gitattributes`: `decision-log.md merge=union`. CI: `.github/scripts/check_docs.py` (+ unittest) chặn trùng D-ID, sai tên file session.
- GUT không đọc `user://settings.cfg` của máy (`SettingsConfig.is_test_run()` → `user://gut_settings.cfg`); test mới trong `test_settings_and_menus.gd`.
- `.github/pull_request_template.md`, nhãn `design`, Branch Protection `strict=true`.
- Cập nhật trỏ tới session-log trong `README.md` (gốc + investigate), `investigate/CLAUDE.md`, `GEMINI.md`, `AGENTS.md`/`CLAUDE.md`/`GEMINI.md` gốc, `09`.
**Kiểm tra:** GUT 361/361 pass trên máy có `settings.cfg` cũ (trước: 359/360); `check_docs.py` + 5 unittest pass.
**Quyết định:** D-099.
**Việc tiếp theo:** `hunghuynh118` (đã accept collaborator) đọc `WORKFLOW.md` §3/§4/§8 trước phiên đầu tiên. Sau đó làm tiếp M6 (bản đồ than chì HD, G3 art HD).
**Blocker:** không.
