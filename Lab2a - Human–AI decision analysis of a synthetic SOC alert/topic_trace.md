# Topic trace for my case

**alert_id:** `alert-0-2367` · **correlation_id:** `d04a3262-c95f-48e3-af75-c32ecff606aa`

> All data below is synthetic. Messages were exported from Redpanda Console (partition 0).

## raw.logs
Found by `correlation_id`. Identical to the `source_event` embedded in the alert.
```json
{
  "event_id": "5b91feff-394f-46cf-9581-0718005f7eaf",
  "correlation_id": "d04a3262-c95f-48e3-af75-c32ecff606aa",
  "timestamp": "2026-11-28T16:29:40.402135+00:00",
  "user": "svc-backup",
  "host": "host-02",
  "src_ip": "185.220.101.5",
  "event_type": "failed_login",
  "failed_logins": 12,
  "bytes_out": 24904183,
  "process_count": 331,
  "country": "KP",
  "label": "suspicious",
  "schema_version": "1.0"
}
```

## morpheus.alerts — offset 935
```json
{
  "alert_id": "alert-0-2367",
  "correlation_id": "d04a3262-c95f-48e3-af75-c32ecff606aa",
  "source_event": {
    "event_id": "5b91feff-394f-46cf-9581-0718005f7eaf",
    "correlation_id": "d04a3262-c95f-48e3-af75-c32ecff606aa",
    "timestamp": "2026-11-28T16:29:40.402135+00:00",
    "user": "svc-backup",
    "host": "host-02",
    "src_ip": "185.220.101.5",
    "event_type": "failed_login",
    "failed_logins": 12,
    "bytes_out": 24904183,
    "process_count": 331,
    "country": "KP",
    "label": "suspicious",
    "schema_version": "1.0"
  },
  "risk_score": 100,
  "detector": "isolation-forest-plus-user-fingerprint",
  "ml_model": "IsolationForest",
  "isolation_forest_prediction": -1,
  "anomaly_score": -0.07547017817789414,
  "fingerprint": {
    "user": "svc-backup",
    "profile_samples": 200,
    "z_scores": {
      "failed_logins": 10.602368434216158,
      "bytes_out": 179.9401228676639,
      "process_count": 9.968434606893243,
      "login_hour": 141.35064555919087
    },
    "max_z_score": 179.9401,
    "user_specific": true
  },
  "features": {
    "failed_logins": 12,
    "bytes_out": 24904183,
    "process_count": 331,
    "risky_country": 1,
    "suspicious_event_type": 0
  },
  "reasons": [
    "high number of failed login attempts",
    "large outbound data transfer",
    "abnormally high process count",
    "login/source country is outside normal profile",
    "Isolation Forest marked this event as anomalous",
    "user-specific fingerprint deviation z=179.9401"
  ],
  "status": "new"
}
```

## agent.investigations
One message that bundles the alert, the Threat Hunter investigation, RAI, XAI and Meta-AI output, with status `awaiting_human_decision`. It carries `alert_id`, so it also confirms which RAI result belongs to this alert.
```json
{
  "alert": {
    "alert_id": "alert-0-2367",
    "correlation_id": "d04a3262-c95f-48e3-af75-c32ecff606aa",
    "source_event": {
      "event_id": "5b91feff-394f-46cf-9581-0718005f7eaf",
      "correlation_id": "d04a3262-c95f-48e3-af75-c32ecff606aa",
      "timestamp": "2026-11-28T16:29:40.402135+00:00",
      "user": "svc-backup",
      "host": "host-02",
      "src_ip": "185.220.101.5",
      "event_type": "failed_login",
      "failed_logins": 12,
      "bytes_out": 24904183,
      "process_count": 331,
      "country": "KP",
      "label": "suspicious",
      "schema_version": "1.0"
    },
    "risk_score": 100,
    "detector": "isolation-forest-plus-user-fingerprint",
    "ml_model": "IsolationForest",
    "isolation_forest_prediction": -1,
    "anomaly_score": -0.07547017817789414,
    "fingerprint": {
      "user": "svc-backup",
      "profile_samples": 200,
      "z_scores": {
        "failed_logins": 10.602368434216158,
        "bytes_out": 179.9401228676639,
        "process_count": 9.968434606893243,
        "login_hour": 141.35064555919087
      },
      "max_z_score": 179.9401,
      "user_specific": true
    },
    "features": {
      "failed_logins": 12.0,
      "bytes_out": 24904183.0,
      "process_count": 331.0,
      "risky_country": 1.0,
      "suspicious_event_type": 0.0
    },
    "reasons": [
      "high number of failed login attempts",
      "large outbound data transfer",
      "abnormally high process count",
      "login/source country is outside normal profile",
      "Isolation Forest marked this event as anomalous",
      "user-specific fingerprint deviation z=179.9401"
    ],
    "status": "new"
  },
  "investigation": {
    "agent": "Threat Hunter Agent",
    "findings": [
      "Authentication anomaly suggests brute force or credential stuffing.",
      "Possible data exfiltration pattern.",
      "User behavior deviates significantly from the historical fingerprint."
    ],
    "mitre_mapping": [
      "TA0006 Credential Access",
      "TA0010 Exfiltration",
      "TA0004 Privilege Escalation"
    ]
  },
  "rai": {
    "agent": "RAI Policy Agent",
    "allowed": true,
    "recommended_action": "recommend_isolation_with_human_approval",
    "policy_note": "High risk. Isolation may be recommended, but human approval is required.",
    "human_approval_required": true,
    "policy_evidence_count": 6
  },
  "xai": {
    "agent": "deterministic XAI Agent",
    "alert_id": "alert-0-2367",
    "plain_language_explanation": "Risk score 100. Strongest evidence: high number of failed login attempts; large outbound data transfer; abnormally high process count; login/source country is outside normal profile; Isolation Forest marked this event as anomalous; user-specific fingerprint deviation z=179.9401. Recommended next step: recommend_isolation_with_human_approval. Human review remains authoritative.",
    "evidence": [
      "high number of failed login attempts",
      "large outbound data transfer",
      "abnormally high process count",
      "login/source country is outside normal profile",
      "Isolation Forest marked this event as anomalous",
      "user-specific fingerprint deviation z=179.9401"
    ],
    "confidence": 1.0,
    "provider": "deterministic",
    "model": "llama3",
    "latency_ms": 0.01,
    "fallback_used": false,
    "provider_metadata": {}
  },
  "meta_ai": {
    "agent": "Meta-AI Supervisory Agent",
    "approved": true,
    "disposition": "approve",
    "issues": [],
    "questions_or_requests": [],
    "uncertainty": 0.0,
    "reflection": "Decision is sufficiently supported for governed continuation."
  },
  "status": "awaiting_human_decision"
}
```

## agent.explanations (XAI)
The XAI output is embedded in the `agent.investigations` message above (`xai`). Dashboard text is identical:
```text
Risk score 100. Strongest evidence: high number of failed login attempts; large outbound data transfer; abnormally high process count; login/source country is outside normal profile; Isolation Forest marked this event as anomalous; user-specific fingerprint deviation z=179.9401. Recommended next step: recommend_isolation_with_human_approval. Human review remains authoritative.
```

## audit.rai — offset 923
The standalone `audit.rai` message contains **no alert_id or correlation_id**. It was matched by position
(audit.rai offset = morpheus.alerts offset − 12 for all 50 exported pairs). The match is confirmed by the `rai`
object embedded with the alert in `agent.investigations`, which is identical.
```json
{
  "agent": "RAI Policy Agent",
  "allowed": true,
  "recommended_action": "recommend_isolation_with_human_approval",
  "policy_note": "High risk. Isolation may be recommended, but human approval is required.",
  "human_approval_required": true,
  "policy_evidence_count": 6
}
```

## agent.meta_ai
Also embedded in `agent.investigations` (`meta_ai`); dashboard output is identical.
```json
{
  "agent": "Meta-AI Supervisory Agent",
  "approved": true,
  "disposition": "approve",
  "issues": [],
  "questions_or_requests": [],
  "uncertainty": 0,
  "reflection": "Decision is sufficiently supported for governed continuation."
}
```

## human.decisions
The decision payload has **no timestamp field** (Kafka record metadata carries a broker timestamp, but it is not part of the decision record).
```json
{
  "alert_id": "alert-0-2367",
  "correlation_id": "d04a3262-c95f-48e3-af75-c32ecff606aa",
  "decision": "reject",
  "justification": "high number of failed login attempts",
  "risk_score": 100,
  "rai_recommendation": "recommend_isolation_with_human_approval",
  "meta_ai_disposition": "approve"
}
```

## data/audit.jsonl
Two lines for this case are saved in [`audit_excerpt.jsonl`](audit_excerpt.jsonl): the full alert/investigation record and the `human_decision` record (same text as above, no timestamp).

## Dashboard table export (decision state)
[`dashboard_export.csv`](dashboard_export.csv): 925 cases, 924 `pending`, 1 `reject` — `alert-0-2367`.
