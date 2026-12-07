# Phase 3: OLAP Analytics, Performance Optimization & BI Dashboard

**Source:** `docs/project_deliverables/DWBI Lab Phase 3.pdf`.

**Marks (30% of total project):**

| Criterion | Marks |
|---|---:|
| Analytical SQL | 10 |
| OLAP Implementation | 5 |
| Dashboard | 10 |
| Business Insights | 5 |
| **Total** | **30** |

## 1. Work Division (Equal Effort & Time — DEC-038)

To keep workload balanced (~8–10 hours per member), the Power BI `.pbix` build is isolated to one member without extra SQL or report-writing tasks:

| | **M1: Kashish Fatima** (24L-2605) | **M2: Aliyah Rasheed** (24L-2544) | **M3: Khadija Faiz** (24L-2554) |
|---|---|---|---|
| **Workstream** | Reporting Views, Query Optimization & Indexing | Analytical SQL, OLAP, Business Insights & Final Deck | Power BI Dashboard (`.pbix`) & Screenshots |
| **Deliverables** | `05_Analytics/views/01_reporting_views.sql`; `05_Analytics/indexing/` (`EXPLAIN ANALYZE` before/after + `CREATE INDEX`); `P3_04_Indexing_Report.pdf`; Phase 3 tests | `05_Analytics/analytical_sql/`; `05_Analytics/olap/` (`ROLLUP` & `CUBE`); `P3_06_Business_Insights_Report.pdf`; Final PPT (after M3 finishes Power BI) | `06_Dashboard/Olist_Commerce360.pbix` (3 pages: Executive Overview, Detailed Analysis, Decision Page); `P3_05_Dashboard_Screenshots.pdf` |
| **Reviews** | M2's work | M3's work | M1's work |

## 2. Official Deliverable Checklist

| Deliverable (Phase 3 PDF) | Location | Owner | Status |
|---|---|---|---|
| Reporting Views (SQL) | `05_Analytics/views/01_reporting_views.sql` (`vw_monthly_sales`, `vw_customer_analysis`, `vw_product_performance`) | M1 | Done |
| Query Optimization (`EXPLAIN ANALYZE` + `CREATE INDEX`) | `05_Analytics/indexing/` | M1 | Done |
| Indexing Report (PDF) | `01_Project_Documentation/phase3/P3_04_Indexing_Report.pdf` | M1 | Done |
| Analytical SQL Queries (SQL) | `05_Analytics/analytical_sql/01_analytical_queries.sql` | M2 | Done |
| OLAP Queries (`ROLLUP`, `CUBE`) (SQL) | `05_Analytics/olap/01_olap_rollup_cube.sql` | M2 | Done |
| Business Insights Report (PDF) | `01_Project_Documentation/phase3/P3_06_Business_Insights_Report.pdf` | M2 | Done |
| Power BI Dashboard (PBIX) | `06_Dashboard/Olist_Commerce360.pbix` | M3 | Todo |
| Dashboard Screenshots (PDF) | `01_Project_Documentation/phase3/P3_05_Dashboard_Screenshots.pdf` | M3 | Todo |
| Final Presentation (PPT) | `06_Dashboard/Olist_Commerce360_Final_Presentation.pptx` | M2 *(compiled after M3, all contribute)* | Todo |

## 3. Contract for M2 & M3

- **Reporting views** in schema `project_reporting`:
  - `project_reporting.vw_monthly_sales`: monthly revenue, freight, gross value, order count, average order value (AOV), MoM revenue growth %.
  - `project_reporting.vw_customer_analysis`: customer segmentation (region, state, repeat vs. one-time, order frequency, lifetime spend, delivery & review metrics).
  - `project_reporting.vw_product_performance`: category (EN/PT), weight band, units sold, item revenue, freight revenue, freight-to-price ratio, revenue share %.
- **Indexes:** Applied by `05_Analytics/indexing/01_create_indexes.sql` on `project_dw` without modifying `04_Data_Warehouse/warehouse.sql` (preserving Phase 2 baseline checks).
