package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
local n=0
rx.start(function(f)
  if f==1150 then
    cpu.debug:bpset(tonumber(os.getenv("EAT"),16), "", "printf \"AT HL=%04X DE=%04X B=%02X\\n\",hl,de,b; g")
  end
  if f==1153 then manager.machine:exit() end
end)
