package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
rx.start(function(f)
  if f==1150 then
    local s=""
    for a=0x9265,0x9270 do s=s..string.format("%02X ",sp:read_u8(a)) end
    print("PROMPT",s, "LANG", sp:read_u8(0xBB8B))
    manager.machine:exit()
  end
end)
