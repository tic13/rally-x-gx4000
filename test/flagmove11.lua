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
local logf={}
sp:install_write_tap(0x4554,0x4555,"wt",function(off,data,mask) if done then logf[#logf+1]=string.format("f? W %04X=%02X pc=%04X",off,data,cpu.state["PC"].value) end end)
local ent=0
rx.start(function(f)
  if f == 100 then sp:write_u8(0xBB8C, 3); sp:write_u8(0xBB8D, 1) end
  if f > 1500 and sp:read_u8(0x8020) == 2 and not done and sp:read_u8(0x8250)==0 then
    local p = sp:read_u8(0x8994) + 256 * sp:read_u8(0x8995)
    sp:write_u8(p+1, sp:read_u8(p+1) ~ 1); done=f; print("MOVED",f)
  end
  if done and f>done and f<done+400 and f%10==0 then local n=0; for y=0,55 do for x=0,31 do if pix(x,y)==3 then n=n+1 end end end print(f,'n3',n,'state',sp:read_u8(0x8020),sp:read_u8(0x8021),'8250',sp:read_u8(0x8250), 'attr80',sp:read_u8(0xB950),'late',sp:read_u8(0xBBF9),'dirty',sp:read_u8(0xBBF8),'tick',sp:read_u8(0xBC00)) end
  if done and f==done+80 then for i=1,math.min(#logf,40) do print(logf[i]) end end
  if done and f>done+81 then manager.machine:exit() end
end)
