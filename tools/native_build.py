"""Build Agii's VISE detector with the x64 MSVC toolchain and test it in isolation."""
from pathlib import Path
import json
import os
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
PLUGIN = "plugins/AgiisCompatibility.asi"
LICENSE = "VISE-SDK-LICENSE.txt"


def compiler_environment():
    if os.name != "nt":
        sys.exit("The VISE detector needs Windows and an x64 MSVC compiler.")
    if shutil.which("cl") and os.environ.get("VSCMD_ARG_TGT_ARCH") == "x64":
        return os.environ.copy()
    vswhere = Path(os.environ["ProgramFiles(x86)"]) / "Microsoft Visual Studio/Installer/vswhere.exe"
    output = subprocess.check_output([vswhere, "-latest", "-products", "*", "-requires",
                                      "Microsoft.VisualStudio.Component.VC.Tools.x86.x64",
                                      "-property", "installationPath", "-utf8"]).decode("utf-8-sig").strip()
    if not output:
        sys.exit("Install MSVC with x64 C++ tools and the Windows SDK.")
    vcvars = Path(output) / "VC/Auxiliary/Build/vcvars64.bat"
    env = subprocess.check_output(f'cmd.exe /d /u /c call "{vcvars}" >nul && set').decode("utf-16le")
    return dict(line.split("=", 1) for line in env.splitlines() if "=" in line and not line.startswith("="))


def compile_detector(stage: Path):
    env = compiler_environment()
    compiler = shutil.which("cl.exe", path=next(v for k, v in env.items() if k.upper() == "PATH"))
    if not compiler:
        sys.exit("Cannot find cl.exe in the x64 build environment.")
    args = [compiler, "/nologo", "/std:c++17", "/permissive-", "/MT", "/O2", "/W4", "/WX", "/utf-8",
            "/EHsc", "/I" + str(ROOT / "third_party/vise")]
    (stage / "plugins").mkdir(exist_ok=True)
    for source, target, flags in [("source/native/compat.cpp", PLUGIN, ["/LD"]),
                                  ("tests/detector_host.cpp", "host.exe", [])]:
        subprocess.run([*args, *flags, ROOT / source, "/Fe:" + target, "/link", "/INCREMENTAL:NO"],
                       check=True, cwd=stage, env=env)


def test_detector(stage: Path, vise: Path | None):
    def read():
        return json.loads(subprocess.check_output([stage / "host.exe"], cwd=stage, timeout=10))

    # The fake host and its inert namesake DLL file live only in the test folder.
    mods = stage / "mods"
    directory = mods / "FightClub"
    directory.mkdir(parents=True)
    venues = directory / "venues.txt"
    rows = ("The Cage|-1169.4|1236.3|4.185|3.5\n"
            "B.A.M. Backyard|-2822.0|-3345.5|5.4|3\n"
            "@ring|B.A.M. Backyard|-2823.4,-3348.7,5.2|-2819.1,-3348.2,5.4|-2818.7,-3343.3,5.4|-2823.5,-3343.4,5.5\n"
            "Under the Causeway|305.6|-1510.1|1.4|3\n")
    venues.write_text(rows, encoding="utf-8")
    (mods / "fight_club.dll.disabled").touch()
    assert read() == dict(installed=False, loaded=False, venues="")
    (mods / "fight_club.dll").touch()
    venues.write_bytes(b"\xef\xbb\xbf#Test\r\n@host|ignored\r\n" + rows.encode() + b"@crowd|none|10\n")
    packet = read()
    assert packet == dict(installed=True, loaded=False, venues=rows)
    venues.write_bytes(b'x' * 65537)
    assert read()["venues"] == ""
    venues.unlink()
    assert read()["installed"] and read()["venues"] == ""
    print("PASS  VISE host, missing/disabled DLL, installed DLL, ring data, size limit, reload and shutdown")
    # Check the user's venue layout if supplied. Do not copy or load a third-party DLL.
    if vise and (vise / "mods/FightClub/venues.txt").is_file():
        shutil.copyfile(vise / "mods/FightClub/venues.txt", venues)
        local = read()
        print("Detector read", len(local["venues"].splitlines()), "venue and corner records from the installation")
        (stage / "local-venues.json").write_text(json.dumps(local), encoding="utf-8")
    return packet
