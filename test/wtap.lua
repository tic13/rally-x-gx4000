package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
local OUTP = os.getenv("OUTP")
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 400 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local f = 0
local log = io.open(OUTP .. "wtap.txt", "w")
local ARM = false
T1 = sp:install_write_tap(0xA200, 0xA2FF, "w1", function(off, data, mask)
  if f > 560 and f < 640 then local spv = cpu.state["SP"].value
    local st = ""
    for k = 0, 7 do st = st .. string.format(" %04X", sp:read_u16(spv + 2 * k)) end
    log:write(string.format("f%d W %04X=%02X pc=%04X sp=%04X de=%04X hl=%04X stack%s\n", f, off, data, cpu.state["PC"].value, spv, cpu.state["DE"].value, cpu.state["HL"].value, st)) end
end)
rx.start(function(fr)
  f = fr
  if fr == 100 then sp:write_u8(0xBB8C, 3); sp:write_u8(0xBB8D, 1) end
  if fr == 700 then log:close(); manager.machine:exit() end
end)
