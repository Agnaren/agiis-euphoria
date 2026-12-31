-- The menu on a loader that can't show VISE's menu pictures (the PS5 ones): drawn in VISE's overlay, still readable.
local player=string.rep("p",16)
vise.events={on=function(name,fn) callbacks[name]=fn return 1 end}
vise.log=function(message) if string.find(message,"failed",1,true) then print(message) end end
vise.native.available=function() return true end
replies["PLAYER::PLAYER_PED_ID"]=function() return player end
replies["PLAYER::_GET_CURRENT_PLAYER_ID"]=function() return 99 end
replies["ENTITY::DOES_ENTITY_EXIST"]=function() return true end
replies["ENTITY::GET_ENTITY_COORDS"]=function() return -1169,1236,4 end
replies["CAMERA::IS_GAMEPLAY_CAM_RENDERING"]=function() return true end
local huds={}
vise.ui.on_hud=function(fn) table.insert(huds,fn) end
local VW,VH=3840,2160
local WIDER=1.25 -- the overlay's letters are wider than the menu's
local seen={}
local ui=vise.ui
ui.viewport_size=function() return VW,VH end
ui.draw_rect=function(x,y,w,h,r,g,b,a,round) table.insert(seen,{"rect",x,y,w,h,r,g,b,a,round}) end
ui.draw_rect_gradient=function(x,y,w,h,r,g,b,a,r2,g2,b2,a2,way) table.insert(seen,{"fade",x,y,w,h,r,g,b,a,a2,way}) end
ui.draw_text=function(x,y,s,r,g,b,a) table.insert(seen,{"text",x,y,s,r,g,b,a,16,0}) end
ui.draw_text_px=function(x,y,s,px,r,g,b,a,weight,align) table.insert(seen,{"text",x,y,s,r,g,b,a,px,align}) end
local kitWidth
ui.measure_text_px=function(s,px) return kitWidth(s,px)*WIDER,px end
ui.measure_text=function(s) return #s*7,16 end
-- INSERT SCRIPT
local passed=0
local function check(label,ok)
    assert(ok,label)
    passed+=1
    print("PASS",label)
end
assert(UI and M.page)
local draw=UI.draw
kitWidth=function(s,px) return draw.measure(s,px*30/37,"plain") end
draw.use("overlay")
draw.set_screen(1920,1080) -- not the overlay's own size: the menu has to follow the overlay
local function tick(n) for _=1,n or 1 do callbacks.tick(0.1) end end
local function paint()
    table.clear(seen)
    for _,fn in huds do fn() end
end
local function light(r,g,b)
    local function f(v) return if v<=0.03928 then v/12.92 else ((v+0.055)/1.055)^2.4 end
    return 0.2126*f(r)+0.7152*f(g)+0.0722*f(b)
end
-- what's behind a point when the piece at `upto` is drawn
local function behind(upto,x,y)
    local r,g,b=0.5,0.5,0.5
    for i=1,upto-1 do
        local p=seen[i]
        if p[1]~="text" and x>=p[2] and x<=p[2]+p[4] and y>=p[3] and y<=p[3]+p[5] then
            local a=p[9]
            if p[1]=="fade" then
                local t=if p[11]==1 then (y-p[3])/p[5] else (x-p[2])/p[4]
                a=p[9]+(p[10]-p[9])*t
            end
            r,g,b=r+(p[6]-r)*a,g+(p[7]-g)*a,b+(p[8]-b)*a
        end
    end
    return r,g,b
end
local function dump(name)
    if not DUMP then return end
    print("DUMP "..name)
    for _,p in seen do
        local t={}
        for i,v in p do t[i]=string.gsub(tostring(v),"[\t\n]"," ") end
        print("P\t"..table.concat(t,"\t"))
    end
    print("END")
end
tick(3)
paint()
check("Nothing of the menu while it's closed",#seen<=6)
M.page:open()
local words,small,worst,worstWord=0,math.huge,math.huge,""
for i,tab in M.page.tabs do
    M.page:set_tab(i)
    tick(2)
    paint()
    dump(tab.name)
    local back=seen[1]
    assert(back[1]=="rect" and back[4]>=VW-1 and back[5]>=VH-1 and back[9]==1 and light(back[6],back[7],back[8])<0.1,tab.name)
    for n,p in seen do
        if p[1]=="text" then
            local w=kitWidth(p[4],p[9])*WIDER
            local x=if p[10]==1 then p[2]-w/2 elseif p[10]==2 then p[2]-w else p[2]
            assert(x>=-1 and x+w*0.95<=VW+1 and p[3]>=0 and p[3]+p[9]<=VH+1,tab.name.." off the screen: "..p[4])
            local l1,l2=light(p[5],p[6],p[7]),light(behind(n,x+w/2,p[3]+p[9]/2))
            local contrast=(math.max(l1,l2)+0.05)/(math.min(l1,l2)+0.05)
            if contrast<worst then worst,worstWord=contrast,p[4] end
            if p[4]~="LB" and p[4]~="RB" and #p[4]>1 then small=math.min(small,p[9]/VH*1080) end
            words+=1
        elseif p[1]=="rect" and n>1 then
            assert(p[4]*p[5]<VW*VH*0.3,tab.name.." has a big box over the background")
        end
    end
end
print("words",words,"least contrast",worst,worstWord,"smallest",small)
check("A dark background on every tab",true)
check("Every word stays on the screen, on every tab",words>200)
check("Every word can be read against what's behind it",worst>=3)
check("No word is smaller than on the normal menu's scale",small>=14)
-- the highlighted row, further down
M.page:set_tab(1)
tick(2)
paint()
local before=#seen
check("The same picture when the overlay draws twice in a tick",(function() paint() return #seen==before end)())
M.page:close()
tick(5)
paint()
check("It's gone when the menu closes",#seen<=6)
-- where the pictures work
draw.use("record")
draw.backend=function() return "game" end
M.page:open()
tick(2)
local rec=draw.state.record
check("With pictures: one plain box, then the kit's own background",rec[1][1]=="rect" and rec[1][6]==49 and rec[2][1]=="shape" and rec[2][4]==draw.width())
paint()
check("And nothing in the overlay",#seen<=6)
print(passed,"simple menu checks passed")
