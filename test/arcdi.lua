package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 400 do
  local pat = {0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01}
  rx.press(":kbrow.9", pat[(i % #pat) + 1], 730 + i * 40, 39)
end
local h={}
local st={}
rx.start(function(f)
  if f==100 then sp:write_u8(0xBB8C, 3); sp:write_u8(0xBB8D, 1) end
  local v=sp:read_u8(0xBC6C); h[v]=(h[v] or 0)+1
  local s=sp:read_u8(0x8020); st[s]=(st[s] or 0)+1
  if f>=3000 then local t={} for k,c in pairs(h) do t[#t+1]='arc_di='..k..':'..c end for k,c in pairs(st) do t[#t+1]='st'..k..':'..c end print('H',table.concat(t,' ')); manager.machine:exit() end
end)
