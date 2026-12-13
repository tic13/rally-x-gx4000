package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
rx.press(":kbrow.9", 0x20, 300, 10)
rx.press(":kbrow.9", 0x01, 600, 120)
for i = 0, 40 do rx.press(":kbrow.9", 0x02, 730 + i * 45, 44) end
local log = io.open(OUTP .. "dump.txt", "w")
rx.start(function(f)
  if f >= 900 and f < 1300 then
    if f % 50 == 0 then sp:write_u8(0xBBFB, (sp:read_u8(0xBBFB) + 1) & 255) end
    local k = f % 50
    if k == 49 or (k >= 1 and k <= 12) then
      local s = string.format("f%d dot0 %d %d %d\n", f, sp:read_u8(0xBB60), sp:read_u8(0xBB61), sp:read_u8(0xBB62))
      for r = 9, 24 do
        local a, b, c, d = "", "", "", ""
        for col = 0, 7 do
          a = a .. string.format("%02x", sp:read_u8(0x8000 + (r + 2) * 32 + col))
          b = b .. string.format("%02x", sp:read_u8(0xB800 + r * 8 + col))
        end
        s = s .. string.format(" r%02d %s %s\n", r, a, b)
      end
      log:write(s)
    end
  end
  if f == 1300 then log:close(); manager.machine:exit() end
end)
