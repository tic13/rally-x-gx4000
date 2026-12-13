-- forcelate.lua: while driving, every 60 frames corrupt MROW of the row about to enter at the bottom
-- (the one just below the window), snapshot every frame
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
rx.press(":kbrow.9", 0x20, 300, 10)
rx.press(":kbrow.9", 0x01, 600, 120)
for i = 0, 40 do rx.press(":kbrow.9", 0x02, 730 + i * 45, 44) end
local log = io.open(OUTP .. "log.txt", "w")
rx.start(function(f)
  if f >= 900 and f < 1500 then
    if f % 60 == 0 then
      local ty0 = sp:read_u8(0xBC05)
      local r = (ty0 + 29) & 31          -- next row to enter at the bottom
      sp:write_u8(0xB7E0 + r, (sp:read_u8(0xB7E0 + r) + 77) & 255)
      log:write(string.format("f%d corrupt row %d (ty0 %d)\n", f, r, ty0))
    end
    rx.snap(string.format("%s%04d.png", OUTP, f))
  end
  if f == 1500 then log:close(); manager.machine:exit() end
end)
