from pathlib import Path

from screen_manager.config import user_data_file
from screen_manager.services import ScreenTimeController
from screen_manager.store import AppStore


def main() -> None:
    runtime_dir = Path(__file__).resolve().parent / "runtime"
    runtime_dir.mkdir(parents=True, exist_ok=True)
    test_store = AppStore(runtime_dir / "smoke_state.json")
    controller = ScreenTimeController(test_store)
    controller.reset_today()
    controller.update_settings(
        {
            "child_name": "测试学生",
            "grade_band": "小学高年级",
            "age": 11,
            "reminder_minutes": 1,
            "lock_minutes": 2,
            "daily_limit_minutes": 10,
            "rest_minutes": 1,
            "parent_unlock_minutes": 5,
            "max_retries": 2,
            "allow_hints": True,
            "parent_password": "1234",
            "enabled_subjects": ["数学", "语文", "英语"],
            "quiet_hours_enabled": False,
            "quiet_hours_start": "21:00",
            "quiet_hours_end": "07:00",
            "time_scale": 1.0,
            "reward_easy": 3,
            "reward_medium": 5,
            "reward_hard": 8,
        }
    )
    controller.tick(60)
    assert controller.state["runtime"]["reminder_shown"] is True
    controller.tick(60)
    assert controller.state["runtime"]["is_locked"] is True

    ok, _, question = controller.start_quiz("数学", "easy")
    assert ok and question is not None
    result = controller.answer_quiz(int(question["answer"]))
    assert result.success is True
    assert controller.state["runtime"]["is_locked"] is False
    assert controller.state["runtime"]["daily_bonus_seconds"] > 0

    controller.force_lock()
    assert controller.state["runtime"]["is_locked"] is True
    ok, message = controller.unlock_with_parent_password("1234")
    assert ok is True, message
    assert controller.state["runtime"]["is_locked"] is False

    controller.save()
    print("smoke-test-passed")
    print(f"default-data-path={user_data_file()}")


if __name__ == "__main__":
    main()
