from __future__ import annotations

import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from screen_manager.config import APP_EXE_NAME

INSTALLER_DIR = ROOT / "installer"
DIST_DIR = ROOT / "dist"
SOURCE_APP_DIR = DIST_DIR / APP_EXE_NAME
WORK_DIR = DIST_DIR / "installer_work"
OUTPUT_EXE = DIST_DIR / f"{APP_EXE_NAME}-Installer.exe"
SED_PATH = WORK_DIR / "installer.sed"
PAYLOAD_ZIP = WORK_DIR / "payload.zip"


def zip_directory(source_dir: Path, zip_path: Path) -> None:
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as archive:
        for path in sorted(source_dir.rglob("*")):
            if path.is_dir():
                continue
            archive.write(path, path.relative_to(source_dir))


def main() -> None:
    if not SOURCE_APP_DIR.exists():
        raise FileNotFoundError(f"未找到已打包的应用目录：{SOURCE_APP_DIR}")

    if WORK_DIR.exists():
        shutil.rmtree(WORK_DIR)
    WORK_DIR.mkdir(parents=True)

    shutil.copy2(INSTALLER_DIR / "install.ps1", WORK_DIR / "install.ps1")
    zip_directory(SOURCE_APP_DIR, PAYLOAD_ZIP)

    lines = [
        "[Version]",
        "Class=IEXPRESS",
        "SEDVersion=3",
        "[Options]",
        "PackagePurpose=InstallApp",
        "ShowInstallProgramWindow=1",
        "HideExtractAnimation=0",
        "UseLongFileName=1",
        "InsideCompressed=1",
        "CAB_FixedSize=0",
        "CAB_ResvCodeSigning=0",
        "RebootMode=N",
        "InstallPrompt=",
        "DisplayLicense=",
        "FinishMessage=学生电脑屏幕管理软件安装完成。",
        f"TargetName={OUTPUT_EXE}",
        "FriendlyName=学生电脑屏幕管理软件安装包",
        "AppLaunched=powershell.exe -ExecutionPolicy Bypass -File install.ps1",
        "PostInstallCmd=<None>",
        "AdminQuietInstCmd=",
        "UserQuietInstCmd=",
        "FILE0=install.ps1",
        "FILE1=payload.zip",
        "[SourceFiles]",
        f"SourceFiles0={WORK_DIR}\\",
        "[SourceFiles0]",
        "%FILE0%=install.ps1",
        "%FILE1%=payload.zip",
        "[Strings]",
        "FILE0=install.ps1",
        "FILE1=payload.zip",
    ]
    SED_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")
    subprocess.run(["iexpress.exe", "/N", str(SED_PATH)], check=True, cwd=WORK_DIR)


if __name__ == "__main__":
    main()
