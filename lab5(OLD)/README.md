# Lab 5 — Event-Driven Cybersecurity Pipeline with Kafka and Tracing

A pipeline that classifies Windows security events by MITRE ATT&CK and traces each event with Jaeger. It runs in Docker Compose; the code runs in JupyterLab.

```
Producer → Kafka (raw-events) → Classifier → classified_packets.csv → Statistics
    └──────────────── traces ────────┴──→ Jaeger
```

## How to run

```bash
docker compose up -d
```

1. Open JupyterLab at http://localhost:8888.
2. In `1. Mittre classification`, run `1. Producer.ipynb`, `2. Consumer_Classifier.ipynb`, then `3. Statistics.ipynb`.
3. Inspect messages in Redpanda Console (http://localhost:8080) and traces in Jaeger (http://localhost:16686).

## Results

### Kafka events

The producer publishes JSON events to the `raw-events` topic without knowing who will process them.

![Messages in raw-events](images/01-redpanda-topic.png)
![One raw event](images/02-redpanda-event.png)

### Classification

The classifier assigns a tactic and a technique to each event and writes the result to CSV.

- Tactics: TA0001 (Initial Access), TA0002 (Execution), TA0006 (Credential Access).
- Techniques include T1078, T1059, T1059.001, T1059.003 and T1110.

![Consumer output](images/03-consumer.png)

### Statistics

Events per minute by tactic. TA0002 (Execution) is the largest group in most minutes. The data includes records from more than one run.

![Events over time](images/04-statistics.png)

### Tracing

Each trace has 5 spans across two services: `windows-log-producer` and `packet-classifier`.

![Traces of the classifier](images/05-jaeger-classifier.png)
![Traces of the producer](images/06-jaeger-producer.png)
![One opened trace](images/07-jaeger-trace.png)

In this trace (11.36 ms in total), `produce_event` takes 8.57 ms, including 7.98 ms in `kafka_produce`. `consume_event` takes 1.18 ms: `classify_event` 25 µs and `write_csv` 638 µs. Publishing to Kafka is the slowest step here.

## Conceptual questions

**Why is Kafka used instead of direct function calls?**
It decouples the stages. The producer does not wait for the classifier, events are buffered during spikes or restarts, and new consumers can be added without changing the producer.

**What happens if the consumer is slower than the producer?**
Unread messages accumulate and consumer lag grows, so results arrive later. Nothing is lost while messages stay within the retention limits. More consumers in one group help, up to the number of partitions.

**How does tracing help debug pipeline behavior?**
A trace shows the order of steps for one event and the time spent in each, which points to slow or failing stages. A missing span shows where processing stopped.

**Which pipeline stages could be scaled independently?**
Producers, classifiers and analysis. Classifiers scale through a consumer group and topic partitions. A single shared CSV file would become a bottleneck with several writers.

**How would this pipeline change in a real SOC system?**
It would ingest real logs from many sources, use a replicated and secured Kafka cluster, replace CSV with a SIEM or database, and add enrichment, better detection rules, alerting and lag monitoring.
