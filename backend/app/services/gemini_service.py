"""
Gemini API wrapper with structured first-aid prompting and safe offline fallback (Phase 2).
"""
import json
import logging
from dataclasses import dataclass

import httpx

from app.config import get_settings

logger = logging.getLogger(__name__)
settings = get_settings()

SAFETY_DISCLAIMER = (
    "EMERGENCY SAFETY DISCLAIMER: AI guidance provides general first-aid support only "
    "and is NOT a substitute for professional medical diagnosis or clinical care. "
    "Dial 112 or 108 (India Emergency) immediately for life-threatening emergencies."
)


@dataclass
class GuidanceResult:
    summary: str
    steps: list[str]
    warning_signs: list[str]
    call_emergency_immediately: bool
    source: str
    is_fallback: bool


def build_emergency_prompt(situation: str) -> str:
    """Build structured non-diagnostic emergency first-aid prompt for Gemini."""
    return (
        "You are an emergency first-aid and bystander safety assistant for Golden Hour in India.\n"
        "Provide calm, clear, actionable first-aid steps while emergency responders (112/108) are alerted.\n"
        "Do NOT prescribe medications or give clinical diagnoses.\n"
        "Respond strictly with valid JSON containing keys: "
        '"summary" (string), "steps" (array of 3-5 concise strings), '
        '"warning_signs" (array of 2-4 strings), and "call_emergency_immediately" (boolean).\n\n'
        f"Situation: {situation}"
    )


def _fallback_guidance(situation: str) -> GuidanceResult:
    """Deterministic keyword-based fallback guidance when Gemini API is unavailable."""
    lower = situation.lower()

    if any(k in lower for k in ("bleed", "cut", "wound", "hemorrhage", "blood")):
        return GuidanceResult(
            summary="Control severe bleeding immediately with firm direct pressure while keeping the person calm and still.",
            steps=[
                "Ensure the area is safe and wear clean gloves or barrier cloth if available.",
                "Apply firm, continuous direct pressure on the wound using a clean cloth or sterile gauze.",
                "Do not remove soaked cloths; place fresh layers on top and maintain steady pressure.",
                "Help the person lie flat, keep them warm, and dial 112 or 108 if bleeding does not slow.",
            ],
            warning_signs=[
                "Blood soaking rapidly through bandages",
                "Pale, cold, clammy skin or confusion",
                "Dizziness or loss of consciousness",
            ],
            call_emergency_immediately=True,
            source="offline_fallback",
            is_fallback=True,
        )

    if any(k in lower for k in ("burn", "scald", "fire", "acid")):
        return GuidanceResult(
            summary="Cool the burned area with cool running water and protect it from infection.",
            steps=[
                "Move the person away from heat or electrical sources safely.",
                "Cool the burn under cool (not ice-cold) running water for 15-20 minutes.",
                "Gently remove tight rings or watches near the burn before swelling starts, unless stuck to skin.",
                "Cover loosely with sterile non-stick gauze or clean cling film; never apply butter, oil, or toothpaste.",
            ],
            warning_signs=[
                "Burns covering face, airway, hands, or large body areas",
                "Difficulty breathing or soot around mouth/nose",
                "White, leathery, or painless deep burns",
            ],
            call_emergency_immediately=True,
            source="offline_fallback",
            is_fallback=True,
        )

    if any(k in lower for k in ("chok", "airway", "breath", "cpr", "unconscious", "collapse", "heart", "cardiac")):
        return GuidanceResult(
            summary="Check responsiveness and breathing immediately, call 112/108, and begin airway or CPR support as needed.",
            steps=[
                "Check if the scene is safe and tap the person's shoulder firmly while asking if they are okay.",
                "Call 112 or 108 immediately and put your phone on speaker.",
                "If choking and unable to cough or speak, perform up to 5 back blows followed by 5 abdominal thrusts.",
                "If unresponsive and not breathing normally, begin hands-only CPR: push hard and fast (100-120/min) at the center of the chest.",
            ],
            warning_signs=[
                "No normal breathing or gasping",
                "Bluish lips or face",
                "Inability to cough, speak, or breathe",
            ],
            call_emergency_immediately=True,
            source="offline_fallback",
            is_fallback=True,
        )

    return GuidanceResult(
        summary="Prioritize scene safety, assess consciousness, and contact emergency services (112 / 108) promptly.",
        steps=[
            "Check that the surroundings are safe from traffic, fire, or electrical hazards before approaching.",
            "Call 112 or 108 immediately and share your exact landmark or GPS location.",
            "Keep the injured or unwell person still and calm; avoid giving food or water if drowsy or seriously hurt.",
            "Monitor breathing and responsiveness continuously until professional responders arrive.",
        ],
        warning_signs=[
            "Difficulty breathing or chest pain",
            "Sudden confusion, slurred speech, or fainting",
            "Severe uncontrolled bleeding or suspected head/neck injury",
        ],
        call_emergency_immediately=True,
        source="offline_fallback",
        is_fallback=True,
    )


def _parse_gemini_json(raw_text: str) -> GuidanceResult | None:
    """Parse JSON payload returned by Gemini, handling markdown code fences if present."""
    cleaned = raw_text.strip()
    if cleaned.startswith("```"):
        cleaned = cleaned.strip("`")
        if cleaned.startswith("json"):
            cleaned = cleaned[4:]
        cleaned = cleaned.strip()

    try:
        data = json.loads(cleaned)
    except json.JSONDecodeError:
        return None

    summary = str(data.get("summary") or "").strip()
    steps = [str(s).strip() for s in (data.get("steps") or []) if str(s).strip()]
    warning_signs = [str(w).strip() for w in (data.get("warning_signs") or []) if str(w).strip()]
    if not summary or not steps:
        return None

    return GuidanceResult(
        summary=summary,
        steps=steps,
        warning_signs=warning_signs,
        call_emergency_immediately=bool(data.get("call_emergency_immediately", True)),
        source="gemini",
        is_fallback=False,
    )


async def generate_emergency_guidance(situation: str) -> GuidanceResult:
    """
    Query Google Gemini API for structured emergency guidance.
    Falls back cleanly to offline first-aid protocols if API key is unset or call fails.
    """
    api_key = settings.gemini_api_key.strip()
    if not api_key:
        logger.info("GEMINI_API_KEY not configured; serving offline emergency guidance fallback")
        return _fallback_guidance(situation)

    model = settings.gemini_model or "gemini-2.5-flash"
    endpoint = (
        f"https://generativelanguage.googleapis.com/v1beta/models/"
        f"{model}:generateContent?key={api_key}"
    )
    payload = {
        "contents": [
            {
                "parts": [{"text": build_emergency_prompt(situation)}],
            }
        ],
        "generationConfig": {
            "temperature": 0.2,
            "maxOutputTokens": 600,
            "responseMimeType": "application/json",
        },
    }

    try:
        async with httpx.AsyncClient(timeout=10.0) as client:
            response = await client.post(endpoint, json=payload)

        if response.status_code != 200:
            logger.warning("Gemini API returned status %s: %s", response.status_code, response.text[:200])
            return _fallback_guidance(situation)

        body = response.json()
        candidates = body.get("candidates") or []
        if not candidates:
            return _fallback_guidance(situation)

        parts = candidates[0].get("content", {}).get("parts") or []
        if not parts:
            return _fallback_guidance(situation)

        parsed = _parse_gemini_json(str(parts[0].get("text") or ""))
        if parsed is None:
            logger.warning("Failed to parse structured JSON from Gemini output; using fallback")
            return _fallback_guidance(situation)

        return parsed
    except Exception as exc:
        logger.warning("Gemini API request failed (%s); using offline fallback", exc)
        return _fallback_guidance(situation)

