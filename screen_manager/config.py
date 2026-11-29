from __future__ import annotations

import os
import sys
from pathlib import Path


APP_NAME = "学生电脑屏幕管理软件"
APP_VERSION = "1.0.0"
APP_PUBLISHER = "Student Screen Manager contributors"
APP_EXE_NAME = "StudentScreenManager"
APP_DIR_NAME = "StudentScreenManagerMVP"
APP_UNINSTALL_KEY = "StudentScreenManagerMVP"


def project_root() -> Path:
    return Path(__file__).resolve().parent.parent


def is_frozen() -> bool:
    return bool(getattr(sys, "frozen", False))


def user_data_dir() -> Path:
    override = os.environ.get("SSM_DATA_DIR")
    if override:
        return Path(override).expanduser().resolve()

    local_app_data = os.environ.get("LOCALAPPDATA")
    if local_app_data:
        return Path(local_app_data) / APP_DIR_NAME

    return Path.home() / f".{APP_DIR_NAME.lower()}"


def writable_user_data_dir() -> Path:
    primary = user_data_dir()
    try:
        primary.mkdir(parents=True, exist_ok=True)
        probe = primary / ".write_test"
        probe.write_text("ok", encoding="utf-8")
        probe.unlink(missing_ok=True)
        return primary
    except OSError:
        fallback = project_root() / "runtime"
        fallback.mkdir(parents=True, exist_ok=True)
        return fallback


def user_data_file() -> Path:
    return writable_user_data_dir() / "data" / "state.json"


def user_log_dir() -> Path:
    return writable_user_data_dir() / "logs"
