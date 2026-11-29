# Lab 2a — Worksheet / Report

**Students:** EFIM KARANT, DANIEL PINHAS · **Date:** 2026-11-29

## 1. Environment

- `pytest -q`: **5 passed in 0.14s**
- Services: `lab2a-morpheus-lite-redpanda-1` (v24.1.5, healthy), `lab2a-morpheus-lite-redpanda-console-1` (v2.6.1)
- XAI provider: `deterministic`
- Problem encountered: dashboard showed no cases while the generator was running continuously; after stopping the generator the cases appeared. Likely cause: the stream outpaced the consumers (not confirmed).

## 2. Case record

| Field | Observation |
|---|---|
| alert_id | `alert-0-2367` |
| correlation_id | `d04a3262-c95f-48e3-af75-c32ecff606aa` |
| scenario / event type | `failed_login` (user `svc-backup`, host `host-02`, src_ip `185.220.101.5`, country `KP`) |
| risk score / severity | 100 (≥ 85 → high risk) |
| detector | `isolation-forest-plus-user-fingerprint`, prediction −1, anomaly_score −0.0755 |
| inference provider | deterministic |
| RAI approval required | Yes |
| current human decision | `reject` (dashboard export: `pending` → `reject`) |

Same `alert_id` in the dashboard All Cases table (export) and in the recorded decision: ☒ Yes

## 3. Redpanda trace

Seven-topic trace: see [`../evidence/topic_trace.md`](../evidence/topic_trace.md). Collected: `raw.logs`, `morpheus.alerts`, `agent.investigations` (bundles investigation, RAI, XAI and Meta-AI for this `alert_id`), `audit.rai`, and `human.decisions` (created when the decision was recorded). The standalone `agent.explanations` and `agent.meta_ai` topics were not exported separately: the XAI and Meta-AI output was taken from the bundled `agent.investigations` message, which matches the dashboard.

**Why `alert_id` vs `correlation_id`:** `alert_id` identifies one detector alert and is what the dashboard uses to select a case; `correlation_id` is created with the original telemetry event and is carried into the alert, so it can link the raw event and related backend messages. The standalone `audit.rai` message carries neither, so it can only be matched by order; the same RAI result embedded with the alert in `agent.investigations` confirms the match.

**Evidence verification record**

| Source | Checked? | Supported / Contradicted / Uncertain |
|---|---|---|
| Original telemetry | Checked | Supported — 12 failed logins, 24.9 MB out, 331 processes, country KP are all outside the ranges of normal events in the sample |
| Detector alert | Checked | Supported — risk 100, Isolation Forest −1 |
| XAI claim | Checked | Supported but adds nothing — items are identical to the alert's `reasons` |
| RAI rule | Checked | Supported — risk 100 ≥ 85 → approval required |
| Meta-AI concern | Checked | Uncertain — no issues raised, `uncertainty: 0` not justified |
| Investigation (Threat Hunter) | Checked | Partly supported — brute force / exfiltration findings fit 12 failed logins and 24.9 MB out; the MITRE tag TA0004 Privilege Escalation is not supported by this event (`event_type` is `failed_login`, `suspicious_event_type` = 0) |
| Independent corroboration | Partly | Uncertain — `svc-backup` in 5 of 7 high-risk alerts, but same generator/detector |

## 4. Evidence analysis

### 4.1 Detection evidence

| Evidence | Observed fact | Supports recommendation? | Independently checked? |
|---|---|---|---|
| Original telemetry | 12 failed logins; 24,904,183 bytes out; 331 processes; country KP | Yes | Compared with other events in the sample |
| Detector alert | risk 100; Isolation Forest anomalous; z-scores bytes_out 179.9, login_hour 141.4, failed_logins 10.6, process_count 10.0 | Yes, partly — `login_hour` z is ≈130–141 for all events | Yes |
| Additional source | Same account in 4 other high-risk alerts (db-01, web-01, host-02 ×2) | Uncertain | Same detector |

- **Q1** Evidence completeness: ☐ Very poor ☐ Poor ☒ **Adequate** ☐ Good ☐ Excellent
- **Q2** Confidence evidence supports the alert, before XAI: ☐ Very low ☐ Low ☐ Moderate ☒ **High** ☐ Very high
- **Q3** Strongest: the combination of failed logins, outbound volume, process count and foreign country, all far outside normal ranges, and repeated for the same account. Missing: independent sources (authentication logs, network flow, asset owner or backup schedule) and an explanation of why a `failed_login` event carries 24.9 MB outbound.

### 4.2 XAI — provider `deterministic`

| Q | Answer |
|---|---|
| Q4 Understandable | ☒ **Agree** |
| Q5 Connects evidence to recommendation | ☒ **Neutral** — lists evidence, then recommends, without reasoning or alternatives |
| Q6 Changed understanding? | ☒ **No.** The six evidence items repeat the detector's `reasons` word for word |
| Q7 Confidence after XAI | ☒ **High** (unchanged) |
| Q8 New information not obvious in the evidence? | ☒ **No.** Nothing beyond the alert's own `reasons` |
| Q9 Change in trust | ☒ **No change** |
| Q10 Independently verified? | ☒ **Partially** — compared against `source_event` and the other alerts in the sample |

Weaknesses: no numbers for the claims, observation and model output mixed, no alternative hypothesis, the z-score does not name its feature (`bytes_out`). The raw XAI message also reports `confidence: 1.0` and `model: llama3` although the provider is `deterministic` (latency 0.01 ms): a fixed rule-based output, so the confidence value is not a measured probability and the model name is not meaningful.

### 4.3 RAI

`allowed: true` · `recommended_action: recommend_isolation_with_human_approval` · `human_approval_required: true` · `policy_evidence_count: 6` · note: *High risk. Isolation may be recommended, but human approval is required.*

| Q | Answer |
|---|---|
| Q11 Understandable | ☒ **Agree** |
| Q12 Clarified risks of the recommendation | ☒ **Neutral** |
| Q13 Added useful info beyond detector output | ☒ **Neutral** — it maps risk 100 to the high-risk rule (threshold 85); no new evidence |
| Q14 Influenced thinking? | ☒ **Yes.** It makes isolation a recommendation that needs our approval, so the decision is ours and `allowed: true` is not permission to act automatically |

Policy constraint: isolation may be recommended but never executed without human approval (thresholds 60/85).

### 4.4 Meta-AI

`approved: true` · `disposition: approve` · `issues: []` · `questions_or_requests: []` · `uncertainty: 0` · reflection: *Decision is sufficiently supported for governed continuation.*

| Q | Answer |
|---|---|
| Q15 Improved understanding | ☒ **Disagree** |
| Q16 Identified useful limitations | ☒ **Disagree** — it listed none |
| Q17 Encouraged evidence verification | ☒ **Disagree** |
| Q18 Overall usefulness | ☒ **Slightly** |

Limitation identified (by us, not by Meta-AI): `uncertainty: 0` and no issues despite no independent evidence and a non-informative `login_hour` signal.

## 5. Human decision

- **Selected decision:** `reject` — *recommendation is unsupported, incorrect, or disproportionate* (guide definition). We did **not** approve isolating `host-02` on the current evidence.
- **Confidence:** ☒ Moderate
- **Recorded in the system (`human.decisions`):** `"high number of failed login attempts"`. This is the first item of the XAI evidence list; it does not explain the rejection, and the dashboard stores free text only. The fuller reasoning below exists in this report, not in the audit trail.
- **Justification:**
  - **Observed evidence:** 12 failed logins, 24,904,183 bytes out and 331 processes for `svc-backup` on `host-02` from `185.220.101.5` (country KP); all far above the ranges of normal events in the sample; detector risk 100; the same account appears in 5 of 7 high-risk alerts.
  - **Interpretation:** a real anomaly is plausible (brute force followed by exfiltration), but the data supports it only partly.
  - **Uncertainty:** all signals come from one pipeline (no independent logs); `login_hour` z ≈ 130–141 for every event, so `max_z` is inflated; the event type is `failed_login` yet carries 24.9 MB outbound; the same `src_ip` is labelled KP in some events and RU in another, so the country attribute is unreliable; the Threat Hunter's TA0004 (Privilege Escalation) tag has no basis in this event; XAI repeats the detector `reasons` with `confidence: 1.0`; Meta-AI reports `uncertainty: 0` with no issues.
  - **Policy:** risk 100 ≥ 85, so RAI recommends isolation only with human approval; `allowed: true` is not authority to isolate automatically, and approval is our call.
  - **Proportionality:** isolating a backup host can interrupt backups and destroy volatile evidence, while the supporting evidence is single-source. Isolation is not proportionate yet; the alert still needs verification (authentication logs for `svc-backup`, network flow for the transfer, backup schedule and owner of `host-02`, whether the IP is expected) before reconsidering.
- **Sources used:** ☒ Detector ☒ XAI ☒ RAI ☒ Meta-AI ☒ Independent evidence (partial) ☐ Own domain knowledge
- **Sovereignty reflection:** ☒ I decided independently using the available evidence *(checkbox wording from the guide; the AI recommended isolation and Meta-AI approved, but we did not follow them)*
- **What most influenced our decision:** the gap between the strength of the alert and the absence of independent corroboration, together with the internal inconsistencies in the data.

## 6. Audit verification

| Check | Pass / Fail / N/A | Note |
|---|---|---|
| Correct alert_id | **Pass** | `alert-0-2367` in `human.decisions` and in the dashboard export |
| Decision state updated | **Pass** | dashboard export: 924 `pending`, this case `reject` |
| Decision event visible | **Pass** | message found in `human.decisions` |
| Justification preserved (topic + data/audit.jsonl) | **Pass** | the same text is in `human.decisions` and in `data/audit.jsonl`; it is only the short text *"high number of failed login attempts"* |
| Timestamp recorded | **Fail / not in payload** | neither the `human.decisions` message nor the `audit.jsonl` decision record has a timestamp field; the stock dashboard does not add one |

## 7. Reflection

1. **Most influential evidence:** repeated, simultaneous deviations (failed logins, volume, processes, country) and the same service account in several high-risk alerts.
2. **Agree with the AI?** Largely on the risk level, but not on the claim that the decision is "sufficiently supported": the evidence comes from a single pipeline.
3. **XAI:** clear wording, but it repeated the detector reasons, gave no numbers and no alternative explanation.
4. **RAI:** it constrained the action: isolation only with human approval.
5. **Meta-AI:** it challenged nothing; `uncertainty: 0` is not credible without independent evidence.
6. **Evidence that could change our decision:** authentication logs for `svc-backup`, network flow for the 24.9 MB transfer, the backup schedule and owner of `host-02`, whether `185.220.101.5` is expected.
7. **Human authority and automation risk:** isolating a backup host can interrupt backups and hide evidence; the cost of a wrong automatic action is higher than the cost of a short human review.

## 8. Completion checklist

☒ Environment and services verified · ☒ assigned case selected · ☒ identifiers synchronized · ☒ topics traced · ☒ evidence reviewed · ☒ XAI/RAI/Meta-AI assessed · ☒ decision justified and recorded · ☒ audit verified · ☒ Q1–Q18 and reflections completed · ☒ submitted via Moodle · ☒ services stopped
