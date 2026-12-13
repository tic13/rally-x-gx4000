package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local cpu = manager.machine.devices[":maincpu"]
for t = 300, 6000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 300 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
rx.start(function(f)
  if f == 1100 then
    local dbg = cpu.debug
    dbg:bpset(0xDA82, "", 'logerror "RG st=%02X\\n",b@0x8020; g')
    dbg:bpset(0xDA97, "", 'logerror "  edgeok f=%02X d=%02X e=%02X b=%02X\\n",f,d,e,b; g')
    dbg:bpset(0xDA9D, "", 'logerror "  FILL e=%02X b=%02X\\n",e,b; g')
  end
  if f == 1112 then manager.machine:exit() end
end)
