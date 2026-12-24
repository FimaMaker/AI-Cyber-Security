# 🛡️ Lab 2a — Morpheus Lite: Human–AI Decision-Making in an AI-Augmented SOC

![Status](https://img.shields.io/badge/status-complete-success)
![Tests](https://img.shields.io/badge/pytest-5%20passed-success)
![Redpanda](https://img.shields.io/badge/Redpanda-v24.1.5-e2231a)
![Data](https://img.shields.io/badge/Data-synthetic%20only-success)

**Course:** HIT · Lecture 5 — Explainable, Responsible, and Meta-AI in Cybersecurity
**Authors:** EFIM KARANT, DANIEL PINHAS · **Date:** 2026-11-29
**Lab source:** [akojukhov-bit/Lab2a-morpheus-lite](https://github.com/akojukhov-bit/Lab2a-morpheus-lite)

> This repository contains **our analysis and evidence only**. The lab code belongs to the original lab repository linked above.

---

## TL;DR

| | |
|---|---|
| **Case** | `alert-0-2367` (correlation `d04a3262-c95f-48e3-af75-c32ecff606aa`) |
| **Event** | `svc-backup` on `host-02`, `failed_login` from `185.220.101.5` (country `KP`) at 2026-11-28 16:29:40 UTC |
| **Observed values** | 12 failed logins · 24,904,183 bytes out · 331 processes |
| **Detector** | risk **100**, Isolation Forest anomalous, max user-fingerprint z = 179.94 |
| **AI recommendation** | `recommend_isolation_with_human_approval` (approval required) |
| **Our decision** | **`reject`** — isolation not approved on current evidence (recorded in `human.decisions`) |
| **Confidence** | Moderate |
| **Reason in one line** | Strong single-source alert, but no independent corroboration and several data inconsistencies; isolating a backup host is not yet proportionate |

---

## 🎯 Goal

Follow **one synthetic alert** through telemetry → detection → investigation → XAI → RAI → Meta-AI → human decision, **verify the evidence rather than accept the AI recommendation**, record a justified decision and check it in the audit trail.

## 🔄 Pipeline

```mermaid
flowchart LR
    G[telemetry_generator.py] -->|raw.logs| D[morpheus_lite_detector.py]
    D -->|morpheus.alerts| O[agent_orchestrator.py]
    O -->|agent.investigations| UI
    O -->|agent.explanations| UI
    O -->|audit.rai| UI
    O -->|agent.meta_ai| UI
    UI[Streamlit dashboard] -->|human.decisions| A[(data/audit.jsonl)]
```

## 🧪 Environment

| Item | Value |
|---|---|
| OS | Fedora Linux |
| Python | Python 3 |
| Services | `redpanda` v24.1.5 (healthy), `redpanda-console` v2.6.1 |
| `pytest -q` | **5 passed in 0.14s** |
| XAI provider | `deterministic` |

## 🔍 What the evidence shows

| Feature | This event | Range in the 43 normal events of the sample |
|---|---|---|
| failed_logins | **12** | 0 – 3 |
| bytes_out | **24,904,183** | 47,795 – 498,629 |
| process_count | **331** | 23 – 119 |
| country | **KP** | DE, GB, US, IL |

Per-feature z-scores against the `svc-backup` profile (200 samples): `bytes_out` 179.94 · `login_hour` 141.35 · `failed_logins` 10.60 · `process_count` 9.97.

**Observations worth challenging**

- The headline *z = 179.94* belongs to **bytes_out**; the XAI text does not say so.
- `login_hour` has z ≈ 130–141 for **every** event in the sample, including normal ones, so it carries no signal and inflates `max_z_score`.
- All 43 normal-labelled events received risk 80 (above the alert threshold of 60), so the detector alerts on everything in this sample; only risk 100 separates the 7 high-risk events.
- The six XAI "evidence" items are **identical** to the detector's `reasons` list — the XAI added no new information.
- The event type is `failed_login` yet it carries 24.9 MB outbound and 331 processes, so the record mixes login and host telemetry.
- The standalone `audit.rai` message has no `alert_id`; the match is confirmed by the identical RAI result embedded with the alert in `agent.investigations`.
- The Threat Hunter maps the event to MITRE TA0004 *Privilege Escalation*, but the event is a `failed_login` with no escalation signal.
- The XAI message reports `confidence: 1.0` and `model: llama3` although it is a deterministic rule-based output.
- The same `src_ip` `185.220.101.5` is labelled KP in two events and RU in another, so the country attribute is unreliable.
- Meta-AI approved with `issues: []` and `uncertainty: 0` although no independent source exists.

**Possible corroboration** — the same account appears in 5 of the 7 high-risk alerts within ~40 seconds:

| alert | time (UTC) | user | host | src_ip | country | event_type |
|---|---|---|---|---|---|---|
| alert-0-2328 | 16:29:01 | svc-backup | db-01 | 185.220.101.5 | KP | privilege_escalation |
| alert-0-2344 | 16:29:17 | svc-backup | web-01 | 45.155.205.12 | KP | failed_login |
| alert-0-2347 | 16:29:20 | admin | host-01 | 185.220.101.5 | RU | suspicious_process |
| alert-0-2355 | 16:29:28 | svc-backup | host-02 | 91.240.118.9 | IR | privilege_escalation |
| alert-0-2358 | 16:29:31 | admin | host-03 | 45.155.205.12 | KP | failed_login |
| alert-0-2359 | 16:29:32 | svc-backup | host-02 | 45.155.205.12 | KP | privilege_escalation |
| alert-0-2367 | 16:29:40 | svc-backup | host-02 | 185.220.101.5 | KP | failed_login |

All of it comes from the same generator and detector, so it is consistent, not independent, evidence.

## ✅ Decision

**Decision:** `reject` · **Confidence:** Moderate

**Justification (full text in the report):** observed deviations are real in this sample but come from one pipeline; `login_hour` and the country attribute are unreliable (the same IP is KP in one event and RU in another); the TA0004 tag is unsupported; Meta-AI's `uncertainty: 0` is not credible. Policy requires our approval for isolation, and isolating a backup host without independent evidence is not proportionate.

> Note: the justification stored by the dashboard is only `"high number of failed login attempts"`; the full reasoning exists in [`report/Lab2a_report.md`](report/Lab2a_report.md), not in the audit trail.

## 🔐 Audit verification

| Check | Result |
|---|---|
| Correct alert_id | ☒ Pass |
| Decision state updated | ☒ Pass (`pending` → `reject`) |
| Decision event in `human.decisions` | ☒ Pass |
| Justification in topic and `data/audit.jsonl` | ☒ Pass in both (short text only: *"high number of failed login attempts"*) |
| Timestamp recorded | ☒ Fail — neither the topic message nor the `audit.jsonl` decision record has one *(stock dashboard does not add it)* |

## 🖼️ Screenshots

| Dashboard — selected case | Redpanda Console — topics |
|---|---|
| ![case](https://github.com/FimaMaker/AI-Cyber-Security/blob/main/Lab2a%20-%20Human%E2%80%93AI%20decision%20analysis%20of%20a%20synthetic%20SOC%20alert/lab2a-report-template/lab2a-report/evidence/screenshots/03_dashboard_case.png) | ![topics](https://github.com/FimaMaker/AI-Cyber-Security/blob/main/Lab2a%20-%20Human%E2%80%93AI%20decision%20analysis%20of%20a%20synthetic%20SOC%20alert/lab2a-report-template/lab2a-report/evidence/screenshots/04_redpanda_topics.png) |

| Decision recorded | Environment / tests |
|---|---|
| ![decision](https://github.com/FimaMaker/AI-Cyber-Security/blob/main/Lab2a%20-%20Human%E2%80%93AI%20decision%20analysis%20of%20a%20synthetic%20SOC%20alert/lab2a-report-template/lab2a-report/evidence/screenshots/05_decision_recorded.png) | ![env](https://github.com/FimaMaker/AI-Cyber-Security/blob/main/Lab2a%20-%20Human%E2%80%93AI%20decision%20analysis%20of%20a%20synthetic%20SOC%20alert/lab2a-report-template/lab2a-report/evidence/screenshots/01_environment_pytest.png) |

## 📄 Full worksheet and evidence

- Worksheet Q1–Q18, verification table, reflection: [`report/Lab2a_report.md`](report/Lab2a_report.md)
- Raw topic messages: [`evidence/topic_trace.md`](evidence/topic_trace.md) · dashboard table export: [`evidence/dashboard_export.csv`](evidence/dashboard_export.csv)
- The worksheet is submitted through Moodle.

## 📁 Repository structure

```
.
├── README.md
├── report/Lab2a_report.md
└── evidence/
    ├── topic_trace.md          # messages of our case from the Redpanda topics
    ├── audit_excerpt.jsonl     # our case's alert record and decision from data/audit.jsonl
    ├── dashboard_export.csv    # dashboard table export (decision state)
    └── screenshots/
```

## ⚠️ Safety note

Synthetic telemetry only. No real systems or personal data. Recommendations are advisory; no remediation was executed. No research exports are included.
