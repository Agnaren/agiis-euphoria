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


def test_files(stage: Path):
    """The settings and saves as files: what gets written, what gets read, and what never does."""
    home = stage / "mods/AgiisEuphoria"
    saves = home / "Saves"

    def ask(*requests):
        lines = "".join((r if isinstance(r, str) else json.dumps(r)) + "\n" for r in requests)
        out = subprocess.run([stage / "host.exe", "files"], cwd=stage, timeout=20, check=True,
                             input=lines.encode(), capture_output=True).stdout.decode()
        answers = [[json.loads(line) for line in part.split("\r\n") if line] for part in out.split("\r\n.\r\n")[:-1]] \
            if not out.startswith(".") else [[] for _ in requests]
        assert len(answers) == len(requests), (len(answers), out[:300])
        return answers if len(requests) > 1 else answers[0]

    def request(op, name="", text="", **more):
        return dict(op=op, name=name, version="7.8.1", cfg=[text[i:i + 4000] for i in range(0, len(text), 4000)], **more)

    def look():
        found = ask(dict(op="look"))
        assert found[-1]["op"] == "looked" and found[-1]["id"] == len(found) - 1
        return {f["name"]: "".join(f["cfg"]) for f in found[:-1]}

    checks = 0

    def check(what, ok):
        nonlocal checks
        assert ok, what
        checks += 1

    text = "aftermath=0.65;anti_launch=true;blood_on=false;gun_damage=0.46;_r=1"
    check("Nothing there yet", look() == {} and not home.exists() and ask(dict(op="restore"))[0]["cfg"] == [])
    # settings.json
    done = ask(request("settings", text=text))
    file = home / "settings.json"
    body = file.read_bytes()
    data = json.loads(body)
    check("The settings are a file people can read", done == [dict(op="wrote", ok=True, name="")]
          and data["mod"] == "Agii's Euphoria" and data["version"] == "7.8.1" and "name" not in data
          and data["settings"] == dict(aftermath=0.65, anti_launch=True, blood_on=False, gun_damage=0.46, _r=1)
          and b"\n" not in body.replace(b"\r\n", b""))
    check("They come back just the same", "".join(ask(dict(op="restore"))[0]["cfg"]) == text)
    os.utime(file, (1_000_000_000, 1_000_000_000))
    ask(request("settings", text=text))
    check("No change, no write", file.stat().st_mtime == 1_000_000_000)
    ask(request("settings", text=text.replace("0.46", "0.4")))
    check("A change is written", json.loads(file.read_bytes())["settings"]["gun_damage"] == 0.4 and not list(home.glob("*.new")))
    file.write_text('{"mod": "Agii\'s Euphoria", "settings": {"gun_damage": 0,4}}', encoding="utf-8")
    ask(request("settings", text=text))
    check("A file that can't be read is put aside", (home / "settings.json.broken").is_file() and json.loads(file.read_bytes()))
    # saves
    names = ["Agnar", "50/50", "50?50", "CON", "com1", "dots...", "..\\..\\evil", "C:\\evil", 'say "hi"', "Agnar 2"]
    outside = {p for p in stage.parent.rglob("*") if home not in p.parents}
    ask(*[request("save", name=n, text=text.replace("0.46", f"0.{i + 11}")) for i, n in enumerate(names)])
    files = sorted(p.name for p in saves.iterdir())
    check("Every name gets its own file in the folder", len(files) == len(names) and "Agnar.json" in files
          and "CON.json" not in files and outside == {p for p in stage.parent.rglob("*") if home not in p.parents})
    back = look()
    check("And comes back under its own name", back == {n: text.replace("0.46", f"0.{i + 11}") for i, n in enumerate(names)})
    long = ";".join(f"setting_number_{i}=0.{i + 100}" for i in range(700))
    ask(request("save", name="Long", text=long))
    parts = [f for f in ask(dict(op="look")) if f["name"] == "Long"][0]["cfg"]
    check("A long one travels in pieces VISE takes", "".join(parts) == long and len(parts) == 5 and max(map(len, parts)) <= 4000)
    for n in names[1:] + ["Long"]:
        assert ask(request("delete", name=n)) == [dict(op="wrote", ok=True, name=n)]
    check("Deleted saves are put aside, not destroyed", list(look()) == ["Agnar"] and len(list((saves / "Deleted").iterdir())) == len(names))
    check("Deleting twice is fine", ask(request("delete", name="Long"))[0]["ok"])
    # files other people made
    def put(name, body):
        (saves / name).write_bytes(body if isinstance(body, bytes) else body.encode())
    head = '{"mod": "Agii\'s Euphoria", "name": "Friend", '
    put("Friend.json", "\ufeff" + head + '"settings": {"gun_damage": 0.3, "blood_on": true,}, }')
    put("Renamed.json", head + '"settings": {"gun_damage": 0.31}}')
    put("Old.ragdoll", '{"mod": "Agii\'s Euphoria", "format": 1, "version": "7.5.2", "name": "Old", "settings": "gun_damage=0.32;blood_on=true"}')
    put("Agnar.ragdoll", '{"mod": "Agii\'s Euphoria", "name": "Agnar", "settings": "gun_damage=0.99"}')
    put("Other mod.json", '{"mod": "Something else", "settings": {"gun_damage": 0.3}}')
    put("Typo.json", head + '"settings": {"gun_damage": 0.3 "blood_on": true}}')
    put("Deep.json", "[" * 60000)
    put("Deep 2.json", '{"a":' * 9000)
    put("Big.json", b" " * 70000)
    put("Empty.json", "")
    put("Binary.json", bytes(range(256)) * 20)
    put("Script.json", head + '"settings": "gun_damage=0.3\\"};os.execute()"}')
    put("Many.json", head + '"settings": {' + ",".join(f'"a{i}": 1' for i in range(5000)) + "}}")
    put("Odd.json", head + '"settings": {"gun_damage": "0.3", "blood on": 1, "a": null, "b": [1], "c": 1e999, "limb_damage": 0.2}}')
    put("Odd 2.json", head + '"settings": {"gun_damage": "0.3", "blood on": 1, "a": null, "b": [1], "limb_damage": 0.2}}')
    put("notes.txt", "hello")
    (saves / "Folder.json").mkdir()
    back = look()
    check("Good files are read: a BOM, a comma too many, a new file name, an old .ragdoll",
          back.pop("Friend") == "gun_damage=0.3;blood_on=true" and back.pop("Renamed") == "gun_damage=0.31"
          and back.pop("Old") == "gun_damage=0.32;blood_on=true" and back.pop("Agnar") == text.replace("0.46", "0.11"))
    check("Only numbers and switches get through", back.pop("Odd 2") == "limb_damage=0.2")
    check("Everything else is named, without settings", back == {n: "" for n in
          ("Other mod", "Typo", "Deep", "Deep 2", "Big", "Empty", "Binary", "Script", "Many", "Odd")})
    # taking over a file
    found = ask(dict(op="look"), dict(op="look"))[1]
    number = {f["name"]: f["id"] for f in found}
    ask(dict(op="look"), request("save", name="Old 2", text=text, id=number["Old"]), request("save", name="Friend", text=text, id=number["Friend"]))
    check("A file taken over gets its save's name", not (saves / "Old.ragdoll").exists() and (saves / "Old 2.json").is_file()
          and json.loads((saves / "Friend.json").read_bytes())["settings"]["aftermath"] == 0.65)
    ask(dict(op="look"), request("save", name="Typo", text=text))
    check("Writing over a file with a slip keeps that file", (saves / "Typo.json.broken").is_file() and look()["Typo"] == text)
    ask(request("delete", name="Agnar"))
    check("A deleted save's old .ragdoll goes with it", "Agnar" not in look())
    for i in range(60):
        put(f"Copy {i:02}.json", head + '"settings": {"gun_damage": 0.3}}')
    check("Forty files at most", len(ask(dict(op="look"))) == 41)
    # requests that make no sense, and a folder that can't be written
    before = sorted(str(p) for p in stage.rglob("*"))
    nonsense = ask("", "{", "[]", "null", '"look"', dict(op="run"), dict(op="save"), dict(op="save", name=5), dict(op=["save"]),
                   dict(op="delete"), "{" * 30000)
    check("Requests without sense do nothing", nonsense == [[]] * 11 and before == sorted(str(p) for p in stage.rglob("*")))
    shutil.rmtree(home)
    home.write_text("a file where the folder should be")
    check("A folder that can't be made is reported", ask(request("settings", text=text))[0]["ok"] is False
          and ask(request("save", name="Agnar", text=text))[0]["ok"] is False and look() == {})
    home.unlink()
    print(f"PASS  Settings and saves as files: {checks} checks")


def test_detector(stage: Path, vise: Path | None):
    def read(*mode):
        packet = json.loads(subprocess.check_output([stage / "host.exe", *mode], cwd=stage, timeout=10))
        assert packet.pop("files", None) is (None if mode else True), "The packet says whether files work"
        assert packet.pop("limbs", None) == (None if mode else "off"), "And how long bodies can be cut up"
        return packet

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
    assert read() == read("nofiles") == dict(installed=False, loaded=False, venues="")
    (mods / "fight_club.dll").touch()
    test_files(stage)
    print(subprocess.check_output([stage / "host.exe", "limbs"], cwd=stage, timeout=60).decode().strip())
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
