package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
rx.press(":kbrow.9", 0x20, 1500, 8)
rx.press(":kbrow.3", 0x08, 2400, 6)
local last=-1
rx.start(function(f)
  local st=sp:read_u8(0x8020)
  if f>200 and st~=last then print(f,"st",st,"BOOT_SLOW",sp:read_u8(0xBB8F)); last=st end
  if f==2450 then rx.snap(os.getenv("OUT").."_menu.png") end
  if f>=2460 then manager.machine:exit() end
end)
