#!/usr/bin/env bash
# Run from the lab folder, after: docker compose up -d  and  uv run lab5-train
# Close any running Locust first.
set -u

run() {
  local id="$1"; shift
  echo "===== $id ====="
  uv run locust -f src/lab5/locustfile.py --headless --run-id "$id" --threads 1 "$@"
  sleep 10
}

A="--shape burst --target-topic secops.raw.1p --produce-batch 1 --workers 1 --enrich-ms 0"
run exp0_baseline $A --engine sklearn-single --batch-size 1
run exp1_batch    $A --engine sklearn-batch  --batch-size 64
run exp2_treelite $A --engine treelite       --batch-size 64

B="--shape attack_surge --target-topic secops.raw.4p --produce-batch 5 --batch-size 16 --enrich-ms 2"
run exp3_one_worker $B --engine treelite --workers 1
run exp4_scaled     $B --engine treelite --workers 4
run exp5_dynbatch   $B --engine remote   --workers 4 --max-batch-size 64 --max-wait-ms 15

# Own experiment: Max Wait Ms 5 vs 40, two runs each
for wait in 5 40; do
  for n in 1 2; do
    id="custom_wait${wait}_$n"
    # keep the last /health answer of the model server while the run is going
    ( while true; do
        out=$(curl -sf http://127.0.0.1:8095/health) && echo "$out" > "health_$id.json"
        sleep 2
      done ) &
    poll=$!
    run "$id" $B --engine remote --workers 4 --max-batch-size 64 --max-wait-ms "$wait"
    kill "$poll"
  done
done

uv run lab5-export
grep . health_custom_*.json
