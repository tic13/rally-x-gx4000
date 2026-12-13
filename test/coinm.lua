package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local M = tonumber(os.getenv("M"))
if M==2 then rx.press(":kbrow.9", 0x10, 400, 8); rx.press(":kbrow.9", 0x20, 450, 8)
else rx.press(":kbrow.9", 0x20, 400, 8) end
if M==0 then rx.press(":kbrow.9", 0x20, 470, 8) end
local last=-1
rx.start(function(f)
  if f>40 then sp:write_u8(0xBBBE,M) end
  local st=sp:read_u8(0x8020)*1000+sp:read_u8(0x8024)
  if f>300 and st~=last then print(f,"st",st//1000,"cred",st%1000); last=st end
  if f>800 then manager.machine:exit() end
end)
