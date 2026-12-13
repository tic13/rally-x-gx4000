package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
rx.press(":kbrow.9", 0x20, 2300, 10)
rx.press(":kbrow.9", 0x01, 2600, 120)
local seen = {}
rx.start(function(f)
  local v = sp:read_u8(0x8020)
  if f % 50 == 0 then seen[#seen + 1] = string.format("%d:%d", f, v) end
  if f == 3200 then local o=io.open(os.getenv("SOUT"),"w"); o:write(table.concat(seen, " ")); o:close(); manager.machine:exit() end
end)
