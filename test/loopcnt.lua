package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 100 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local w = 0
TAP = sp:install_write_tap(0x8022, 0x8022, "lc", function(o, d, m) w = w + 1 end)
local per = {}; local fr = {}
rx.start(function(f)
  local st = sp:read_u8(0x8020)
  per[st] = (per[st] or 0) + w; fr[st] = (fr[st] or 0) + 1; w = 0
  if f == 4000 then
    local log = io.open(OUTP .. "loops.txt", "w")
    for k, v in pairs(per) do log:write(string.format("st%d frames %d writes/frame %.2f\n", k, fr[k], v / fr[k])) end
    log:close(); manager.machine:exit()
  end
end)
