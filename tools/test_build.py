"""Build the Agii's Euphoria release ZIP and check the packaged files."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import native_build

MAIN = "agiis_euphoria.luau"
LIB = "lib/agiis_euphoria_reactions.luau"
COMPAT = "lib/agiis_euphoria_compat.luau"
SCRIPTS = (MAIN, LIB, COMPAT)
VERSION = "7.6.4"
LIMIT = 262_144


def run(*args):
    # The Luau CLI can't resolve require() across drives, so start next to the script.
    folder = Path(args[1]).parent if len(args) == 2 and Path(args[1]).is_file() else None
    subprocess.run(args, check=True, cwd=folder)


def cli(name: str) -> str:
    path = shutil.which(name, path=os.environ.get("LUAU_BIN"))
    if not path:
        sys.exit(f"Missing {name}. Set LUAU_BIN to the directory of the Luau CLI tools.")
    return path


def package(dest: Path, stage: Path) -> None:
    for path in (ROOT / "source/native/compat.cpp", ROOT / "README.txt"):
        if VERSION not in path.read_text(encoding="utf-8"):
            sys.exit(f"Wrong release version in {path.name}")
    with zipfile.ZipFile(dest, "w", compression=zipfile.ZIP_DEFLATED) as archive:
        for name in SCRIPTS:
            body = (ROOT / "source" / name).read_bytes()
            if f'"{VERSION}"'.encode() not in body:
                sys.exit(f"Wrong release version in {name}")
            crlf = body.replace(b"\r\n", b"\n").replace(b"\n", b"\r\n")
            if max(len(body), len(crlf)) > LIMIT:
                sys.exit(f"{name} exceeds the VISE source limit with LF or CRLF")
            print(f"{name}: {len(body):,} bytes, {LIMIT-len(body):,} free ({LIMIT-len(crlf):,} with CRLF)", flush=True)
            archive.writestr("scripts/" + name, body)
        archive.write(ROOT / "README.txt", "README.txt")
        archive.write(ROOT / "LICENSE.txt", "LICENSE.txt")
        archive.write(stage / native_build.PLUGIN, native_build.PLUGIN)
        archive.write(ROOT / "third_party/vise/LICENSE.txt", native_build.LICENSE)


def exercise(scripts: Path, vise: Path | None, packet: dict) -> None:
    exe = cli("luau")
    source = (scripts / MAIN).read_bytes()
    run(cli("luau-compile"), "--null", *(scripts / name for name in SCRIPTS))
    harness = (ROOT / "tests" / "regression.luau").read_bytes()
    header, marker, tests = harness.partition(b"-- INSERT SCRIPT")
    if not marker:
        sys.exit("Missing script insertion marker")
    test = scripts / "offline.luau"
    # These modules populate shared tables at startup. Check all named calls
    # against the actual installed methods, including paths rarely hit in tests.
    methods = set()
    for name in SCRIPTS:
        code = (scripts / name).read_text(encoding="utf-8")
        code = re.sub(r"--[^\n]*", "", code)
        methods.update(re.findall(
            r"\b(?:N|P|T|H|W|Fx|B|F|Car|U|Scan|Pn|Lab|M|Sv|Rx|Wp|Fl|Rl|Nl|Pd|C)\.\w+(?=\s*\()", code))
    links = "".join(f'assert(type({name}) == "function", "Missing method {name}")\n'
                    for name in sorted(methods))
    test.write_bytes(header + source + b"\n" + links.encode() + tests)
    run(exe, test)
    print(f"PASS  {len(methods)} shared methods resolved at startup", flush=True)

    # Recreate the mod's local state for each simulated reload. Only the
    # in-memory VISE storage table can survive between boots.
    for suite in ("pause", "storage", "health_handoff", "compat", "finisher", "tracking", "animations", "hits",
                  "files", "reactions", "controller", "standby", "finder", "headwound", "brawl"):
        scenarios = (ROOT / "tests" / (suite + ".luau")).read_bytes()
        if scenarios.count(marker) != 1:
            sys.exit(f"Missing {suite} test insertion marker")
        prefix = b""
        if suite in ("compat", "finisher"):
            prefix = ("local detectorRows = " + json.dumps(packet["venues"]) + "\n").encode()
        test.write_bytes(header + prefix + scenarios.replace(marker, source))
        run(exe, test)

    # VISE supplies the module search path. Limit this shim to the CLI harness.
    told = b'''
local shown, logged = {}, {}
vise.log = function(s) table.insert(logged, s) end
vise.native.available = function() return true end
vise.ui.draw_rect = ignore
vise.ui.draw_text = function(_, _, s) table.insert(shown, s) end
local function boot(script)
    script()
    assert(callbacks.hud and not callbacks.tick and not callbacks.unload and not callbacks.menu and next(data) == nil)
    callbacks.hud()
    assert(string.find(shown[1], "can't start: scripts/lib/agiis_euphoria_FILE.luau", 1, true))
    assert(string.find(shown[2], "scripts and plugins", 1, true) and string.find(logged[1], shown[1], 1, true))
    for _ = 1, 13000 do callbacks.hud() end
    local n = #shown
    callbacks.hud()
    assert(n > 2 and #shown == n, "The message stays on the screen for good")
end
'''
    for name, module in [("missing", b'error("absent")'), ("mismatched", b'return {version="old", install=function() end}')]:
        test.write_bytes(header + b"\nlocal function require() " + module + b" end\n" + told.replace(b"FILE", b"reactions")
                         + b"boot(function()\n" + source + b"\nend)\n")
        run(exe, test)
        print(f"PASS  {name} library: nothing starts, and the screen says which file and what to do", flush=True)

    for label, module in [("missing", b'error("absent")'), ("old", b'return {version="old",install=function() end}')]:
        test.write_bytes(header + b'\nlocal baseRequire=require\n'
                         + b'local function require(n) if n=="agiis_euphoria_compat" then ' + module
                         + b' else return baseRequire(n) end end\n' + told.replace(b"FILE", b"compat")
                         + b'boot(function()\n' + source + b'\nend)\n')
        run(exe, test)
        print(f"PASS  {label} compatibility library: nothing starts, and the screen says so", flush=True)

    if vise is None:
        print("VISE native validation and actual UI kit checks skipped. Use --vise to include them.")
        return

    # These copies never enter the archive. The VISE validator uses scripts/lib
    # to resolve require() calls, and the CLI needs relative names in its copies.
    for file in (vise / "scripts" / "lib").glob("ui_kit*.luau"):
        body = file.read_bytes().replace(b'require("ui_kit', b'require("./ui_kit')
        (scripts / "lib" / file.name).write_bytes(body)
    validator = vise / "scripts" / "validate-luau-scripts.py"
    if not validator.exists():
        validator = vise / "tools" / validator.name
    run(sys.executable, "-I", "-B", validator,
        "--strict", *(scripts / name for name in SCRIPTS))
    test.write_bytes(header + b'\nlocal function require(name) return cliRequire("./lib/" .. name) end\n'
                     + b'vise.log = print\n' + source + b'''
assert(UI and M.page and M.page.tabs[M.save_tab], "VISE UI failed to initialize")
for _,tab in M.page.tabs do assert(tab.name~="Compatibility", "Manual compatibility tab remains") end
local main = M.page.tabs[1].list
local specs = M.specs[1]
assert(specs[1].key=="enabled" and specs[3].id=="compat_clubs" and specs[4].id=="compat_state"
    and specs[5].id=="compat_area" and specs[7].id=="watch","Status must be visible below Mod on")
local function walk(dir)
    local visited, before = {}, main.selected
    for _=1,#specs do
        main:_move(dir)
        local index=main.selected
        visited[index]=true
        if specs[index].k=="i" then
            local row=main.rows[index]
            assert(row.badge==M.info_text(specs[index].id) and row.on_select==nil)
            main:_activate(row)
            main:_change(row,dir)
            assert(row.badge==M.info_text(specs[index].id))
        end
        if index==before then break end
    end
    assert(main.selected==before)
    for i,spec in specs do
        if spec.k~="h" then assert(visited[i], "Unreachable Main row: "..spec.label) end
    end
end
walk(1)
walk(-1)
local priorEnabled,priorCount = cfg.enabled,S.count
cfg.enabled,S.count=false,7
M.refresh_info()
assert(main.rows[4].badge=="Mod off" and main.rows[7].badge=="7")
cfg.enabled,S.count=priorEnabled,priorCount
M.refresh_info()
print("PASS  Main moves both ways beyond Log hits, all data rows read-only and live")
local shots = M.page.tabs[2].list
local function damage_row(label)
    for _,row in shots.rows do if row.label==label then return row end end
    error("Missing Shots control "..label)
end
local body,limb=damage_row("Body shot damage"),damage_row("Arm/leg damage")
assert(body.value==46 and limb.value==38 and body.step==1 and limb.step==1)
shots:_change(body, 1)
shots:_change(limb, -1)
assert(cfg.gun_damage==0.47 and cfg.limb_damage==0.37)
shots:_activate(damage_row("Standard shot damage"))
M.run_actions()
assert(body.value==46 and limb.value==38 and cfg.gun_damage==0.46 and cfg.limb_damage==0.38)
print("PASS  Shots sliders and shortcut work in the installed UI kit")
assert(callbacks.tick and callbacks.hud and callbacks.unload)
callbacks.tick(1/60)
assert(Sv.save("Offline") and Sv.load("Offline"))
local prior = data["save:Offline"]
vise.storage.remove = function() return false end
assert(not Sv.delete("Offline") and Sv.names[1] == "Offline" and data.save_names == "Offline")
assert(data["save:Offline"] == prior)
vise.storage.remove = function(k) data[k] = nil end
assert(Sv.delete("Offline") and #Sv.names == 0)
callbacks.unload()
print("PASS  Installed UI kit built", #M.page.tabs, "tabs, updated save rows and unloaded")
''')
    run(exe, test)
    notices = (ROOT / "tests" / "notifications.luau").read_bytes()
    if notices.count(marker) != 1:
        sys.exit("Missing notification test insertion marker")
    test.write_bytes(header + b'\nlocal function require(name) return cliRequire("./lib/" .. name) end\n'
                     + notices.replace(marker, source))
    run(exe, test)


def publish(candidate: Path, dest: Path) -> None:
    # On Windows, moving a file out of a private TemporaryDirectory keeps
    # its restricted permissions. Create the final copy in the output folder
    # to inherit that folder's permissions, then replace the ZIP atomically.
    fd, name = tempfile.mkstemp(dir=dest.parent, prefix=".euphoria-", suffix=".tmp")
    pending = Path(name)
    try:
        with os.fdopen(fd, "wb") as target, candidate.open("rb") as source:
            shutil.copyfileobj(source, target)
        pending.replace(dest)
    finally:
        pending.unlink(missing_ok=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--vise", type=Path, help="Path containing scripts/lib, profiles and tools")
    parser.add_argument("--output", type=Path, default=ROOT.parent / f"Agiis-Euphoria-v{VERSION}.zip")
    args = parser.parse_args()
    dest = args.output.resolve()
    if dest.suffix.lower() != ".zip":
        sys.exit("Choose a .zip output file")
    dest.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dest.parent) as temp:
        stage = Path(temp)
        candidate = stage / dest.name
        # Evaluate the real menu in the mock host to include computed rows and defaults.
        shutil.copytree(ROOT / "source/lib", stage / "lib")
        header = (ROOT / "tests/regression.luau").read_bytes().split(b"-- INSERT SCRIPT")[0]
        generator = stage / "pause_rows.luau"
        generator.write_bytes(header + (ROOT / "source" / MAIN).read_bytes() + b"\n"
                              + (ROOT / "tools/pause_rows.luau").read_bytes())
        rows = subprocess.check_output([cli("luau"), generator], cwd=stage)
        (stage / "pause_rows.inc").write_bytes(rows)
        native_build.compile_detector(stage)
        package(candidate, stage)
        with zipfile.ZipFile(candidate) as z:
            expected = {"scripts/" + name for name in SCRIPTS} | {
                "LICENSE.txt", "README.txt", native_build.PLUGIN, native_build.LICENSE}
            if z.testzip() or set(z.namelist()) != expected:
                sys.exit("Unexpected ZIP contents")
            z.extractall(stage)
        packet = native_build.test_detector(stage, args.vise)
        exercise(stage / "scripts", args.vise, packet)
        publish(candidate, dest)
    print("Verified", dest)


if __name__ == "__main__":
    main()
