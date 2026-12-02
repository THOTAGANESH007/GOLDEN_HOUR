# Phase 2 — AI‑Powered Emergency Guidance Architecture & Design

## 1. Gemini API Prompt Template
System instruction + structured JSON prompt sent to Gemini (`gemini-2.5-flash`):

```text
You are an emergency first-aid and bystander response assistant for the Golden Hour app in India.
Given a user's description of an urgent situation, provide calm, clear, non-diagnostic first-aid and safety steps while emergency medical services (112 / 108) are on the way.

Rules:
- Never prescribe medications or diagnose conditions.
- Prioritize scene safety, calling 112/108, airway/breathing checks, and bleeding control.
- Output strict JSON matching:
  {
    "summary": "1-2 sentence calm situational assessment",
    "steps": ["Step 1...", "Step 2...", "Step 3..."],
    "warning_signs": ["Red flag 1...", "Red flag 2..."],
    "call_emergency_immediately": true
  }

Situation: "{situation}"
```

---

## 2. Emergency Guidance UI Layout

```text
+--------------------------------------------------+
| ←  AI Emergency Guidance                         |
+--------------------------------------------------+
| ⚠️ EMERGENCY DISCLAIMER                          |
| AI suggestions are informational first-aid       |
| guidance only — not a medical diagnosis.         |
| Call 112 or 108 immediately in life-threatening  |
| emergencies.                         [Call 112]  |
+--------------------------------------------------+
| Describe the situation:                          |
| +----------------------------------------------+ |
| | e.g. Deep cut on forearm with heavy bleeding | |
| +----------------------------------------------+ |
| [Quick chips: Heavy Bleeding | Burns | Choking]  |
|                [ Get Emergency Guidance ]        |
+--------------------------------------------------+
| [Loading spinner: Analyzing situation safely...] |
+--------------------------------------------------+
| 📋 Immediate First-Aid Steps                     |
|   1. Apply firm, direct pressure with clean...   |
|   2. Elevate the injured limb if possible...     |
| 🚨 Warning Signs to Watch                        |
|   • Soaking through bandages, dizziness...       |
+--------------------------------------------------+
```

---

## 3. Safety Requirements
1. **Always-Visible Disclaimer:** Non-dismissible warning banner at the top of `AiGuidanceScreen` + `disclaimer` field included in every API JSON response.
2. **Per-User Rate Limiting:** Strict **10 requests per user per hour** limit (`HTTP 429`) to prevent abuse and control API spend.
3. **Full Audit Logging:** Every request and outcome (`source`, `is_fallback`, `situation`, `guidance_summary`, timestamp) is persisted in `ai_guidance_log` linked to `user_id`.
4. **Input Validation:** Situation text must be non-empty (`3` to `1000` characters after trimming).

---

## 4. Fallback Behaviour (API Unavailable / Unconfigured)
If `GEMINI_API_KEY` is unset, network fails, Gemini times out (`>10s`), or returns malformed output:
- `gemini_service.py` transparently falls back (`source: "offline_fallback"`, `is_fallback: true`) to curated keyword-matched first-aid steps (bleeding, burns, choking, cardiac/CPR, fracture, seizure, heat exhaustion, or general trauma checklist).
- Users never hit a dead-end error screen during an emergency.

