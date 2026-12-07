# OLAP Queries (`05_Analytics/olap/`)

Owner: Member 2 (Aliyah Rasheed, 24L-2544)

## Contents
- `01_olap_rollup_cube.sql`: Multi-dimensional OLAP aggregation queries using `ROLLUP`, `CUBE`, and `GROUPING SETS` over `project_dw`.

## Query Summary
| Query | Operator | Dimensions | Purpose |
|---|---|---|---|
| 1 | `ROLLUP` | Region -> Category -> Product | Hierarchical sales and freight rollups across geography and product catalog |
| 2 | `ROLLUP` | Year -> Quarter -> Month | Temporal rollup of order volume, revenue, and AOV |
| 3 | `CUBE` | Customer Region x Payment Channel | Cross-tabulation of transaction volume, value, and average installments |
| 4 | `CUBE` | Customer Region x Weight Band | Cross-tabulation of freight-to-price ratio across shipping weights and regions |
| 5 | `GROUPING SETS` | Region / Order Status / Total | Executive multi-slice summary of orders, delivery days, and satisfaction |
