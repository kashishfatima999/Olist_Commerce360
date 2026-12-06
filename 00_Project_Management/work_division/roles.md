# Roles and Responsibilities Across Phases

The leads are not the only people who do the work in their area. Each lead is accountable for their area and reviews it. All members must be able to explain the whole model.

## M1: Warehouse and integration lead (Kashish Fatima)
- **Phase 1:** reviews the data profiling, grain definitions, schema diagram, and data dictionary. Checks that every primary key, foreign key, and grain matches the actual data.
- **Phase 2 (one third, DEC-029):**
  - Database and schemas
  - Staging DDL and CSV loader with reconciliation
  - Warehouse DDL (keys and constraints)
  - Pipeline runner, logging and verification
  - Phase 2 CI
  - Reviews M2
- **Phase 3 (one third, DEC-038):**
  - Reporting views (`project_reporting.vw_monthly_sales`, `vw_customer_analysis`, `vw_product_performance`)
  - Query optimization: `EXPLAIN ANALYZE` before/after comparison + `CREATE INDEX` scripts
  - Indexing Report PDF (`01_Project_Documentation/phase3/P3_04_Indexing_Report.pdf`)
  - Phase 3 verification tests
  - Reviews M2 (Aliyah)

## M2: Business analysis and modeling lead (Khadija Faiz — Phases 1–2; Aliyah Rasheed — Phase 3, DEC-038)
- **Phase 1 (main load):** reviews the proposal, BRD, and fact/dimension identification. Owns the decision log for design decisions.
- **Phase 2 (one third, DEC-029):**
  - Cleaning `stg_*` -> `cln_*` (TR-01 to TR-15)
  - Dimension loads with surrogate keys and unknown members
  - Data Cleaning Report PDF
  - Reviews M3
- **Phase 3 (one third, DEC-038 — Aliyah Rasheed):**
  - Analytical SQL queries (`SUM`, `AVG`, `COUNT`, MoM growth, `BQ-01`–`BQ-13`)
  - OLAP queries (`ROLLUP` Region -> Category -> Product; `CUBE` Region x Channel)
  - Business Insights Report PDF (including Decision Page narrative for Power BI)
  - Final Presentation PPT compilation (once Khadija completes Power BI; all members contribute slides)
  - Reviews M3 (Khadija)

## M3: Analytics and BI lead (Aliyah Rasheed — Phases 1–2; Khadija Faiz — Phase 3, DEC-038)
- **Phase 1:** reviews the business questions and their mapping, and checks every question can be answered in SQL or Power BI. Runs the final consistency check.
- **Phase 2 (one third, DEC-029):**
  - Fact loads (business-key -> surrogate-key lookups)
  - Quality checks (completeness, accuracy, integrity)
  - Data Quality Report PDF
  - Reviews M1
- **Phase 3 (one third, DEC-038 — Khadija Faiz):**
  - Power BI model only (connect to `project_dw` / `project_reporting`, relationships and DAX measures)
  - 3-page Power BI Dashboard (`.pbix`: Executive Overview, Detailed Analysis, Decision Page)
  - Dashboard Screenshots PDF (`P3_05_Dashboard_Screenshots.pdf`)
  - Reviews M1 (Kashish)
  - Final presentation (all members present)
