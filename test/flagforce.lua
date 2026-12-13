-- flagforce.lua: while driving, every 50 frames fake a flag change (FLAGS_SEEN) -> scan_nb
-- invalidates the radar rows around the player; snapshot the frames after it
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
rx.press(":kbrow.9", 0x20, 300, 10)
rx.press(":kbrow.9", 0x01, 600, 120)
for i = 0, 40 do rx.press(":kbrow.9", 0x02, 730 + i * 45, 44) end
rx.start(function(f)
  if f >= 900 and f < 1300 then
    if f % 50 == 0 and not os.getenv("NOFORCE") then sp:write_u8(0xBBFB, (sp:read_u8(0xBBFB) + 1) & 255) end
    local k = f % 50
    if k >= 1 and k <= 12 then rx.snap(string.format("%s%04d.png", OUTP, f)) end
  end
  if f == 1300 then manager.machine:exit() end
end)
