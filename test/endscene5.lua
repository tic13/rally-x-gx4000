package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
rx.start(function(f)
  if f==650 then
    for n=0,15 do
      local s=""
      for k=0,7 do s=s..string.format("%02X ",sp:read_u8(0x6000+n*8+k)) end
      print("SPR",n,s)
    end
    manager.machine:exit()
  end
end)
