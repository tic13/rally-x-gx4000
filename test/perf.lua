package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local BUSY = tonumber(os.getenv("BUSY"), 16)
local c0, b0, n = 0, 0, 0
local last = 0
rx.press(":kbrow.9", 0x20, 300, 10)
rx.press(":kbrow.9", 0x01, 700, 150)
rx.press(":kbrow.9", 0x08, 850, 150)
rx.press(":kbrow.9", 0x02, 1000, 150)
rx.press(":kbrow.9", 0x04, 1150, 150)
rx.start(function(f)
  local c = sp:read_u8(0x824d)
  if f > 1 then n = n + ((c - last) & 255) end
  last = c
  if f == 400 then n = 0; b0 = sp:read_u8(BUSY) end
  if f == 1400 then
    print(string.format("arcade irqs in 1000 frames: %d (target 1200), vbl skips %d", n, (sp:read_u8(BUSY) - b0) & 255))
    manager.machine:exit()
  end
end)
