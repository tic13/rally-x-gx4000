package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
rx.start(function(f)
  if f < 8 or f % 50 == 0 and f <= 400 then
    local st = cpu.state
    local s = string.format("f%d PC=%04X SP=%04X ev=%d r12=%02X r13=%02X sscr=%02X valid=%d irqen=%02X", f, st["PC"].value, st["SP"].value,
      sp:read_u8(0xBC27), sp:read_u8(0xBC09), sp:read_u8(0xBC0A), sp:read_u8(0xBC0B), sp:read_u8(0xBC0C), sp:read_u8(0xA181))
    print(s)
  end
  if f == 400 then manager.machine:exit() end
end)
