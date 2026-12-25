# ⚡ Lab 5: High-Load ML Cybersecurity Pipeline

Load testing of an anomaly detection pipeline (Locust → Redpanda → AI workers → ClickStack): break it, see it, fix it, prove it.

📄 **[Full report](REPORT.md)** · 📊 **[Results CSV](exports/lab5_comparison.csv)** · ▶️ **[Run script](run_all.sh)**

**SLA:** p95 end-to-end ≤ 1000 ms and peak lag ≤ 500 events.

## Results

| Run | Engine | Workers | Peak EPS | Max lag | p95 ms | SLA |
|---|---|---|---|---|---|---|
| `custom_wait40_1` | remote | 4 | 944.1 | 2789 | 12614.14 | ❌ FAIL |
| `custom_wait40_2` | remote | 4 | 926.6 | 2738 | 13083.23 | ❌ FAIL |
| `custom_wait5_1` | remote | 4 | 1014.6 | 380 | 820.66 | ✅ PASS |
| `custom_wait5_2` | remote | 4 | 1001.1 | 584 | 1859.29 | ❌ FAIL |
| `exp0_baseline` | sklearn-single | 1 | 27.4 | 2896 | 45658.1 | ❌ FAIL |
| `exp1_batch` | sklearn-batch | 1 | 208.1 | 30 | 98.25 | ✅ PASS |
| `exp2_treelite` | treelite | 1 | 208.4 | 40 | 90.6 | ✅ PASS |
| `exp3_one_worker` | treelite | 1 | 418.8 | 17389 | 32059.25 | ❌ FAIL |
| `exp4_scaled` | treelite | 4 | 1015.3 | 302 | 246.01 | ✅ PASS |
| `exp5_dynbatch` | remote | 4 | 958.8 | 1916 | 7256.86 | ❌ FAIL |

## Key findings

- Micro-batching turned a failing baseline into a passing run.
- Treelite cut inference time per event from 6.02 to 0.25 ms.
- With a 2 ms lookup per event, scaling from 1 to 4 workers was needed to pass.
- A longer server batching window (40 ms vs 5 ms) made latency about 10 times worse.

## Screenshots

### Offline CPU benchmark

[![Offline CPU benchmark](report_assets/offline_benchmark.png)](report_assets/offline_benchmark.png)

### Model training

[![Model training](report_assets/streamlit_training.png)](report_assets/streamlit_training.png)

### All runs summary

[![All runs summary](report_assets/runs_summary.png)](report_assets/runs_summary.png)

### SOC dashboard: overview

[![SOC dashboard: overview](report_assets/all_runs_dashboard_top.png)](report_assets/all_runs_dashboard_top.png)

### SOC dashboard: workers and ATT&CK

[![SOC dashboard: workers and ATT&CK](report_assets/all_runs_dashboard_bottom.png)](report_assets/all_runs_dashboard_bottom.png)

### Security alert detail

[![Security alert detail](report_assets/alert_detail.png)](report_assets/alert_detail.png)

### Traces for exp5_dynbatch

[![Traces for exp5_dynbatch](report_assets/exp5_span_search.png)](report_assets/exp5_span_search.png)

## How to run

```bash
docker compose up -d
uv sync
uv run lab5-train
bash run_all.sh
```
