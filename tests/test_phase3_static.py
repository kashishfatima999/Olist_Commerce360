"""Phase 3 (M1) static tests - no database required."""
import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
VIEWS_SQL = (ROOT / "05_Analytics" / "views" / "01_reporting_views.sql").read_text(encoding="utf-8")
INDEX_SQL = (ROOT / "05_Analytics" / "indexing" / "01_create_indexes.sql").read_text(encoding="utf-8")
BENCH_JSON = ROOT / "05_Analytics" / "indexing" / "explain_benchmark_results.json"
REPORT_PDF = ROOT / "01_Project_Documentation" / "phase3" / "P3_04_Indexing_Report.pdf"


class TestPhase3Deliverables(unittest.TestCase):
    def test_required_reporting_views_present(self):
        for view in ("vw_monthly_sales", "vw_customer_analysis", "vw_product_performance"):
            self.assertRegex(
                VIEWS_SQL,
                rf"CREATE\s+OR\s+REPLACE\s+VIEW\s+project_reporting\.{view}\b",
                f"Missing reporting view {view}",
            )

    def test_indexes_defined_idempotently(self):
        indexes = re.findall(r"CREATE\s+INDEX\s+IF\s+NOT\s+EXISTS\s+(\w+)\s+ON\s+project_dw\.(\w+)", INDEX_SQL)
        self.assertGreaterEqual(len(indexes), 10)
        tables = {t for _, t in indexes}
        for fact in ("fact_order_items", "fact_orders", "fact_payments", "fact_reviews"):
            self.assertIn(fact, tables, f"No secondary index on {fact}")

    def test_benchmark_results_and_pdf_exist(self):
        self.assertTrue(BENCH_JSON.exists(), "explain_benchmark_results.json missing")
        data = json.loads(BENCH_JSON.read_text(encoding="utf-8"))
        self.assertGreaterEqual(len(data["comparisons"]), 5)
        self.assertGreaterEqual(data["secondary_indexes_created"], 10)
        self.assertTrue(REPORT_PDF.exists(), "P3_04_Indexing_Report.pdf missing")
        self.assertGreater(REPORT_PDF.stat().st_size, 2000)


if __name__ == "__main__":
    unittest.main()
