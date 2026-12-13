package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local cpu = manager.machine.devices[":maincpu"]
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 400 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local set = false
rx.start(function(f)
  if f == 100 then sp:write_u8(0xBB8C, 1); sp:write_u8(0xBB8D, 3) end
  if f == 600 and not set then
    set = true
    local dbg = cpu.debug
    dbg:bpset(0x15D1, "b@0xC691 != 0x3A", 'logerror "WRONGPAGE at 15D1 c691=%02X sp=%04X\n",b@0xC691,sp; g')
    dbg:bpset(0x03AA, "b@0xC683 != 0xFE", 'logerror "WRONGPAGE at 03AA c683=%02X sp=%04X\n",b@0xC683,sp; g')
    dbg:bpset(0x15D4, "(f & 0x40) != 0", 'logerror "Z at 15D4 a=%02X de=%04X sp=%04X b=%02X\n",a,de,sp,b@0xBB8C; g')
    for _, a in ipairs({0x1996, 0x16D3}) do
      dbg:bpset(a, "", string.format('trace off; logerror "BP %04X sp=%%04X de=%%04X a=%%02X s0=%%04X s1=%%04X s2=%%04X\n",sp,de,a,w@sp,w@(sp+2),w@(sp+4); g', a))
    end
    manager.machine.debugger.execution_state = "run"
  end
  if f == 985 then manager.machine.debugger:command("trace /tmp/claude-0/-home-claude/3f721562-ecfa-5799-a481-8679c5e2f41c/scratchpad/bn/tr.log,maincpu") end
  if f == 1050 then manager.machine:exit() end
end)
