from __future__ import annotations

from dataclasses import dataclass
from datetime import date, datetime, time, timedelta
from typing import Any

from .config import APP_NAME
from .quiz_bank import draw_question
from .store import AppStore, DIFFICULTIES


def format_minutes(seconds: float) -> str:
    minutes = seconds / 60
    if minutes >= 100:
        return f"{minutes:.0f} 分钟"
    if minutes >= 10:
        return f"{minutes:.1f} 分钟"
    return f"{minutes:.2f} 分钟"


@dataclass
class QuizResult:
    success: bool
    message: str
    hint: str = ""
    reward_minutes: int = 0


class ScreenTimeController:
    def __init__(self, store: AppStore) -> None:
        self.store = store
        self.state = store.load()
        self.notifications: list[tuple[str, str]] = []
        self.active_question: dict[str, Any] | None = None
        self.active_question_started_at: datetime | None = None
        self.active_question_retries = 0
        self.rest_remaining_seconds = 0.0
        self.used_prompts: set[str] = set()
        self._ensure_runtime_shape()
        self._log_event("system", f"{APP_NAME} 已启动。")

    def save(self) -> None:
        self.store.save(self.state)

    def _ensure_runtime_shape(self) -> None:
        runtime = self.state["runtime"]
        rules = self.state["rules"]
        runtime["session_allowance_seconds"] = max(
            runtime.get("session_allowance_seconds", 0.0),
            float(rules["lock_minutes"]) * 60,
        )

    def _today(self) -> str:
        return date.today().isoformat()

    def _now(self) -> datetime:
        return datetime.now()

    def _base_session_allowance(self) -> float:
        return float(self.state["rules"]["lock_minutes"]) * 60

    def _base_daily_allowance(self) -> float:
        return float(self.state["rules"]["daily_limit_minutes"]) * 60

    def _reward_seconds(self, difficulty: str) -> float:
        return float(self.state["rules"]["unlock_rewards"][difficulty]) * 60

    def _parent_unlock_seconds(self) -> float:
        return float(self.state["rules"]["parent_unlock_minutes"]) * 60

    def _daily_usage(self, day: str | None = None) -> float:
        day = day or self._today()
        usage = self.state["stats"]["daily_usage_seconds"]
        return float(usage.get(day, 0.0))

    def _set_daily_usage(self, value: float, day: str | None = None) -> None:
        day = day or self._today()
        self.state["stats"]["daily_usage_seconds"][day] = round(max(0.0, value), 2)

    def _quiet_override_active(self) -> bool:
        value = self.state["runtime"].get("quiet_override_until", "")
        if not value:
            return False
        try:
            return self._now() < datetime.fromisoformat(value)
        except ValueError:
            return False

    def _within_quiet_hours(self) -> bool:
        rules = self.state["rules"]
        if not rules.get("quiet_hours_enabled"):
            return False
        if self._quiet_override_active():
            return False
        try:
            start = datetime.strptime(rules["quiet_hours_start"], "%H:%M").time()
            end = datetime.strptime(rules["quiet_hours_end"], "%H:%M").time()
        except ValueError:
            return False
        current = self._now().time()
        if start == end:
            return True
        if start < end:
            return start <= current < end
        return current >= start or current < end

    def _rollover_if_needed(self) -> None:
        runtime = self.state["runtime"]
        today = self._today()
        if runtime.get("last_active_date") == today:
            return
        runtime["last_active_date"] = today
        runtime["current_session_seconds"] = 0.0
        runtime["session_allowance_seconds"] = self._base_session_allowance()
        runtime["daily_bonus_seconds"] = 0.0
        runtime["reminder_shown"] = False
        runtime["is_locked"] = False
        runtime["lock_reason"] = ""
        runtime["lock_message"] = ""
        runtime["lock_mode"] = ""
        runtime["quiet_override_until"] = ""
        self.rest_remaining_seconds = 0.0
        self.active_question = None
        self.active_question_started_at = None
        self.active_question_retries = 0
        self._log_event("system", "已切换到新的一天，今日计时已重置。")

    def _log_event(self, category: str, message: str) -> None:
        event = {
            "timestamp": self._now().strftime("%Y-%m-%d %H:%M:%S"),
            "category": category,
            "message": message,
        }
        events = self.state["stats"]["event_log"]
        events.append(event)
        del events[:-100]

    def _push_notification(self, title: str, message: str) -> None:
        self.notifications.append((title, message))

    def pop_notifications(self) -> list[tuple[str, str]]:
        items = self.notifications[:]
        self.notifications.clear()
        return items

    def tick(self, delta_real_seconds: float) -> None:
        self._rollover_if_needed()
        rules = self.state["rules"]
        runtime = self.state["runtime"]
        scale = max(0.1, float(rules.get("time_scale", 1.0)))
        delta = delta_real_seconds * scale

        if self._within_quiet_hours() and not runtime["is_locked"]:
            self.lock("quiet_hours", "当前为禁用时段，仅家长可解锁。", "hard")

        if runtime["is_locked"]:
            if self.rest_remaining_seconds > 0:
                self.rest_remaining_seconds = max(0.0, self.rest_remaining_seconds - delta)
                if self.rest_remaining_seconds == 0:
                    self.complete_rest()
            return

        runtime["current_session_seconds"] += delta
        self._set_daily_usage(self._daily_usage() + delta)

        if (
            not runtime.get("reminder_shown")
            and runtime["current_session_seconds"] >= float(rules["reminder_minutes"]) * 60
        ):
            runtime["reminder_shown"] = True
            self._push_notification(
                "休息提醒",
                f"已经连续使用 {rules['reminder_minutes']} 分钟，建议先休息一下。",
            )
            self._log_event("timer", "达到休息提醒阈值。")

        daily_limit = self._base_daily_allowance() + float(runtime["daily_bonus_seconds"])
        if self._daily_usage() >= daily_limit:
            self.lock("daily_limit", "今日总时长已达上限，需要答题或家长放行。", "daily")
            return

        if runtime["current_session_seconds"] >= float(runtime["session_allowance_seconds"]):
            self.lock("session_limit", "连续使用时长已达上限，请休息或完成知识解锁。", "session")

    def lock(self, reason: str, message: str, mode: str) -> None:
        runtime = self.state["runtime"]
        if runtime["is_locked"]:
            return
        runtime["is_locked"] = True
        runtime["lock_reason"] = reason
        runtime["lock_message"] = message
        runtime["lock_mode"] = mode
        key = self._today()
        lock_counts = self.state["stats"]["lock_counts"]
        lock_counts[key] = int(lock_counts.get(key, 0)) + 1
        if reason in {"quiet_hours", "manual_lock"}:
            self.state["stats"]["anomaly_count"] += 1
        self._log_event("lock", message)
        self._push_notification("屏幕已锁定", message)

    def unlock_with_parent_password(self, password: str) -> tuple[bool, str]:
        if password != self.state["rules"]["parent_password"]:
            self._log_event("security", "家长密码校验失败。")
            return False, "密码错误，请重试。"

        runtime = self.state["runtime"]
        grant = self._parent_unlock_seconds()
        runtime["session_allowance_seconds"] = max(
            runtime["session_allowance_seconds"], runtime["current_session_seconds"]
        ) + grant
        runtime["daily_bonus_seconds"] += grant
        if runtime["lock_reason"] == "quiet_hours":
            runtime["quiet_override_until"] = (
                self._now() + timedelta(minutes=float(self.state["rules"]["parent_unlock_minutes"]))
            ).isoformat()
        runtime["is_locked"] = False
        runtime["lock_reason"] = ""
        runtime["lock_message"] = ""
        runtime["lock_mode"] = ""
        self.rest_remaining_seconds = 0.0
        self.active_question = None
        self.active_question_started_at = None
        self.active_question_retries = 0
        self._log_event("unlock", f"家长已解锁，新增 {grant / 60:.0f} 分钟使用时间。")
        return True, f"家长解锁成功，已增加 {grant / 60:.0f} 分钟可用时间。"

    def start_rest(self) -> tuple[bool, str]:
        if self.state["runtime"]["lock_mode"] != "session":
            return False, "当前锁定类型不支持休息倒计时解锁。"
        self.rest_remaining_seconds = float(self.state["rules"]["rest_minutes"]) * 60
        self._log_event("rest", f"开始休息倒计时 {self.state['rules']['rest_minutes']} 分钟。")
        return True, "已开始休息倒计时。"

    def complete_rest(self) -> None:
        runtime = self.state["runtime"]
        runtime["is_locked"] = False
        runtime["lock_reason"] = ""
        runtime["lock_message"] = ""
        runtime["lock_mode"] = ""
        runtime["current_session_seconds"] = 0.0
        runtime["session_allowance_seconds"] = self._base_session_allowance()
        runtime["reminder_shown"] = False
        self.rest_remaining_seconds = 0.0
        self.active_question = None
        self.active_question_started_at = None
        self.active_question_retries = 0
        self._push_notification("休息完成", "已完成休息，可以继续使用电脑。")
        self._log_event("rest", "休息结束，已恢复使用。")

    def start_quiz(self, subject: str, difficulty: str) -> tuple[bool, str, dict[str, Any] | None]:
        if subject not in self.state["rules"]["enabled_subjects"]:
            return False, "该学科当前未启用。", None
        if difficulty not in DIFFICULTIES:
            return False, "难度参数无效。", None
        question = draw_question(
            self.state["profile"]["grade_band"],
            subject,
            difficulty,
            self.used_prompts,
        )
        question["subject"] = subject
        question["difficulty"] = difficulty
        self.active_question = question
        self.active_question_started_at = self._now()
        self.active_question_retries = 0
        self._log_event("quiz", f"开始 {subject} / {DIFFICULTIES[difficulty]} 解锁题。")
        return True, "题目已生成。", question

    def answer_quiz(self, selected_index: int) -> QuizResult:
        if not self.active_question:
            return QuizResult(False, "当前没有进行中的题目。")

        question = self.active_question
        correct = selected_index == int(question["answer"])
        now = self._now()
        elapsed = 0.0
        if self.active_question_started_at:
            elapsed = (now - self.active_question_started_at).total_seconds()

        record = {
            "timestamp": now.strftime("%Y-%m-%d %H:%M:%S"),
            "subject": question["subject"],
            "difficulty": question["difficulty"],
            "success": correct,
            "duration_seconds": round(elapsed, 2),
            "prompt": question["prompt"],
        }
        self.state["stats"]["unlock_records"].append(record)
        del self.state["stats"]["unlock_records"][:-200]

        if correct:
            reward_seconds = self._reward_seconds(question["difficulty"])
            runtime = self.state["runtime"]
            runtime["daily_bonus_seconds"] += reward_seconds
            runtime["session_allowance_seconds"] = max(
                runtime["session_allowance_seconds"], runtime["current_session_seconds"]
            ) + reward_seconds
            runtime["is_locked"] = False
            runtime["lock_reason"] = ""
            runtime["lock_message"] = ""
            runtime["lock_mode"] = ""
            self.used_prompts.add(question["prompt"])
            self.active_question = None
            self.active_question_started_at = None
            self.active_question_retries = 0
            self._log_event(
                "unlock",
                f"答题解锁成功，新增 {reward_seconds / 60:.0f} 分钟使用时间。",
            )
            return QuizResult(
                True,
                "回答正确，已成功解锁。",
                reward_minutes=int(reward_seconds / 60),
            )

        stats = self.state["stats"]["error_counts"]
        subject = question["subject"]
        stats[subject] = int(stats.get(subject, 0)) + 1
        self.active_question_retries += 1
        remaining = int(self.state["rules"]["max_retries"]) - self.active_question_retries
        hint = question["hint"] if self.state["rules"]["allow_hints"] else ""
        self._log_event("quiz", f"{subject} 解锁题回答错误。")
        if remaining >= 0:
            return QuizResult(
                False,
                f"回答错误，还可以重试 {remaining} 次。",
                hint=hint,
            )
        self.active_question = None
        self.active_question_started_at = None
        self.active_question_retries = 0
        return QuizResult(False, "重试次数已用完，请重新选择题目。", hint=hint)

    def update_settings(self, updates: dict[str, Any]) -> None:
        profile = self.state["profile"]
        rules = self.state["rules"]

        profile["child_name"] = updates["child_name"]
        profile["grade_band"] = updates["grade_band"]
        profile["age"] = int(updates["age"])

        for key in [
            "reminder_minutes",
            "lock_minutes",
            "daily_limit_minutes",
            "rest_minutes",
            "parent_unlock_minutes",
            "max_retries",
        ]:
            rules[key] = int(updates[key])

        rules["allow_hints"] = bool(updates["allow_hints"])
        rules["parent_password"] = updates["parent_password"]
        rules["enabled_subjects"] = list(updates["enabled_subjects"])
        rules["quiet_hours_enabled"] = bool(updates["quiet_hours_enabled"])
        rules["quiet_hours_start"] = updates["quiet_hours_start"]
        rules["quiet_hours_end"] = updates["quiet_hours_end"]
        rules["time_scale"] = float(updates["time_scale"])
        rules["unlock_rewards"] = {
            "easy": int(updates["reward_easy"]),
            "medium": int(updates["reward_medium"]),
            "hard": int(updates["reward_hard"]),
        }

        runtime = self.state["runtime"]
        runtime["session_allowance_seconds"] = max(
            runtime["current_session_seconds"],
            float(rules["lock_minutes"]) * 60,
        )
        self.state["stats"]["settings_change_count"] += 1
        self._log_event("settings", "家长端已更新规则配置。")

    def reset_today(self) -> None:
        runtime = self.state["runtime"]
        self._set_daily_usage(0.0)
        runtime["current_session_seconds"] = 0.0
        runtime["session_allowance_seconds"] = self._base_session_allowance()
        runtime["daily_bonus_seconds"] = 0.0
        runtime["reminder_shown"] = False
        runtime["is_locked"] = False
        runtime["lock_reason"] = ""
        runtime["lock_message"] = ""
        runtime["lock_mode"] = ""
        self.rest_remaining_seconds = 0.0
        self.active_question = None
        self.active_question_started_at = None
        self.active_question_retries = 0
        self._log_event("system", "今日统计已重置。")

    def simulate_usage_minutes(self, minutes: int) -> None:
        self.tick(float(minutes) * 60)

    def force_lock(self) -> None:
        self.lock("manual_lock", "已通过演示入口手动触发锁屏。", "session")

    def report_snapshot(self) -> dict[str, Any]:
        today = self._today()
        today_usage = self._daily_usage(today)
        week_total = 0.0
        for days_ago in range(7):
            day = (date.today() - timedelta(days=days_ago)).isoformat()
            week_total += self._daily_usage(day)

        records = self.state["stats"]["unlock_records"]
        success_count = sum(1 for item in records if item["success"])
        total_unlocks = len(records)
        success_rate = (success_count / total_unlocks * 100) if total_unlocks else 0.0

        return {
            "today_usage": format_minutes(today_usage),
            "week_usage": format_minutes(week_total),
            "unlock_success_rate": f"{success_rate:.1f}%",
            "unlock_total": total_unlocks,
            "lock_total_today": int(self.state["stats"]["lock_counts"].get(today, 0)),
            "settings_change_count": int(self.state["stats"]["settings_change_count"]),
            "anomaly_count": int(self.state["stats"]["anomaly_count"]),
            "error_counts": dict(self.state["stats"]["error_counts"]),
            "event_log": list(self.state["stats"]["event_log"][-12:]),
            "unlock_records": list(records[-12:]),
        }

    def dashboard_snapshot(self) -> dict[str, Any]:
        runtime = self.state["runtime"]
        rules = self.state["rules"]
        today_usage = self._daily_usage()
        daily_remaining = max(
            0.0,
            self._base_daily_allowance() + runtime["daily_bonus_seconds"] - today_usage,
        )
        session_remaining = max(
            0.0,
            float(runtime["session_allowance_seconds"]) - float(runtime["current_session_seconds"]),
        )
        return {
            "child_name": self.state["profile"]["child_name"],
            "grade_band": self.state["profile"]["grade_band"],
            "today_usage": format_minutes(today_usage),
            "current_session": format_minutes(runtime["current_session_seconds"]),
            "session_remaining": format_minutes(session_remaining),
            "daily_remaining": format_minutes(daily_remaining),
            "bonus_today": format_minutes(runtime["daily_bonus_seconds"]),
            "status_text": "已锁定" if runtime["is_locked"] else "正常使用中",
            "lock_message": runtime["lock_message"] or "当前未触发锁定。",
            "rules_summary": (
                f"提醒 {rules['reminder_minutes']} 分钟 / 锁定 {rules['lock_minutes']} 分钟 / "
                f"每日 {rules['daily_limit_minutes']} 分钟"
            ),
            "rest_remaining": format_minutes(self.rest_remaining_seconds) if self.rest_remaining_seconds else "0 分钟",
            "recent_events": list(self.state["stats"]["event_log"][-8:]),
        }
