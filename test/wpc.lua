-- wpc.lua: PCs of the writes to the arcade map RAM (#8400-#8FFF) during attract + play (gx4000)
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
local cnt, phase = {}, "attract"
local function cb(off, data, mask)
  local pc = cpu.state["PC"].value
  local k = phase .. string.format(" %04X", pc)
  cnt[k] = (cnt[k] or 0) + 1
end
WPC_TAP1 = sp:install_write_tap(0x8400, 0x87ff, "wpc1", cb)
WPC_TAP2 = sp:install_write_tap(0x8c00, 0x8fff, "wpc2", cb)
rx.at(1, function() phase = "attract" end)
rx.press(":kbrow.9", 0x20, 2300, 10)
rx.at(2300, function() phase = "play" end)
rx.press(":kbrow.9", 0x01, 2600, 120)
local dirs = {0x01, 0x08, 0x02, 0x04, 0x01, 0x04, 0x02, 0x08, 0x10}
for i = 0, 70 do rx.press(":kbrow.9", dirs[i % 9 + 1], 2730 + i * 45, 40) end
rx.at(6000, function()
  local f = io.open(os.getenv("WOUT"), "w")
  for k, v in pairs(cnt) do f:write(k .. " " .. v .. "\n") end
  f:close(); manager.machine:exit()
end)
rx.start()
