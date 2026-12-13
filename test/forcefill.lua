-- forcefill.lua: simulate the game being late: every 60 frames of play, the column about
-- to enter at each side and the row about to enter at the bottom/top get garbage tiles
-- and a wrong MCOL/MROW (= the game has not written them). Log, every frame, how many
-- garbage tiles are visible (in the window, in the engine shadow = what is drawn).
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 120 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local log = io.open(OUTP .. "fill.txt", "w")
local G = 0x7E           -- garbage code
rx.start(function(f)
  if f < 760 or f >= 5600 then if f == 5600 then log:close(); manager.machine:exit() end return end
  local tx0, ty0, st = sp:read_u8(0xBC04), sp:read_u8(0xBC05), sp:read_u8(0x8020)
  if st == 2 and f % 60 == 0 then
    for _, c in ipairs({(tx0 - 1) & 31, (tx0 + 27) & 31}) do
      for r = 0, 31 do sp:write_u8(0x8400 + r * 32 + c, G) end
      sp:write_u8(0xBB40 + c, (sp:read_u8(0xBB40 + c) + 77) & 255)
    end
    for _, r in ipairs({(ty0 + 29) & 31, (ty0 - 1) & 31}) do
      for c = 0, 31 do sp:write_u8(0x8400 + r * 32 + c, G) end
      sp:write_u8(0xB7E0 + r, (sp:read_u8(0xB7E0 + r) + 77) & 255)
    end
    log:write(string.format("force f%d\n", f))
  end
  if st == 2 then
    local vis, ram = 0, 0
    for r = 0, 28 do for k = 0, 26 do
      local i = ((ty0 + r) & 31) * 32 + ((tx0 + k) & 31)
      if sp:read_u8(0x9000 + i) == G then vis = vis + 1 end
      if sp:read_u8(0x8400 + i) == G then ram = ram + 1 end
    end end
    log:write(string.format("f%d tx%d ty%d shown %d ram %d\n", f, tx0, ty0, vis, ram))
  end
end)
