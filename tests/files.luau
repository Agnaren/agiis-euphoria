-- Settings and saves as files. The plugin is played by a small stand-in with a folder in memory; the real
-- one has its own test (tools/native_build.py). Both follow the same rules.
local function boot()
-- INSERT SCRIPT
    return {cfg=cfg,S=S,M=M,Sv=Sv,C=C,K=K,Store=Store,serialize=serialize,DEFAULTS=DEFAULTS}
end
local passed = 0
local function check(name, ok)
    assert(ok, name)
    passed += 1
    print("PASS", name)
end
local ASK, ANSWER, DETECTOR = "agiis_euphoria.files.v1", "agiis_euphoria.files.answer.v1", "agiis_euphoria.detector.v1"
local folder, settings -- file name -> {name=, text=}, and settings.json's text
local waiting, answers, sent, logs, most
local broken = false

local function cut(text)
    local list = {}
    for i = 1, #text, 4000 do table.insert(list, string.sub(text, i, i + 3999)) end
    return list
end
local function handle(p)
    local text = table.concat(p.cfg or {})
    if p.op == "look" then
        local files = {}
        for file in folder do table.insert(files, file) end
        table.sort(files)
        answers.found = files
        for i, file in files do
            table.insert(answers, {op="file", id=i, name=folder[file].name, cfg=cut(folder[file].text)})
        end
        table.insert(answers, {op="looked", id=#files, name="", cfg={}})
        return
    elseif p.op == "restore" then
        table.insert(answers, {op="settings", id=0, name="", cfg=cut(settings or "")})
        return
    elseif not broken and p.op == "settings" then settings = text
    elseif not broken and p.op == "save" then
        if p.id then folder[answers.found[p.id]] = nil end
        folder[p.name..".json"] = {name=p.name, text=text}
    elseif not broken and p.op == "delete" then folder[p.name..".json"] = nil end
    table.insert(answers, {op="wrote", ok=not broken, name=p.name or ""})
end
local function start(plugin)
    callbacks, calls, replies = {}, {}, {}
    waiting, answers, sent, logs, most = {}, {}, {}, {}, 0
    vise.native.available = function() return true end
    vise.input.is_down, vise.input.just_pressed = no, no
    vise.storage.set = storeValue
    vise.storage.get = function(k) return data[k] end
    vise.storage.remove = function(k) data[k] = nil end
    vise.log = function(s) table.insert(logs, s) end
    vise.events = {on=function(name, fn) callbacks[name] = fn return 1 end, emit=function(name, p)
        if name == "agiis_euphoria.pause.state.v1" then return 1 end
        assert(name == ASK and p.version == "7.6.4" and #waiting == 0, "One request a tick")
        for _, piece in p.cfg or {} do assert(type(piece) == "string" and #piece <= 4096, "VISE takes 4 KB at most") end
        table.insert(waiting, p)
        table.insert(sent, p.op)
        return 1
    end}
    local a = boot()
    if plugin ~= false then callbacks[DETECTOR]({installed=false, loaded=false, venues="", files=true}) end
    return a
end
local function tick(n)
    for _ = 1, n or 1 do
        callbacks.tick(0.1)
        if #answers > 0 then callbacks[ANSWER](table.remove(answers, 1))
        elseif #waiting > 0 then
            handle(table.remove(waiting, 1))
            if #answers > 0 then callbacks[ANSWER](table.remove(answers, 1)) end
        end
    end
end
local function count(t) local n = 0 for _ in t do n += 1 end return n end
local function press(a, label)
    for _, tab in a.M.specs do
        for _, spec in tab do if spec.label == label then spec.fn() a.M.run_actions() return end end
    end
    error("Missing action "..label)
end

do -- a first start, then everyday use
    data, folder, settings = {}, {}, nil
    local a = start()
    tick(20)
    check("A first start writes the settings as they are", settings == a.serialize() and count(folder) == 0
        and a.C.files.info() == "mods/AgiisEuphoria" and a.S.note_text == "")
    a.cfg.blood_amount = 0.75
    a.M.after_load("changed")
    tick(40)
    check("A change ends up in the file", settings == a.serialize() and string.find(settings, "blood_amount=0.75", 1, true) ~= nil)
    a.Sv.save("Agnar")
    a.Sv.save("Night")
    tick(10)
    check("Every save has its file", count(folder) == 2 and folder["Agnar.json"].text == data["save:Agnar"]
        and folder["Night.json"].text == data["save:Night"])
    a.cfg.blood_amount = 0.5
    a.Sv.save("night")
    a.Sv.delete("Agnar")
    tick(10)
    check("Saving over one and deleting one follows", count(folder) == 1 and folder["Night.json"].text == data["save:Night"]
        and string.find(data["save:Night"], "blood_amount=0.5;", 1, true) ~= nil)
    for _ = 1, 3 do
        a = start()
        tick(30)
        assert(#a.Sv.names == 1 and count(folder) == 1 and a.S.note_text == "")
    end
    check("Starting again changes nothing and says nothing", settings == a.serialize())
    check("The log says where they are", string.find(table.concat(logs, "\n"), "files: 1 saves in mods/AgiisEuphoria/Saves, 0 new, 0 unreadable", 1, true) ~= nil)
end
do -- files from other people
    data, folder, settings = {}, {}, nil
    local a = start()
    tick(20)
    a.Sv.save("Agnar")
    tick(10)
    local mine = data["save:Agnar"]
    folder["Friend.json"] = {name="Friend", text="gun_damage=0.3;blood_on=false;from_the_future=5;_r=1"}
    press(a, "Look for new files")
    tick(20)
    check("A new file is a new save", #a.Sv.names == 2 and a.S.note_text == "New save from a file: Friend"
        and data["save:Friend"] == "blood_on=false;gun_damage=0.3;_r=1")
    local row = false
    for _, spec in a.M.specs[a.M.save_tab] do row = row or spec.label == "Friend" end
    check("It's in the menu", row)
    a.Sv.load("Friend")
    check("And loads", a.cfg.gun_damage == 0.3 and a.cfg.blood_on == false)
    folder["Agnar.ragdoll"] = {name="Agnar", text="gun_damage=0.31"}
    a = start()
    tick(40)
    check("The same name with other settings comes in next to ours", #a.Sv.names == 3 and a.Sv.names[3] == "Agnar 2"
        and data["save:Agnar"] == mine and data["save:Agnar 2"] == "gun_damage=0.31;_r=0")
    check("And both have their own file", folder["Agnar.json"].text == mine and folder["Agnar 2.json"].text == "gun_damage=0.31;_r=0"
        and folder["Agnar.ragdoll"] == nil and a.S.note_text == "New save from a file: Agnar 2")
    folder["Agnar 2.json"].text = "gun_damage=0.32;_r=1"
    folder["Third.json"] = {name="Third", text="gun_damage=0.33;_r=1"}
    press(a, "Look for new files")
    tick(40)
    check("One changed by hand too, with the next number", a.Sv.index("Agnar 3") and a.Sv.index("Third") and #a.Sv.names == 5
        and a.S.note_text == "2 new saves from files" and data["save:Agnar 3"] == "gun_damage=0.32;_r=1"
        and folder["Agnar 2.json"].text == "gun_damage=0.31;_r=0")
    press(a, "Look for new files")
    tick(40)
    check("Nothing new says so", a.S.note_text == "No new files in mods/AgiisEuphoria/Saves" and #a.Sv.names == 5)
    folder["Shopping.json"] = {name="Shopping", text=""}
    folder["Virus.json"] = {name="Virus", text="gun_damage=1);os.exit("}
    a.S.note_text = ""
    a = start()
    tick(40)
    check("What isn't ours stays out, quietly at the start", #a.Sv.names == 5 and a.S.note_text == ""
        and folder["Shopping.json"].text == "" and folder["Virus.json"] ~= nil)
    press(a, "Look for new files")
    press(a, "Look for new files")
    tick(40)
    check("And is named when you look", a.S.note_text == "Can't read Shopping: no settings of this mod in it")
    folder["Wild.json"] = {name="A name|that;is=far too long for the menu", text="gun_damage=900;_r=1"}
    press(a, "Look for new files")
    tick(40)
    check("Long and odd names are cut to fit", a.Sv.names[6] == "A namethatisfar too" or #a.Sv.names[6] <= 20)
    a.Sv.load(a.Sv.names[6])
    check("Values past the sliders are held back", a.cfg.gun_damage <= 2)
end
do -- a full list
    data, folder, settings = {}, {}, nil
    local a = start()
    tick(20)
    for i = 1, a.K.MAX_SAVES do assert(a.Sv.save("Save "..i)) end
    tick(30)
    check("A full list has a file each", count(folder) == a.K.MAX_SAVES)
    folder["Friend.json"] = {name="Friend", text="gun_damage=0.3;_r=1"}
    folder["Save 3.json"] = {name="Save 3", text="gun_damage=0.34;_r=1"}
    press(a, "Look for new files")
    tick(60)
    check("No room: nothing is lost", a.S.note_text == "No room for Save 13: delete a save, then look again" and #a.Sv.names == a.K.MAX_SAVES
        and folder["Friend.json"].text == "gun_damage=0.3;_r=1" and folder["Save 3.json"].text == "gun_damage=0.34;_r=1")
    a.Sv.delete("Save 1")
    a.Sv.delete("Save 2")
    press(a, "Look for new files")
    tick(60)
    check("With room they come in", a.Sv.index("Friend") and a.Sv.index("Save 2") and #a.Sv.names == a.K.MAX_SAVES
        and data["save:Save 2"] == "gun_damage=0.34;_r=1" and folder["Save 3.json"].text == data["save:Save 3"])
end
do -- VISE's folder was deleted, ours is still there
    data, folder, settings = {}, {}, nil
    local a = start()
    tick(20)
    a.cfg.gun_damage, a.cfg.log_hits, a.cfg.menu_vk = 0.27, true, 0x72
    a.M.after_load("changed")
    a.Sv.save("Agnar")
    tick(40)
    local before, save = settings, data["save:Agnar"]
    data = {}
    a = start()
    tick(40)
    check("Settings and saves come back, the menu key too", a.cfg.gun_damage == 0.27 and a.cfg.log_hits and a.cfg.menu_vk == 0x72
        and settings == before and data["save:Agnar"] == save and a.S.note_text == "New save from a file: Agnar")
    check("And are stored again", string.find(data.cfg, "gun_damage=0.27", 1, true) ~= nil)
    settings = "gun_damage=0.9;_r=1"
    a = start()
    tick(40)
    check("With settings of our own the copy never decides", a.cfg.gun_damage == 0.27 and settings == before)
end
do -- trouble
    data, folder, settings = {}, {}, nil
    local a = start(false)
    tick(30)
    check("Without the plugin nothing is sent", #sent == 0 and a.C.files.info() == "Starting")
    a.Sv.save("Agnar")
    tick(60)
    check("Saves work as before, the menu says what's missing", data["save:Agnar"] and a.C.files.info() == "Plugin missing" and #sent == 0)
    press(a, "Look for new files")
    check("And the button too", string.find(a.S.note_text, "plugins/AgiisCompatibility.asi", 1, true) ~= nil)
    callbacks[DETECTOR]({installed=true, loaded=true, venues=""})
    tick(5)
    check("An older plugin is no plugin for this", #sent == 0)
    broken = true
    a = start()
    tick(60)
    check("A folder that can't be written is said once", a.C.files.info() == "Can't write files" and data["save:Agnar"] and count(folder) == 0)
    local lines = 0
    for _, s in logs do if string.find(s, "can't write in mods/AgiisEuphoria", 1, true) then lines += 1 end end
    check("Once in the log", lines == 1)
    broken = false
    a.cfg.gun_damage = 0.4
    a.M.after_load("changed")
    tick(40)
    check("And it goes on when it works again", a.C.files.info() == "mods/AgiisEuphoria" and settings == a.serialize())
    callbacks[ANSWER]("nonsense")
    callbacks[ANSWER]({op="file"})
    callbacks[ANSWER]({op="file", name=5, cfg={1, 2}})
    callbacks[ANSWER]({op="settings", cfg={"gun_damage=1"}})
    tick(8)
    check("Answers without sense change nothing", a.cfg.gun_damage == 0.4 and #a.Sv.names == 1)
end
do -- a full storage of real saves
    data, folder, settings = {}, {}, nil
    local a = start()
    local size = 0
    for i = 1, a.K.MAX_SAVES do a.Sv.save("Save "..i) end
    tick(60)
    for k, v in data do size += #k + #tostring(v) + 6 end
    check(string.format("Twelve saves and the settings fit in VISE's 64 KB (%d)", size), size < 60000)
end
print(passed, "settings file checks passed")
