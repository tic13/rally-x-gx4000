package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local out = "/home/claude/rx/test/out/"
for _, f in ipairs({120, 400, 700, 1000}) do
  rx.at(f, function() rx.snap(out .. "nrx_attract_" .. f .. ".png") end)
end
rx.press(":P1", 0x80, 1100, 5)   -- coin
rx.press(":P1", 0x40, 1160, 5)   -- start
rx.press(":P1", 0x20, 1500, 120) -- up
rx.press(":P1", 0x08, 1620, 200) -- right
for _, f in ipairs({1300, 1500, 1700, 1900}) do
  rx.at(f, function()
    rx.snap(out .. "nrx_game_" .. f .. ".png")
    rx.dump(":maincpu", 0x8000, 0x1000, out .. "nrx_vram_" .. f .. ".bin")
    rx.dump(":maincpu", 0xA000, 0x200, out .. "nrx_io_" .. f .. ".bin")
  end)
end
rx.at(1950, function() manager.machine:exit() end)
rx.start()
