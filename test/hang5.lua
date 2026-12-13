package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 400 do
  local pat = {0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01}
  rx.press(":kbrow.9", pat[(i % #pat) + 1], 730 + i * 40, 39)
end
local function pix(x, y) local a = 0x4000 + ((((y >> 4) & 3) * 2 + ((x >> 4) & 1)) << 8) + ((y & 15) << 4) + (x & 15); return sp:read_u8(a) end
local done=false
local cpu=manager.machine.devices[":maincpu"]
local cn={}
sp:install_write_tap(0xA000,0xA000,"p1",function(off,data,mask) local k=string.format('%04X=%02X',cpu.state["PC"].value,data); cn[k]=(cn[k] or 0)+1 end)
local ent=0
rx.start(function(f)
  if f==900 then for k,v in pairs(cn) do print('P1',k,v) end end
  if f%200==0 then print('S',f,sp:read_u8(0x8020),sp:read_u8(0x8021),sp:read_u8(0xBBF4)) end
  if f == 100 then sp:write_u8(0xBB8C, 3); sp:write_u8(0xBB8D, 1) end
  if f > 1500 and sp:read_u8(0x8020) == 2 and not done and sp:read_u8(0x8250)==0 then
    sp:write_u8(0xBBF7,1); done=f; print("MOVED",f)
  end
  if done and f>done and f<done+120 and f%6==0 then local ff=0; for i=0,127 do if sp:read_u8(0xB850+i)==0xFF then ff=ff+1 end end; print('FF',ff,'arm',sp:read_u8(0xBBF7),'FL',sp:read_u8(0xBBB4),'late',sp:read_u8(0xBBF9)); local n=0; for y=0,55 do for x=0,31 do if pix(x,y)==3 then n=n+1 end end end print(f,'n3',n,'state',sp:read_u8(0x8020),sp:read_u8(0x8021),'8250',sp:read_u8(0x8250), 'attr80',sp:read_u8(0xB950),'late',sp:read_u8(0xBBF9),'dirty',sp:read_u8(0xBBF8),'tick',sp:read_u8(0xBC00)) end
  if done and f>done+400 then manager.machine:exit() end
end)
