package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local out = "/home/claude/rx/test/out/"
for _, f in ipairs({60, 200, 400, 700, 1000}) do
  rx.at(f, function() rx.snap(out .. "ncpc_" .. f .. ".png") end)
end
rx.press(":kbrow.9", 0x20, 1050, 10)   -- button 2 = start
rx.press(":kbrow.9", 0x01, 1400, 100)  -- up
rx.press(":kbrow.9", 0x08, 1500, 200)  -- right
for _, f in ipairs({1200, 1400, 1600, 1800}) do
  rx.at(f, function()
    rx.snap(out .. "ncpc_" .. f .. ".png")
    rx.dump(":maincpu", 0x8000, 0x4000, out .. "ncpc_ram_" .. f .. ".bin")
  end)
end
rx.at(1850, function() manager.machine:exit() end)
rx.start()
