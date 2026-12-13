package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
-- BOTONES: COPY (row 1 bit 1) = coin, SPACE (row 5 bit 7) = START1
rx.press(":kbrow.1", 0x02, 400, 8); rx.press(":kbrow.5", 0x80, 450, 8)
local last=-1
rx.start(function(f)
  if f>40 then sp:write_u8(0xBBBE,2) end
  local st=sp:read_u8(0x8020)*1000+sp:read_u8(0x8024)
  if f>300 and st~=last then print(f,"st",st//1000,"cred",st%1000); last=st end
  if f>800 then manager.machine:exit() end
end)
