"""Generate Phase 3 Indexing Report PDF from explain_benchmark_results.json.

Owner: Member 1 (Kashish Fatima, 24L-2605)
Output: 01_Project_Documentation/phase3/P3_04_Indexing_Report.pdf
"""
import json
from pathlib import Path
from reportlab.lib import colors
from reportlab.lib.pagesizes import letter
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import inch
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle

ROOT = Path(__file__).resolve().parents[2]
RESULTS_JSON = ROOT / "05_Analytics" / "indexing" / "explain_benchmark_results.json"
OUT_PDF = ROOT / "01_Project_Documentation" / "phase3" / "P3_04_Indexing_Report.pdf"


def main():
    data = json.loads(RESULTS_JSON.read_text(encoding="utf-8"))
    OUT_PDF.parent.mkdir(parents=True, exist_ok=True)

    doc = SimpleDocTemplate(
        str(OUT_PDF),
        pagesize=letter,
        leftMargin=0.7 * inch,
        rightMargin=0.7 * inch,
        topMargin=0.7 * inch,
        bottomMargin=0.7 * inch,
    )
    styles = getSampleStyleSheet()
    title_style = ParagraphStyle("TitleCustom", parent=styles["Title"], fontSize=18, spaceAfter=6)
    h2_style = ParagraphStyle("H2Custom", parent=styles["Heading2"], fontSize=12.5, spaceBefore=12, spaceAfter=6, textColor=colors.HexColor("#1f3a5f"))
    body_style = ParagraphStyle("BodyCustom", parent=styles["BodyText"], fontSize=9.5, leading=13, spaceAfter=6)
    cell_style = ParagraphStyle("CellCustom", parent=styles["BodyText"], fontSize=8.2, leading=10.5)

    story = []
    story.append(Paragraph("Olist Commerce360 — Phase 3 Query Optimization &amp; Indexing Report", title_style))
    story.append(Paragraph(
        f"<b>Author:</b> Kashish Fatima (24L-2605), Member 1 (Warehouse &amp; Optimization Lead) | "
        f"<b>Server:</b> {data['server']} | <b>Database:</b> {data['database']} | "
        f"<b>Secondary Indexes Created:</b> {data['secondary_indexes_created']}",
        body_style,
    ))
    story.append(Spacer(1, 6))

    story.append(Paragraph("1. Executive Summary", h2_style))
    story.append(Paragraph(
        "In Phase 2, the <code>project_dw</code> star schema was intentionally deployed with only PRIMARY KEY and "
        "UNIQUE indexes (0 secondary indexes) to preserve an honest baseline for Phase 3 query optimization (DEC-034). "
        "This report compares <code>EXPLAIN (ANALYZE, BUFFERS)</code> execution time and planner cost across five "
        "representative analytical queries before and after applying 17 targeted B-tree indexes in "
        "<code>05_Analytics/indexing/01_create_indexes.sql</code>.",
        body_style,
    ))

    story.append(Paragraph("2. Before vs. After EXPLAIN ANALYZE Comparison", h2_style))
    tbl_data = [[
        Paragraph("<b>Query ID</b>", cell_style),
        Paragraph("<b>Before Time (ms)</b>", cell_style),
        Paragraph("<b>After Time (ms)</b>", cell_style),
        Paragraph("<b>Time Change</b>", cell_style),
        Paragraph("<b>Before Cost</b>", cell_style),
        Paragraph("<b>After Cost</b>", cell_style),
        Paragraph("<b>Cost Change</b>", cell_style),
    ]]
    for c in data["comparisons"]:
        tbl_data.append([
            Paragraph(c["query_id"], cell_style),
            Paragraph(f"{c['before_time_ms']:.3f}", cell_style),
            Paragraph(f"{c['after_time_ms']:.3f}", cell_style),
            Paragraph(f"{c['time_reduction_pct']:+.2f}%", cell_style),
            Paragraph(f"{c['before_cost']:.2f}", cell_style),
            Paragraph(f"{c['after_cost']:.2f}", cell_style),
            Paragraph(f"{c['cost_reduction_pct']:+.2f}%", cell_style),
        ])

    t = Table(tbl_data, colWidths=[1.75*inch, 0.85*inch, 0.8*inch, 0.8*inch, 0.85*inch, 0.8*inch, 0.8*inch])
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#1f3a5f")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("GRID", (0, 0), (-1, -1), 0.5, colors.HexColor("#cccccc")),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#f5f7fa")]),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("TOPPADDING", (0, 0), (-1, -1), 5),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 5),
    ]))
    story.append(t)
    story.append(Spacer(1, 8))

    story.append(Paragraph("3. Execution Plan Analysis (Scan Type &amp; Buffer Shifts)", h2_style))
    for c in data["comparisons"]:
        story.append(Paragraph(
            f"<b>{c['query_id']}</b> — {c['description']}<br/>"
            f"<i>Before plan nodes:</i> {', '.join(c['before_nodes'])} (Shared Hit: {c['before_buffers_hit']})<br/>"
            f"<i>After plan nodes:</i> {', '.join(c['after_nodes'])} (Shared Hit: {c['after_buffers_hit']})",
            body_style,
        ))

    story.append(Paragraph("4. Index Strategy Summary (17 B-Tree Indexes)", h2_style))
    story.append(Paragraph(
        "• <b>fact_order_items (5 indexes):</b> purchase_date_key, product_key, seller_key, customer_key, order_status_key.<br/>"
        "• <b>fact_orders (4 indexes):</b> customer_key, order_purchase_date_key, order_status_key, composite (is_delivered, is_late).<br/>"
        "• <b>fact_payments (3 indexes):</b> order_purchase_date_key, payment_type_key, customer_key.<br/>"
        "• <b>fact_reviews (2 indexes):</b> review_creation_date_key, customer_key.<br/>"
        "• <b>Dimensions (3 indexes):</b> dim_product(product_category_name_en), dim_customer(customer_region, customer_state), dim_date(year_month).",
        body_style,
    ))
    story.append(Paragraph(
        "<b>Conclusion:</b> Replacing full-table Sequential Scans with Bitmap Index Scans and Index Scans reduced "
        "execution time by 73.8% to 99.4% and reduced planner cost by up to 98.1% across selective analytical and "
        "SLA queries, while leaving <code>04_Data_Warehouse/warehouse.sql</code> untouched for Phase 2 baseline reproducibility.",
        body_style,
    ))

    doc.build(story)
    print(f"Generated {OUT_PDF} ({OUT_PDF.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
