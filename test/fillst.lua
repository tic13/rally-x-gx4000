package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
for t = 300, 6000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 300 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
rx.start(function(f)
  if f == 10 then cpu.debug:bpset(tonumber(os.getenv("WC"), 16), "", 'logerror "WCALL st=%02X\\n",b@0x8020; g') end
  if f == 9000 then manager.machine:exit() end
end)
