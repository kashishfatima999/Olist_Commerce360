"""Phase 3 EXPLAIN ANALYZE before/after indexing benchmark (owner: M1 - Kashish Fatima).

Runs 5 representative Phase 3 analytical queries against project_dw:
  1. Drops any non-PK/UQ secondary indexes (ensuring a clean unindexed baseline).
  2. Executes EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) for each query (BEFORE).
  3. Applies 05_Analytics/indexing/01_create_indexes.sql (CREATE INDEX + ANALYZE).
  4. Executes EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) for each query (AFTER).
  5. Writes measured results to explain_benchmark_results.json and .md.

Usage (from repository root):
    python 05_Analytics/indexing/run_explain_benchmark.py
"""
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "03_ETL"))
import psycopg  # noqa: E402
import etl_config as cfg  # noqa: E402

IDX_DIR = Path(__file__).resolve().parent
INDEX_SQL = IDX_DIR / "01_create_indexes.sql"

QUERIES = [
    (
        "Q1_product_sales_lookup",
        "Single-product sales & freight breakdown (fact_order_items + dim_product + dim_date)",
        """
        SELECT
            d.year_month,
            COUNT(*) AS units_sold,
            SUM(foi.item_price) AS revenue,
            SUM(foi.freight_value) AS freight
        FROM project_dw.fact_order_items foi
        JOIN project_dw.dim_date d ON d.date_key = foi.order_purchase_date_key
        WHERE foi.product_key = 500
        GROUP BY d.year_month
        ORDER BY d.year_month
        """,
    ),
    (
        "Q2_customer_order_history",
        "Customer lifetime order & review history (fact_orders + dim_order_status + dim_date)",
        """
        SELECT
            fo.order_id,
            d.full_date AS purchase_date,
            os.order_status_name,
            fo.order_item_value,
            fo.delivery_delay_days,
            fo.avg_review_score
        FROM project_dw.fact_orders fo
        JOIN project_dw.dim_date d ON d.date_key = fo.order_purchase_date_key
        JOIN project_dw.dim_order_status os ON os.order_status_key = fo.order_status_key
        WHERE fo.customer_key BETWEEN 100 AND 150
        ORDER BY d.full_date
        """,
    ),
    (
        "Q3_late_deliveries_date_range",
        "Late deliveries in Black Friday week 2017-11-20..2017-11-30 (fact_orders + dim_customer)",
        """
        SELECT
            dc.customer_region,
            dc.customer_state,
            COUNT(*) AS late_orders,
            ROUND(AVG(fo.delivery_delay_days), 2) AS avg_delay_days,
            ROUND(AVG(fo.avg_review_score), 2) AS avg_review_score
        FROM project_dw.fact_orders fo
        JOIN project_dw.dim_customer dc ON dc.customer_key = fo.customer_key
        WHERE fo.order_purchase_date_key BETWEEN 20171120 AND 20171130
          AND fo.is_delivered = 1
          AND fo.is_late = 1
        GROUP BY dc.customer_region, dc.customer_state
        ORDER BY late_orders DESC
        """,
    ),
    (
        "Q4_seller_date_range_items",
        "Seller revenue & freight for top seller in Q1 2018 (fact_order_items + dim_seller)",
        """
        SELECT
            ds.seller_state,
            foi.seller_key,
            COUNT(*) AS items_sold,
            SUM(foi.item_price) AS item_revenue,
            SUM(foi.freight_value) AS freight_revenue
        FROM project_dw.fact_order_items foi
        JOIN project_dw.dim_seller ds ON ds.seller_key = foi.seller_key
        WHERE foi.seller_key IN (10, 25, 50, 75, 100)
          AND foi.order_purchase_date_key BETWEEN 20180101 AND 20180331
        GROUP BY ds.seller_state, foi.seller_key
        ORDER BY item_revenue DESC
        """,
    ),
    (
        "Q5_voucher_payments_window",
        "Voucher payments in Q2 2018 (fact_payments + dim_payment_type + dim_date)",
        """
        SELECT
            d.year_month,
            pt.payment_type_name,
            COUNT(*) AS payment_count,
            SUM(fp.payment_value) AS total_paid
        FROM project_dw.fact_payments fp
        JOIN project_dw.dim_payment_type pt ON pt.payment_type_key = fp.payment_type_key
        JOIN project_dw.dim_date d ON d.date_key = fp.order_purchase_date_key
        WHERE pt.payment_type_code = 'voucher'
          AND fp.order_purchase_date_key BETWEEN 20180401 AND 20180630
        GROUP BY d.year_month, pt.payment_type_name
        ORDER BY d.year_month
        """,
    ),
]


def drop_secondary_indexes(conn):
    rows = conn.execute(
        """
        SELECT indexname
        FROM pg_indexes
        WHERE schemaname = 'project_dw'
          AND indexname NOT LIKE 'pk_%'
          AND indexname NOT LIKE 'uq_%'
        """
    ).fetchall()
    for (idx_name,) in rows:
        conn.execute(f"DROP INDEX IF EXISTS project_dw.{idx_name}")
    for tbl in (
        "dim_date", "dim_customer", "dim_product", "dim_seller",
        "dim_payment_type", "dim_order_status",
        "fact_order_items", "fact_orders", "fact_payments", "fact_reviews",
    ):
        conn.execute(f"ANALYZE project_dw.{tbl}")
    return [r[0] for r in rows]


def extract_node_types(node, found=None):
    if found is None:
        found = set()
    nt = node.get("Node Type")
    if nt:
        found.add(nt)
    for child in node.get("Plans", []):
        extract_node_types(child, found)
    return sorted(found)


def run_explain(conn, sql):
    # Warm cache once so before/after reflects index/plan difference rather than cold disk
    conn.execute(sql).fetchall()
    plan_json = conn.execute(f"EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) {sql}").fetchone()[0]
    root = plan_json[0]
    plan = root["Plan"]
    return {
        "execution_time_ms": round(root["Execution Time"], 3),
        "planning_time_ms": round(root["Planning Time"], 3),
        "total_cost": round(plan["Total Cost"], 2),
        "startup_cost": round(plan["Startup Cost"], 2),
        "actual_rows": plan["Actual Rows"],
        "shared_hit_blocks": plan.get("Shared Hit Blocks", 0),
        "shared_read_blocks": plan.get("Shared Read Blocks", 0),
        "node_types": extract_node_types(plan),
    }


def main():
    with psycopg.connect(cfg.conninfo(), autocommit=True) as conn:
        dropped = drop_secondary_indexes(conn)
        print(f"Baseline reset: dropped {len(dropped)} secondary index(es).")

        before = {}
        for qid, desc, sql in QUERIES:
            res = run_explain(conn, sql)
            before[qid] = {"description": desc, **res}
            print(f"[BEFORE] {qid:30s} time={res['execution_time_ms']:8.3f} ms  cost={res['total_cost']:10.2f}")

        print("\nApplying 01_create_indexes.sql ...")
        conn.execute(INDEX_SQL.read_text(encoding="utf-8"))

        idx_count = conn.execute(
            """
            SELECT COUNT(*)
            FROM pg_indexes
            WHERE schemaname = 'project_dw'
              AND indexname NOT LIKE 'pk_%'
              AND indexname NOT LIKE 'uq_%'
            """
        ).fetchone()[0]
        print(f"Created {idx_count} secondary index(es).\n")

        after = {}
        comparisons = []
        for qid, desc, sql in QUERIES:
            res = run_explain(conn, sql)
            after[qid] = {"description": desc, **res}
            b = before[qid]
            time_diff_pct = round(((b["execution_time_ms"] - res["execution_time_ms"]) / b["execution_time_ms"]) * 100, 2) if b["execution_time_ms"] > 0 else 0.0
            cost_diff_pct = round(((b["total_cost"] - res["total_cost"]) / b["total_cost"]) * 100, 2) if b["total_cost"] > 0 else 0.0
            comparisons.append({
                "query_id": qid,
                "description": desc,
                "before_time_ms": b["execution_time_ms"],
                "after_time_ms": res["execution_time_ms"],
                "time_reduction_pct": time_diff_pct,
                "before_cost": b["total_cost"],
                "after_cost": res["total_cost"],
                "cost_reduction_pct": cost_diff_pct,
                "before_nodes": b["node_types"],
                "after_nodes": res["node_types"],
                "before_buffers_hit": b["shared_hit_blocks"],
                "after_buffers_hit": res["shared_hit_blocks"],
            })
            print(f"[AFTER ] {qid:30s} time={res['execution_time_ms']:8.3f} ms ({time_diff_pct:+.1f}%)  cost={res['total_cost']:10.2f} ({cost_diff_pct:+.1f}%)")

        server = conn.execute("SHOW server_version").fetchone()[0]

    out = {
        "generated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "server": f"PostgreSQL {server}",
        "database": cfg.DB_NAME,
        "secondary_indexes_created": idx_count,
        "comparisons": comparisons,
        "before": before,
        "after": after,
    }
    (IDX_DIR / "explain_benchmark_results.json").write_text(json.dumps(out, indent=2), encoding="utf-8")

    lines = [
        "# Phase 3 EXPLAIN ANALYZE Before/After Benchmark",
        "",
        f"Generated: {out['generated_at']} | Server: {out['server']} | Database: `{out['database']}` | Secondary indexes: {idx_count}",
        "",
        "| Query | Before Time (ms) | After Time (ms) | Time Change | Before Cost | After Cost | Cost Change |",
        "|---|---:|---:|---:|---:|---:|---:|",
    ]
    for c in comparisons:
        lines.append(
            f"| `{c['query_id']}` | {c['before_time_ms']:.3f} | {c['after_time_ms']:.3f} | "
            f"{c['time_reduction_pct']:+.2f}% | {c['before_cost']:.2f} | {c['after_cost']:.2f} | "
            f"{c['cost_reduction_pct']:+.2f}% |"
        )
    (IDX_DIR / "explain_benchmark_results.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\nWrote explain_benchmark_results.json and explain_benchmark_results.md")


if __name__ == "__main__":
    main()
