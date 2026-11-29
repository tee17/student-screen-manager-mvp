from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path

from screen_manager.config import APP_EXE_NAME


ROOT = Path(__file__).resolve().parent
DIST = ROOT / "dist"
BUILD = ROOT / "build"
INSTALLER = ROOT / "installer"


def run(command: list[str]) -> None:
    print(">", " ".join(command))
    subprocess.run(command, check=True, cwd=ROOT)


def clean() -> None:
    for path in [DIST, BUILD]:
        if path.exists():
            shutil.rmtree(path)
    spec_file = ROOT / f"{APP_EXE_NAME}.spec"
    if spec_file.exists():
        spec_file.unlink()


def build_exe() -> Path:
    run(
        [
            sys.executable,
            "-m",
            "PyInstaller",
            "--noconfirm",
            "--clean",
            "--windowed",
            "--name",
            APP_EXE_NAME,
            "--collect-submodules",
            "screen_manager",
            "app.py",
        ]
    )
    exe_path = DIST / APP_EXE_NAME / f"{APP_EXE_NAME}.exe"
    if not exe_path.exists():
        raise FileNotFoundError(f"未找到打包结果：{exe_path}")
    return exe_path


def build_installer() -> Path:
    run([sys.executable, str(INSTALLER / "build_installer.py")])
    output = DIST / f"{APP_EXE_NAME}-Installer.exe"
    if not output.exists():
        raise FileNotFoundError(f"未找到安装包：{output}")
    return output


def main() -> None:
    clean()
    exe_path = build_exe()
    print(f"EXE 已生成：{exe_path}")
    installer_path = build_installer()
    print(f"安装包已生成：{installer_path}")


if __name__ == "__main__":
    main()
