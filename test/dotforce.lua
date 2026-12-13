package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local n, armed, tot, playing = 0, 0, 0, 0
rx.press(":kbrow.9", 0x20, 300, 10)
for i = 0, 300 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
rx.start(function(f)
  if f > 900 and sp:read_u8(0x8020) == 2 then
    playing = playing + 1
    if sp:read_u8(0xBBF5) ~= 0 or sp:read_u8(0xBBF6) ~= 0 then n = n + 1 end
    if sp:read_u8(0xBBF7) ~= 0 then armed = armed + 1 end
  end
  if f == 6000 then print(string.format("DOTF playing %d forced %d armed %d", playing, n, armed)); manager.machine:exit() end
end)
