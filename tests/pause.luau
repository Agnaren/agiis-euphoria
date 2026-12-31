local handlers, snapshot = {}, nil
vise.events = {
    on = function(name, fn) handlers[name] = fn return 1 end,
    emit = function(name, payload)
        if name == "agiis_euphoria.pause.state.v1" then snapshot = payload end
    end,
}
data.cfg = "menu_vk=112;enabled=true;"
-- INSERT SCRIPT
assert(cfg.menu_vk==0)
callbacks.tick(0.02)
assert(snapshot.enabled==1 and snapshot.gun_damage==46)
local change = handlers["agiis_euphoria.pause.edit.v1"]
change({enabled=0, gun_damage=47, missions=2, menu_vk=112})
callbacks.tick(0.02)
assert(cfg.enabled==false and cfg.gun_damage==0.47 and cfg.missions==3 and cfg.menu_vk==0)
assert(snapshot.enabled==0 and snapshot.gun_damage==47 and snapshot.missions==2)
assert(data.cfg:find("gun_damage=0.47",1,true))
change({enabled=2, gun_damage=-999, missions=3})
assert(cfg.enabled==false and cfg.gun_damage==0.47 and cfg.missions==3)
print("PASS  Pause settings update, persist and reject invalid values")
