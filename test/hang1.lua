package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
rx.start(function(f)
  if f%250==0 then print('F',f,sp:read_u8(0x8020),sp:read_u8(0x8021)) end
  if f>=2000 then manager.machine:exit() end
end)
