package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
local K0, K1 = tonumber(os.getenv("K0"), 16), tonumber(os.getenv("K1"), 16)
rx.start(function(f)
  if f == 100 then sp:write_u8(0xBB8C, 3); sp:write_u8(0xBB8D, 1) end
  if f >= 596 and f <= 610 then print(string.format("K f%d k0=%02X k1=%02X st=%d", f, sp:read_u8(K0), sp:read_u8(K1), sp:read_u8(0x8020))) end
  if f == 612 then manager.machine:exit() end
end)
