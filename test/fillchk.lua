-- fillchk.lua: every 60 frames of play make the engine believe the column about to enter at
-- each side (and the row about to enter at top/bottom) has not been written (wrong MCOL/MROW,
-- content left right). The engine then calls the game's writer for it: what it writes must
-- be what was there. Log the differences against a copy taken at the force.
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 120 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local log = io.open(OUTP .. "chk.txt", "w")
local saved = {}
local writes = 0
sp:install_write_tap(0x8400, 0x8fff, "fc", function(off, data, mask)
  local s = saved[off]
  if s ~= nil and s ~= data then writes = writes + 1 end
end)
rx.start(function(f)
  if f < 760 or f >= 5600 then if f == 5600 then log:close(); manager.machine:exit() end return end
  local tx0, ty0, st = sp:read_u8(0xBC04), sp:read_u8(0xBC05), sp:read_u8(0x8020)
  if st == 2 and f % 60 == 0 then
    saved = {}
    for _, c in ipairs({(tx0 - 1) & 31, (tx0 + 27) & 31}) do
      for r = 0, 31 do local a = 0x8400 + r * 32 + c; saved[a] = sp:read_u8(a); saved[a + 0x800] = sp:read_u8(a + 0x800) end
      sp:write_u8(0xBB40 + c, (sp:read_u8(0xBB40 + c) + 77) & 255)
    end
    for _, r in ipairs({(ty0 + 29) & 31, (ty0 - 1) & 31}) do
      for c = 0, 31 do local a = 0x8400 + r * 32 + c; saved[a] = sp:read_u8(a); saved[a + 0x800] = sp:read_u8(a + 0x800) end
      sp:write_u8(0xB7E0 + r, (sp:read_u8(0xB7E0 + r) + 77) & 255)
    end
    log:write(string.format("force f%d tx%d ty%d writes-differing-so-far %d\n", f, tx0, ty0, writes))
    writes = 0
  end
  if st == 2 then
    local blank = 0
    for r = 0, 28 do for k = 0, 26 do
      if sp:read_u8(0x9000 + ((ty0 + r) & 31) * 32 + ((tx0 + k) & 31)) == 0xFF then blank = blank + 1 end
    end end
    if blank > 0 then log:write(string.format("f%d blank %d\n", f, blank)) end
  end
end)
