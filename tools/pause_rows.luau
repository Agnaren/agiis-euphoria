-- Run after the real script in the offline harness, with empty storage.
local function quote(s)
    s = (s or ""):gsub("%*%*", ""):gsub("%c", " "):sub(1,255)
    return '"' .. s:gsub("\\","\\\\"):gsub('"','\\"') .. '"'
end
local seen = {}
for _, tab in TABS do
    local section = tab[1]
    for _, sp in tab[2] do
        if sp.k == "h" then section = sp.label end
        if not sp.key then continue end
        assert(sp.key:match("^[%w_]+$") and not seen[sp.key], sp.key)
        seen[sp.key] = true
        local kind, value, options = "BOOL", if cfg[sp.key] then 1 else 0, {}
        if sp.k == "s" then
            kind = if sp.step%1==0 and sp.lo%1==0 and sp.hi%1==0 then "INT" else "FLOAT"
            value = M.ui_value(sp)
        elseif sp.k == "c" then
            kind, value = "LIST", M.choice_index(sp)-1
            for _, label in sp.options do table.insert(options,quote(label)) end
            assert(#options>0 and #options<=128)
        end
        print("{" .. table.concat({quote(tab[1]),quote(section),quote(sp.key),quote(sp.label),
            quote(sp.desc),"VISE_SETTINGS_ROW_"..kind,value,sp.lo or 0,sp.hi or 1,sp.step or 1,
            "{"..table.concat(options,",").."}"},",") .. "},")
    end
end
