package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
rx.press(":kbrow.9", 0x20, 300, 10) rx.press(":kbrow.9", 0x01, 600, 300)
for _,f in ipairs({200,320,400,500,650,800}) do rx.at(f,function()
  local t={} for a=0xA100,0xA11F do t[#t+1]=string.format("%X",sp:read_u8(a)&15) end
  print(f, table.concat(t,""), string.format("a180=%02X a182=%02X", sp:read_u8(0xA180), sp:read_u8(0xA182)))
end) end
rx.at(801,function() manager.machine:exit() end)
rx.start()
