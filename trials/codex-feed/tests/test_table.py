import unittest

from feed.table import Report


class Table(unittest.TestCase):
    def test_a_row_shows_item_route_result_and_latency(self):
        report = Report()
        report.add("prompt", "Vlad", "shown", 0.25)
        self.assertIn("| prompt | Vlad | shown | 250 ms |", report.render())

    def test_a_row_without_a_time_leaves_it_empty(self):
        report = Report()
        report.add("prompt", "Vlad", "shown")
        self.assertIn("| prompt | Vlad | shown | - |", report.render())

    def test_a_case_that_raises_is_a_failed_row_and_fails_the_report(self):
        report = Report()
        report.attempt("prompt", "Vlad", lambda: [][0])
        self.assertIn("NOT SHOWN: IndexError", report.render())
        self.assertFalse(report.complete)

    def test_an_attempt_keeps_what_it_observed(self):
        report = Report()
        report.attempt("prompt", "Vlad", lambda: ("shown", 1.5))
        self.assertIn("| shown | 1500 ms |", report.render())
        self.assertTrue(report.complete)


if __name__ == "__main__":
    unittest.main()
