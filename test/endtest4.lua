package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
rx.start(function(f)
  if f%100==0 and f<=3000 then print('E',f,'st',sp:read_u8(0x8020),sp:read_u8(0x8021),'end',sp:read_u8(0xBBB8),'rec',sp:read_u8(0x82D0),'lives',sp:read_u8(sp:read_u8(0x8988)+256*sp:read_u8(0x8989))) end
  if f>3000 then manager.machine:exit() end
end)
