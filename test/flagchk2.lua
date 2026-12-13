package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 400 do
  local pat = os.getenv('PAT') == '2' and {0x01, 0x01, 0x08, 0x02, 0x04, 0x01, 0x08, 0x08, 0x02, 0x04} or {0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01}
  local m = pat[(i % #pat) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local bad, tot, shots = 0, 0, 0
local function pix(x, y)
  local a = 0x4000 + ((((y >> 4) & 3) * 2 + ((x >> 4) & 1)) << 8) + ((y & 15) << 4) + (x & 15)
  return sp:read_u8(a)
end
rx.start(function(f)
  if f == 100 then sp:write_u8(0xBB8C, 3); sp:write_u8(0xBB8D, 1) end
  if f % 1000 == 0 then print(string.format("DBG f%d st %d dirty %d late %d", f, sp:read_u8(0x8020), sp:read_u8(0xBBF8), sp:read_u8(0xBBF9))) end
  if f > 1000 and sp:read_u8(0x8020) == 2 and f % 150 == 0 and os.getenv("TAKE") then
    local p = sp:read_u8(0x8994) + 256 * sp:read_u8(0x8995)
    local idx = sp:read_u8(0x8250)
    if idx < 10 then sp:write_u8(p + 2 * idx, sp:read_u8(0x8079)); sp:write_u8(p + 2 * idx + 1, sp:read_u8(0x807A)) end
  end
  if f > 1000 and sp:read_u8(0x8020) == 2 and f % 3 == 0 then
    local p = sp:read_u8(0x8994) + 256 * sp:read_u8(0x8995)
    if true then
      local want = {}
      for i = 0, 9 do
        local x, y = sp:read_u8(p + 2 * i), sp:read_u8(p + 2 * i + 1)
        if (x & 0xFE) < 32 and y < 56 then want[(x & 0xFE) + 64 * y] = true end
      end
      tot = tot + 1
      local extra, miss = {}, {}
      for y = 0, 55 do for x = 0, 31 do
        local v = pix(x, y)
        local w = want[x - (x & 1) + 64 * y]
        if v == 3 and not w then extra[#extra + 1] = x .. "," .. y end
      end end
      for k in pairs(want) do local x, y = k % 64, k // 64; if pix(x, y) ~= 3 then miss[#miss + 1] = x .. "," .. y end end
      if #extra > 0 or #miss > 0 then
        bad = bad + 1
        print(string.format("FLAGBAD f%d extra[%s] miss[%s]", f, table.concat(extra, " "), table.concat(miss, " ")))
        if shots < 6 then rx.snap(string.format("%s%05d.png", OUTP, f)); shots = shots + 1 end
      end
    end
  end
  if f == tonumber(os.getenv("FEND") or "9000") then print(string.format("FLAGSUM checked %d bad %d flags %d", tot, bad, sp:read_u8(0x8250))); manager.machine:exit() end
end)
