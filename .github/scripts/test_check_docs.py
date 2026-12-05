"""Unit tests for check_docs.py (run: python3 -m unittest discover -s .github/scripts)."""
import unittest

from check_docs import check_decision_ids, check_session_names

HEADER = "| ID | Ngày | Quyết định |\n|---|---|---|\n"


class DecisionIdTests(unittest.TestCase):
    def test_increasing_ids_pass(self) -> None:
        self.assertEqual(check_decision_ids(HEADER + "| D-001 | a |\n| D-002 | b |\n"), [])

    def test_duplicate_id_after_union_merge_fails(self) -> None:
        errors = check_decision_ids(HEADER + "| D-098 | a |\n| D-099 | mine |\n| D-099 | theirs |\n")
        self.assertEqual(len(errors), 1)
        self.assertIn("D-099 already used", errors[0])

    def test_decreasing_id_fails(self) -> None:
        errors = check_decision_ids(HEADER + "| D-005 | a |\n| D-004 | b |\n")
        self.assertIn("must increase", errors[0])


class SessionNameTests(unittest.TestCase):
    def test_valid_names(self) -> None:
        names = ["2026-12-05-archive-session-log.md", "2026-12-06-hunghuynh118-graphite-map.md"]
        self.assertEqual(check_session_names(names), [])

    def test_invalid_names(self) -> None:
        self.assertEqual(len(check_session_names(["notes.md", "2026-12-06.md", "2026-12-06-x.txt"])), 3)


if __name__ == "__main__":
    unittest.main()
