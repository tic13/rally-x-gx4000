package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 1500, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
rx.start(function(f)
  if f%300==0 then print('S',f,sp:read_u8(0x8020),sp:read_u8(0xBBB8)) end
  if f>1800 then manager.machine:exit() end
end)
