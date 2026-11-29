from __future__ import annotations

import json
from copy import deepcopy
from dataclasses import dataclass
from datetime import date
from pathlib import Path
from typing import Any


GRADE_BANDS = [
    "幼儿园",
    "小学低年级",
    "小学高年级",
    "初中",
    "高中",
]

SUBJECTS = ["语文", "数学", "英语"]

DIFFICULTIES = {
    "easy": "简单",
    "medium": "中等",
    "hard": "困难",
}


def _today() -> str:
    return date.today().isoformat()


def default_state() -> dict[str, Any]:
    return {
        "profile": {
            "child_name": "小明",
            "grade_band": "小学高年级",
            "age": 11,
        },
        "rules": {
            "reminder_minutes": 25,
            "lock_minutes": 30,
            "daily_limit_minutes": 120,
            "rest_minutes": 5,
            "parent_unlock_minutes": 30,
            "unlock_rewards": {
                "easy": 10,
                "medium": 15,
                "hard": 20,
            },
            "max_retries": 2,
            "allow_hints": True,
            "parent_password": "1234",
            "enabled_subjects": SUBJECTS[:],
            "quiet_hours_enabled": False,
            "quiet_hours_start": "21:00",
            "quiet_hours_end": "07:00",
            "time_scale": 1.0,
        },
        "runtime": {
            "last_active_date": _today(),
            "current_session_seconds": 0.0,
            "session_allowance_seconds": 30 * 60,
            "daily_bonus_seconds": 0.0,
            "is_locked": False,
            "lock_reason": "",
            "lock_message": "",
            "lock_mode": "",
            "reminder_shown": False,
            "quiet_override_until": "",
        },
        "stats": {
            "daily_usage_seconds": {},
            "unlock_records": [],
            "error_counts": {},
            "lock_counts": {},
            "settings_change_count": 0,
            "event_log": [],
            "anomaly_count": 0,
        },
    }


def deep_merge(base: dict[str, Any], incoming: dict[str, Any]) -> dict[str, Any]:
    merged = deepcopy(base)
    for key, value in incoming.items():
        if isinstance(value, dict) and isinstance(merged.get(key), dict):
            merged[key] = deep_merge(merged[key], value)
        else:
            merged[key] = value
    return merged


@dataclass
class AppStore:
    path: Path

    def load(self) -> dict[str, Any]:
        if not self.path.exists():
            state = default_state()
            self.save(state)
            return state
        with self.path.open("r", encoding="utf-8") as handle:
            incoming = json.load(handle)
        state = deep_merge(default_state(), incoming)
        self._normalize(state)
        return state

    def save(self, state: dict[str, Any]) -> None:
        self.path.parent.mkdir(parents=True, exist_ok=True)
        with self.path.open("w", encoding="utf-8") as handle:
            json.dump(state, handle, ensure_ascii=False, indent=2)

    def _normalize(self, state: dict[str, Any]) -> None:
        profile = state["profile"]
        if profile.get("grade_band") not in GRADE_BANDS:
            profile["grade_band"] = "小学高年级"

        rules = state["rules"]
        rules["enabled_subjects"] = [
            subject for subject in rules.get("enabled_subjects", []) if subject in SUBJECTS
        ] or SUBJECTS[:]

        for key, label in DIFFICULTIES.items():
            if key not in rules["unlock_rewards"]:
                rules["unlock_rewards"][key] = default_state()["rules"]["unlock_rewards"][key]

        runtime = state["runtime"]
        runtime["session_allowance_seconds"] = max(
            runtime.get("session_allowance_seconds", 0.0),
            float(rules["lock_minutes"]) * 60,
        )
