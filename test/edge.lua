package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = rx.space(":maincpu")
local prev = nil
local SX, SY = 0, 0
tapx = sp:install_write_tap(0xA130, 0xA130, "sx", function(o,d,m) SX = d end)
tapy = sp:install_write_tap(0xA140, 0xA140, "sy", function(o,d,m) SY = d end)
local hx, hy = {}, {}
local out = io.open("/tmp/claude-0/-home-claude/3f721562-ecfa-5799-a481-8679c5e2f41c/scratchpad/edge_" .. emu.romname() .. ".txt", "w")
rx.press(":P1", 0x80, 1100, 5); rx.press(":P1", 0x40, 1160, 5)
local dirs = {0x04, 0x08, 0x10, 0x20}
math.randomseed(3)
local cur = nil
rx.start(function(f)
  if f > 1300 and f % 60 == 0 then
    if cur then rx.field(":P1", cur):clear_value() end
    cur = dirs[math.random(4)]; rx.field(":P1", cur):set_value(1)
  end
  local m = {}
  for i = 0, 0x3ff do m[i] = sp:read_u8(0x8400 + i) * 256 + sp:read_u8(0x8C00 + i) end
  local sx, sy = SX, SY
  if prev and f > 1300 and sp:read_u8(0x8020) == 2 then
    local n = 0
    for i = 0, 0x3ff do if m[i] ~= prev[i] then n = n + 1 end end
    if n > 0 and n < 80 then
      for i = 0, 0x3ff do
        if m[i] ~= prev[i] then
          local x = ((i % 32) * 8 - sx) % 256
          local y = ((i // 32) * 8 - sy) % 256
          out:write(string.format("%d %d %d %04X %04X %d\n", f, x, y, prev[i], m[i], n))
        end
      end
    end
  end
  prev = m
  if f == 12000 then out:close(); manager.machine:exit() end
end)
