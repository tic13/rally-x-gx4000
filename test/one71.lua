package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
rx.press(":kbrow.9", 0x20, 400, 8)
local last=-1
rx.start(function(f)
  local st=sp:read_u8(0x8020)
  if st~=last then print(f,"st",st); last=st end
  if f>900 then manager.machine:exit() end
end)
