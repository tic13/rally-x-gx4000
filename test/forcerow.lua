-- left.lua: drive left/right; log every frame the stale visible tiles per window column (edge columns)
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
rx.press(":kbrow.9", 0x01, 600, 120)
for i = 0, 60 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
for i = 61, 120 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local log = io.open(OUTP .. "left.txt", "w")
rx.start(function(f)
  if f >= 760 and f < 5600 and os.getenv("FORCE") and f % 60 == 0 and sp:read_u8(0x8020) == 2 then
    local tx0 = sp:read_u8(0xBC04)
    local ty0 = sp:read_u8(0xBC05)
    for _, r in ipairs({(ty0 + 29) & 31, (ty0 - 1) & 31}) do sp:write_u8(0xB7E0 + r, (sp:read_u8(0xB7E0 + r) + 77) & 255) end
    log:write(string.format("force f%d tx%d\n", f, tx0))
  end
  if os.getenv("SNAPS") and f >= 1200 and f < 1500 then rx.snap(string.format("%s%04d.png", OUTP, f)) end
  if f >= 760 and f < 5600 then
    local tx0, ty0, st = sp:read_u8(0xBC04), sp:read_u8(0xBC05), sp:read_u8(0x8020)
    local s = string.format("f%d tx%d ty%d st%d", f, tx0, ty0, st)
    for k = 0, 26 do
      local n, b = 0, 0
      for r = 0, 28 do
        local i = ((ty0 + r) & 31) * 32 + ((tx0 + k) & 31)
        local sc = sp:read_u8(0x9000 + i)
        if sc == 0xFF then b = b + 1
        elseif sp:read_u8(0x8400 + i) ~= sc or sp:read_u8(0x8C00 + i) ~= sp:read_u8(0x9400 + i) then n = n + 1 end
      end
      s = s .. " " .. n .. "/" .. b
    end
    local m = " M"
    for c = 0, 31 do m = m .. string.format("%02x", sp:read_u8(0xBB40 + c)) end
    m = m .. string.format(" CBL%02x%02x%02x%02x", sp:read_u8(0xBBE8), sp:read_u8(0xBBE9), sp:read_u8(0xBBEA), sp:read_u8(0xBBEB))
    log:write(s .. m .. "\n")
  end
  if f == 5600 then log:close(); manager.machine:exit() end
end)
