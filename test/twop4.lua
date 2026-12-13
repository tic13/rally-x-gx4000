package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
rx.press(":kbrow.6", 0x10, 300, 6)
local fr=0
sp:install_write_tap(0xBBB6,0xBBB6,"fs",function(off,data,mask) print('FLSUM',fr,data,sp:read_u8(0x8020),sp:read_u8(0x8250)) end)
rx.start(function(f)
  fr=f
  if f>=1400 then manager.machine:exit() end
end)
