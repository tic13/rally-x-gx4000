package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
rx.press(":kbrow.6", 0x10, 300, 6)
local o={}
rx.start(function(f)
  if f>=400 and f<=1300 and f%50==0 then o[#o+1]=string.format('%d:%d/%d/%02X/%02X/%02X',f,sp:read_u8(0x8020),sp:read_u8(0x8021),sp:read_u8(0x8022),sp:read_u8(0x824C),sp:read_u8(0x8988)) end
  if f>=1300 then print('W',table.concat(o,' ')); manager.machine:exit() end
end)
