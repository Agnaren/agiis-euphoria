-- Boot the packaged script anew, keeping only the fake VISE store across reloads.
local function boot()
-- INSERT SCRIPT
    return { cfg = cfg, sv = Sv, menu = M, store = Store, state = S, keys = KEY_ORDER, defaults = DEFAULTS }
end

local passes = 0
local function check(label, value)
    assert(value, label)
    passes += 1
    print("PASS", label)
end

local function same(a, b)
    for k, v in a do if v ~= b[k] then return false end end
    for k, v in b do if v ~= a[k] then return false end end
    return true
end

local function get(k) return data[k] end
local function remove(k) data[k] = nil end
local function offline() error("storage offline") end
local function fresh(seed, overrides)
    data, callbacks = table.clone(seed or {}), {}
    vise.storage = {get = get, set = storeValue, remove = remove}
    for k, v in overrides or {} do vise.storage[k] = v end
    return boot()
end

local function saveNow(app)
    for _, row in app.menu.specs[app.menu.save_tab] do
        if row.label == "Save now" then
            row.fn()
            return app.state.note_text
        end
    end
    error("No Save now action")
end

local function waitSeconds(seconds)
    for _ = 1, seconds * 2 do callbacks.tick(0.5) end
end

local a = fresh()
callbacks.tick(0.1)
check("Fresh install saves a complete configuration", data.cfg_version == 10 and same(a.store.decode(data.cfg), a.cfg))
local seed = table.clone(data)
a.cfg.blood_on, a.cfg.enabled = false, false
check("Manual save confirms both false values", saveNow(a) == "Settings saved" and same(a.store.decode(data.cfg), a.cfg))
a = fresh(data)
check("Saved false values survive a reload", not a.cfg.blood_on and not a.cfg.enabled and not a.store.blocked)
-- Files from before 7.5.5 don't say how many settings they hold.
local NEW={"mount_fatal","hurt_s","drip_every","drip_for","missions","head_max",
    "rub_on","rub_min","rub_max","rub_head","pad_press",
    "hs_again","hs_ups_min","hs_ups_max","hs_out_min_s","hs_out_max_s","game_down","stab_down","late_limbs"} -- settings added after v7.5.2
local priorConfig=string.gsub(data.cfg,";_r=%d+;_n=%d+$","")
for _,k in NEW do priorConfig=string.gsub(priorConfig,k.."=[^;]+;","") end
priorConfig="head_mult=0.05;head_mult_on=true;"..priorConfig -- and two that are gone again
a=fresh({cfg_version=10,cfg=priorConfig})
callbacks.tick(0.1)
check("A pre-finisher v10 config keeps its switches and file",not a.store.blocked and not a.cfg.enabled
    and not a.cfg.blood_on and a.cfg.mount_fatal==0.1 and data.cfg==priorConfig)
a.cfg.mount_fatal=0
check("The nonfatal option saves",saveNow(a)=="Settings saved")
a=fresh(data)
check("Zero fatal chance survives reload",a.cfg.mount_fatal==0 and not a.store.blocked)
local partial=string.gsub(priorConfig,"gun_damage=[^;]+;","")
a=fresh({cfg_version=10,cfg=partial})
check("An older config still requires every pre-existing setting",a.store.blocked)

-- A later version adds a setting: a file saved by this one has to stay usable.
local saved=#a.keys+1 -- and the number of the standards they come from
check("The file says how many settings it holds",string.find(seed.cfg,";_n="..saved.."$")~=nil)
local beforeNew=string.gsub(string.gsub(seed.cfg,"gun_damage=[^;]+;",""),"_n=%d+","_n="..saved-1)
beforeNew=string.gsub(beforeNew,"blood_on=true","blood_on=false")
a=fresh({cfg_version=10,cfg=beforeNew})
check("A setting the file doesn't know yet starts at its default",not a.store.blocked and not a.cfg.blood_on
    and a.cfg.gun_damage==a.defaults.gun_damage)
a.cfg.gun_damage=1.5
check("And everything saves again",saveNow(a)=="Settings saved" and a.store.decode(data.cfg).gun_damage==1.5
    and string.find(data.cfg,";_n="..saved.."$")~=nil)
for _,cut in {string.sub(seed.cfg,1,#seed.cfg//2),string.gsub(seed.cfg,"gun_damage=[^;]+;",""),
    string.gsub(seed.cfg,"_n=%d+","_n=")} do
    a=fresh({cfg_version=10,cfg=cut})
    check("A cut-off file is never overwritten",a.store.blocked and saveNow(a)~="Settings saved" and data.cfg==cut)
end

-- Exercise the Save now menu callback, delayed retries and the last attempt on unload.
a = fresh(seed)
a.cfg.blood_on = not a.cfg.blood_on
local attempts = 0
vise.storage.set = function() attempts += 1 return false end
check("Explicit failure is visible", string.find(saveNow(a), "not saved", 1, true) and same(data, seed))
waitSeconds(4)
check("Retries wait five seconds", attempts == 1)
vise.storage.set = storeValue
waitSeconds(1)
check("Retry persists changes and confirms recovery", a.state.note_text == "Settings saved" and same(a.cfg, a.store.decode(data.cfg)))
a = fresh(seed)
a.menu.set_from_ui({k = "t", key = "blood_on"}, not a.cfg.blood_on)
vise.storage.set = offline
callbacks.tick(0.01)
check("Autosave survives a thrown write error", same(data, seed) and string.find(a.state.note_text, "not saved", 1, true))
vise.storage.set = storeValue
callbacks.unload()
check("Unload retries pending settings", same(a.cfg, a.store.decode(data.cfg)))

a = fresh(seed)
a.cfg.blood_on = not a.cfg.blood_on
vise.storage.set = function(k,v)
    storeValue(k, if v == seed.cfg then v else string.sub(v, 1, 10))
end
check("Short write restores previous live settings", saveNow(a) ~= "Settings saved" and same(data, seed))
vise.storage.set = function(k, v)
    storeValue(k, v)
    if k == "cfg" and v ~= seed.cfg then return false end
end
check("False after writing still triggers rollback", saveNow(a) ~= "Settings saved" and same(data, seed))
vise.storage.set = storeValue
data.cfg = "externally changed"
check("Refuse to overwrite a newer config", saveNow(a) ~= "Settings saved" and data.cfg == "externally changed")

for _, bad in {"", "blood_on=false", "blood_on=oops", seed.cfg .. ";blood_on=true", seed.cfg .. ";dangling", 77} do
    a = fresh({cfg_version = 10, cfg = bad})
    a.cfg.blood_on = false
    local msg = saveNow(a)
    waitSeconds(6)
    callbacks.unload()
    check("Protect unreadable or incomplete active config", a.store.blocked and msg ~= "Settings saved" and data.cfg == bad)
end
local future = {cfg_version = 11, cfg = seed.cfg, slot1 = "blood_on=false"}
a = fresh(future)
check("Protect a future version and its slots", a.store.blocked and saveNow(a) ~= "Settings saved"
    and not a.sv.save("New") and same(data, future))
local outOfRange = string.gsub(seed.cfg, "blood_amount=[^;]+", "blood_amount=999")
outOfRange = string.gsub(outOfRange, "menu_vk=[^;]+", "menu_vk=-999")
a = fresh({cfg_version = 10, cfg = outOfRange})
callbacks.tick(0.1)
check("Bound invalid settings in memory without changing the original", a.cfg.blood_amount == 3
    and a.cfg.menu_vk == a.defaults.menu_vk and data.cfg == outOfRange)
a = fresh(seed, {get = offline})
callbacks.tick(0.01)
check("Unavailable storage does not crash startup or overwrite settings", a.store.blocked and saveNow(a) ~= "Settings saved" and same(data, seed))
a = fresh({cfg_version = 10, enabled = false, blood_on = true}, {
    get = function(k) if k == "bleed_on" then error("bad read") end return data[k] end
})
check("Discard partially read legacy settings", a.store.blocked and same(a.cfg, a.defaults) and data.enabled == false)

-- Preset names and payloads must agree in memory and in the fake store.
a = fresh(seed)
vise.storage.set = function(k, v) if k ~= "save_names" then storeValue(k, v) end end
check("Ignored name write removes the new payload", not a.sv.save("A") and #a.sv.names == 0 and same(data, seed))
vise.storage.set = function(k, v) storeValue(k,v) if k == "save_names" then error("after write") end end
check("Throw after name write restores both keys", not a.sv.save("A") and #a.sv.names == 0 and same(data, seed))
vise.storage.set = storeValue
check("Add named preset", a.sv.save("A") and data.save_names == "A" and data["save:A"] ~= nil)
local named = table.clone(data)
a.cfg.blood_on = not a.cfg.blood_on
vise.storage.set = function(k,v) storeValue(k, if v == named[k] then v else "corrupt") end
check("Failed overwrite restores the original preset", not a.sv.save("a") and same(data, named))
vise.storage.set = storeValue
vise.storage.remove = function(k) remove(k) return false end
check("Failed deletion restores index, payload and menu", not a.sv.delete("A") and same(data, named) and a.sv.names[1] == "A")
vise.storage.remove = remove
vise.storage.set = function(k,v) if k ~= "save_names" then storeValue(k,v) end end
check("Failed deletion index leaves contents untouched", not a.sv.delete("A") and same(data, named))
vise.storage.set = storeValue
check("Overwrite uses the original capitalization", a.sv.save("a") and data["save:A"] ~= named["save:A"] and data["save:a"] == nil and #a.sv.names == 1)
check("Verified delete removes both menu row and payload", a.sv.delete("a") and #a.sv.names == 0 and data.save_names == "" and data["save:A"] == nil)
a = fresh(data)
check("Deleted save remains absent on reboot", #a.sv.names == 0 and a.sv.list_ok)

a = fresh(named)
local failNextRead = false
vise.storage.set = function(k, v)
    storeValue(k, v)
    if k == "save:B" then failNextRead = true end
end
vise.storage.get = function(k)
    if failNextRead then failNextRead = false error("readback failed") end
    return data[k]
end
check("Readback exception reverts preset creation", not a.sv.save("B") and same(data, named) and #a.sv.names == 1)
vise.storage.set = function(k,v) if k ~= "save_names" then storeValue(k,v) end end
vise.storage.remove = offline
check("Rollback waits if storage stops accepting removals", not a.sv.save("B") and #a.store.undo > 0 and #a.sv.names == 1)
check("Block a second edit during incomplete recovery", not a.sv.save("C") and data["save:C"] == nil)
vise.storage.set, vise.storage.remove = storeValue, remove
waitSeconds(5)
check("Recovery retries and restores the last good store", #a.store.undo == 0 and same(data, named))
data.save_names = "A|New"
check("Stale index cannot overwrite external additions", not a.sv.save("B") and data.save_names == "A|New")
a = fresh({["save:Hidden"] = "blood_on=true"})
check("An unlisted payload cannot be silently overwritten", not a.sv.save("Hidden") and data["save:Hidden"] == "blood_on=true")
a = fresh({save_names = "Save 2", ["save:Save 2"] = "blood_on=false"})
a.menu.ask_name()
check("Fallback naming uses the gap, avoiding Save 2", data["save:Save 2"] == "blood_on=false" and data["save:Save 1"] ~= nil)

-- Reject malformed presets entirely, including a valid assignment before a bad one.
a = fresh(named)
a.cfg.blood_on = true
local before = table.clone(a.cfg)
for _, bad in {"", "blood_on=false;bad", "blood_on=false;bleed_speed=NaN", "blood_on=false;bleed_speed=1e999",
    "blood_on=false;bleed_speed=true", "blood_on=bad", "blood_on=false;blood_on=true", "enabled=false", "unused=10"} do
    data["save:A"] = bad
    check("Bad preset leaves all active settings intact", not a.sv.load("A") and same(before, a.cfg))
end
data["save:A"] = "blood_on=false;blood_amount=900;enabled=false;menu_vk=88;retired_key=1;"
check("Older preset clamps sliders and preserves protected keys", a.sv.load("A") and not a.cfg.blood_on
    and a.cfg.blood_amount == 3 and a.cfg.enabled == before.enabled and a.cfg.menu_vk == before.menu_vk)
callbacks.tick(0.1)
a = fresh(data)
check("Loaded settings persist across a reload", not a.cfg.blood_on and a.cfg.blood_amount == 3)

-- Older v6 slots are removed only once their replacements are verified.
local old = "blood_on=false;blood_amount=1.500"
a = fresh({slot1 = old})
check("Migrate a legacy slot and reload its settings", data.slot1 == nil and data.save_names == "Slot 1"
    and data["save:Slot 1"] == old and a.sv.load("Slot 1") and not a.cfg.blood_on)
a = fresh({slot1 = old, save_names = "slot 1", ["save:slot 1"] = "blood_on=true"})
check("Preserve both colliding slots", data.slot1 == old and data["save:slot 1"] == "blood_on=true" and #a.sv.names == 1)
a = fresh({slot1 = old}, {remove = function(k) if k == "slot1" then return false end remove(k) end})
check("Rollback when source slot cannot be removed", same(data, {slot1 = old}) and #a.sv.names == 0)
a = fresh({slot1 = old}, {set = function(k,v) if k == "save_names" then return false end storeValue(k,v) end})
check("Migration preserves legacy slot when index fails", same(data, {slot1 = old}) and #a.sv.names == 0)
a = fresh({slot1 = "broken", slot2 = old})
check("Keep a malformed slot and migrate its valid neighbor", data.slot1 == "broken" and data.slot2 == nil and data.save_names == "Slot 2")
a = fresh({slot1 = "enabled=false;menu_vk=1"})
check("Keep slots with no usable preset settings", data.slot1 ~= nil and data.save_names == nil)
local list = {}
for i = 1, 12 do list[i] = "Test " .. i end
local full = {save_names = table.concat(list, "|"), slot1 = old}
for _, name in list do full["save:" .. name] = old end
a = fresh(full)
check("All twelve names and the original slot survive a full list", #a.sv.names == 12 and not a.sv.save("Extra") and same(data, full))
for _, raw in {"A||B", "A|a", full.save_names .. "|13", 42, "A|B;C"} do
    local damaged = {save_names = raw, slot1 = old}
    a = fresh(damaged)
    check("Bad index blocks new saves and migration", not a.sv.list_ok and not a.sv.save("C") and same(data, damaged))
end

-- A 256-entry store needs temporary room for the combined config and version.
local function cappedSet(k, v)
    local count = 0
    for _ in data do count += 1 end
    if data[k] == nil and count >= 256 then return false end
    storeValue(k,v)
end
local legacy = {save_names = "Older", ["save:Older"] = old}
for i = 1, 254 do
    local k = a.keys[i]
    legacy[k] = a.defaults[k]
end
legacy.blood_on = false
a = fresh(legacy, {set = function(k,v)
    if k == "cfg_version" then return false end
    return cappedSet(k,v)
end})
callbacks.tick(0.1)
check("Full store version failure restores every legacy key", same(legacy, data) and #a.store.undo == 0)
vise.storage.set = cappedSet
waitSeconds(5)
check("Mixed full store converts and keeps presets", data.cfg_version == 10 and data.cfg ~= nil and data.blood_on == nil
    and not a.store.decode(data.cfg).blood_on and data.save_names == "Older" and data["save:Older"] == old)
a = fresh(data)
check("Migrated config reopens", not a.store.blocked and not a.cfg.blood_on and a.sv.names[1] == "Older")

local perKey = {cfg_version = 10}
for i = 1, 255 do
    local k = a.keys[i]
    perKey[k] = a.defaults[k]
end
perKey.enabled = false
a = fresh(perKey, {set = cappedSet})
callbacks.tick(0.1)
check("Full store with existing version needs only one temporary slot", data.cfg_version == 10
    and data.enabled == nil and not a.store.decode(data.cfg).enabled)

local older = {cfg = "blood_on=false", cfg_version = 9, corpse_slide = true}
a = fresh(older, {set = function(k,v) if k == "cfg_version" then error("full") end storeValue(k,v) end})
callbacks.tick(0.1)
check("No early version bump or stale key cleanup", same(data, older))
vise.storage.set = storeValue
waitSeconds(5)
check("Only verified update removes stale keys", data.cfg_version == 10 and data.corpse_slide == nil and not a.store.decode(data.cfg).blood_on)
print(passes, "storage checks passed")
