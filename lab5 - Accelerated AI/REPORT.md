# Lab 5: High-Load ML Cybersecurity Testbed

## 1. Environment
- OS: Fedora Linux
- CPU: 14 logical cores (reported by `lab5-train`)

Commands:

```bash
docker compose up -d
uv sync
uv run lab5-train
uv run streamlit run app.py
uv run locust -f src/lab5/locustfile.py --web-host 127.0.0.1
```

The six reference runs and four custom runs were executed headless with `bash run_all.sh`; the results were exported with `uv run lab5-export`.

## 2. Tools warm-up

**Model training:** IsolationForest, 250 trees. Test F1 = 1.0000 (synthetic data), Treelite vs sklearn max difference = 2.98e-09.

![Training](report_assets/streamlit_training.png)

**1.1 Offline benchmark:** `sklearn-single` (batch 1) processes 62.4 events/s; `treelite (1T)` (batch 64) processes 27,045.3 events/s.

![Offline benchmark](report_assets/offline_benchmark.png)

**1.2 Locust:** the guide's `warmup` run (5 and 40 users) was not performed; the smoke test below is reported instead. End-to-end p95 can be higher than HTTP p95 because HTTP latency ends when the broker accepts the event, while end-to-end latency also includes queue wait and worker processing.

**1.3 Highest utilization:** 32 % in the smoke test.

**1.4 One alert** (from run `custom_wait40_2`): host `win-17`, user `user_057`, T1059.001 PowerShell, score 0.0888. Queue wait 3939 ms, end-to-end 4000 ms (late).

![Alert detail](report_assets/alert_detail.png)

**1.5 Queue wait and batch processing time:** not measured from a warm-up trace. For the alert above, queue wait was 3939 ms out of 4000 ms end-to-end.

**1.6 SLA status:** there is no `warmup` run in the CSV. SLA results for all other runs are in sections 3 and 4.

### Preliminary smoke test (not the guide's warm-up)
483 requests, 0 failures, 5 RPS, HTTP median 11 ms, p95 12 ms, p99 13 ms. Dashboard: end-to-end p95 98 ms, busiest worker 32 %, queue depth 1, 0 model alerts.

![Locust statistics](report_assets/locust_stats.png)
![Dashboard, top](report_assets/warmup_dashboard_top.png)
![Dashboard, bottom](report_assets/warmup_dashboard_bottom.png)

## 3. Reference experiments

| run_id | Peak EPS | Max lag | Max util % | p95 E2E ms | mean inference ms | Recall % | SLA |
|---|---|---|---|---|---|---|---|
| exp0_baseline | 27.4 | 2896 | 98.9 | 45658.1 | 52.73 | 98.6 | FAIL |
| exp1_batch | 208.1 | 30 | 19.4 | 98.25 | 6.02 | 99.7 | PASS |
| exp2_treelite | 208.4 | 40 | 4.6 | 90.6 | 0.25 | 99.1 | PASS |
| exp3_one_worker | 418.8 | 17389 | 97.0 | 32059.25 | 0.14 | 99.6 | FAIL |
| exp4_scaled | 1015.3 | 302 | 59.8 | 246.01 | 0.21 | 99.4 | PASS |
| exp5_dynbatch | 958.8 | 1916 | 85.1 | 7256.86 | 2.23 | 99.4 | FAIL |

- **exp0 (baseline):** one event per model call. Only 1611 of 4250 produced events were scored, lag reached 2896 and p95 was 45.7 s.
- **exp1 (micro-batching):** batch 64 cut inference per event from 52.73 to 6.02 ms; lag fell to 30 and the SLA passed.
- **exp2 (Treelite):** inference fell to 0.25 ms. Latency stayed similar, but peak utilization dropped from 19.4 % to 4.6 %, so the gain is spare capacity.
- **exp3 (one worker, 2 ms lookup):** the worker saturated (97 %) at about 419 EPS; lag reached 17389.
- **exp4 (4 workers):** peak 1015 EPS, lag 302, p95 246 ms: the SLA passed.
- **exp5 (model server):** inference rose to 2.23 ms, lag to 1916 and p95 to 7.3 s: the SLA failed.

![Run summary](report_assets/runs_summary.png)

Dashboard covering all runs (not filtered to one run):

![All runs, top](report_assets/all_runs_dashboard_top.png)
![All runs, bottom](report_assets/all_runs_dashboard_bottom.png)

Not captured: a dashboard filtered to `exp0_baseline` and the 3-service trace waterfall. The span search for `exp5_dynbatch` is shown below.

![exp5 span search](report_assets/exp5_span_search.png)

## 4. Own experiment

**Question:** How does Max Wait Ms (5 vs 40) affect the shared model server?

**Hypothesis (with a reason):** A 40 ms window lets the server merge more requests, so batches get larger, but each request may wait longer, which raises latency.

**Load:** attack_surge, secops.raw.4p, produce batch 5, remote engine, batch size 16, 4 workers, enrich 2 ms, Max Batch Size 64. Two runs per setting.

| run_id | avg_dynamic_batch_rows | server batches | mean_inference_ms | mean queue wait ms | p95 E2E ms | Max lag | SLA |
|---|---|---|---|---|---|---|---|
| custom_wait5_1 | 22.4 | 1485 | 1.59 | 217.77 | 820.66 | 380 | PASS |
| custom_wait5_2 | 19.7 | 1689 | 1.68 | 347.01 | 1859.29 | 584 | FAIL |
| custom_wait40_1 | 45.0 | 741 | 3.31 | 2105.39 | 12614.14 | 2789 | FAIL |
| custom_wait40_2 | 44.6 | 747 | 3.61 | 2170.59 | 13083.23 | 2738 | FAIL |

**Conclusion: confirmed.** Going from 5 to 40 ms made server batches about 2.1 times larger (21 to 45 rows on average), but mean inference time also rose about 2.1 times, mean p95 went from 1.3 s to 12.8 s and lag from about 480 to 2760. Likely reason: each worker waits for the server's answer, and 4 workers with batch size 16 give at most 64 rows, so the server often waits for the window to expire. Workers then consume more slowly and the queue grows. The 5 ms runs disagree on the SLA (one PASS, one FAIL), so that setting is at the edge of the limit.

Not captured: a dashboard filtered to a single custom run. The measurements above come from `exports/lab5_comparison.csv`.

## 5. Analysis questions

**1. Async blind spot.** The producer gets a success response once the broker stores the event, so HTTP can look healthy while the consumer falls behind. In `exp0_baseline` 4250 events were produced but only 1611 scored, peak lag was 2896 and p95 E2E was 45.7 s. Recall (98.6 %) covers only scored events; the rest got no verdict. The Locust HTTP statistics for this run were not saved.

**2. Little's Law.** Mean queue delay = average lag / average scored EPS. The `warmup` run was not performed, so as a rough check on the smoke test: queue depth was at most 1 event at about 5 EPS (302 events per minute), giving at most about 0.2 s. Peak lag divided by average throughput mixes different moments of a burst, and a mean-based estimate says nothing about the tail (p95).

**3. Batching vs compilation.** `mean_inference_ms`: exp0 52.73, exp1 6.02, exp2 0.25. Batching saved more time (46.7 ms, 8.8x); compilation gave the larger ratio (24x, 5.8 ms). Offline at batch 64 it is about 0.26 ms per event for sklearn and 0.034 ms for treelite 1T.

**4. Amdahl's Law.** Offline `treelite (auto)`, batch 64: preprocessing 0.24 ms, inference 0.92 ms. Preprocessing is 0.24 / 1.16 = 20.7 %, so with zero inference time the batch would be at most 4.8x faster. In `exp3_one_worker` the bottleneck is the lookup: 2.02 ms per event, against 0.14 ms inference and 0.01 ms preprocessing. A faster model would give at most about 2.17 / 2.03 = 1.07x.

**5. Model server.** `mean_inference_ms` went from 0.21 (Stage 4) to 2.23 (Stage 5) because of the HTTP call and the batching wait; p95 went from 246 ms to 7257 ms. A separate server pays off when the model is large or expensive, needs a GPU, or must be shared and updated in one place.

**6. Partitions and threads.** `secops.raw.1p` has one partition, and within a consumer group a partition goes to one consumer, so 3 of 4 workers would be idle. `--threads 1` avoids CPU oversubscription when several worker processes run together.

**7. Your experiment.** The surprise was that larger server batches made the system much slower: 40 ms roughly doubled the batch size but raised p95 about tenfold. With 10x more traffic I would first add partitions and workers (4 partitions limit the group to 4 active consumers) and make the threat-intelligence lookup concurrent or cached.
