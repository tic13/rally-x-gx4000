-- cheat.lua: CHEATS / START_RND from env, play, log fuel/state; optional menu test
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
local CH = tonumber(os.getenv("CH") or "0"); local SR = tonumber(os.getenv("SR") or "1")
for t = 300, 2000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 400 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local MENU = os.getenv("MENU")
local log = io.open(OUTP .. "cheat.txt", "w")
local seqs = {}
if MENU then
  local t = 2600
  rx.press(":kbrow.3", 0x08, t, 6)                 -- P: pause menu
  for k = 1, 7 do rx.press(":kbrow.9", 0x02, t + 20 + k * 12, 6) end   -- down x7 -> RONDA
  rx.press(":kbrow.9", 0x08, t + 120, 6)           -- right: +1
  rx.press(":kbrow.9", 0x10, t + 140, 120)         -- hold fire
  local seq = {0x01,0x01,0x02,0x02,0x02,0x02,0x02,0x02,0x02,0x08,0x04,0x04,0x04,0x04,0x04,0x04}
  for k, m in ipairs(seq) do rx.press(":kbrow.9", m, t + 150 + k * 6, 3) end
  rx.at(t + 100, function() rx.snap(OUTP .. "menu1.png") end)
  rx.at(t + 300, function() rx.snap(OUTP .. "menu2.png") end)
end
rx.start(function(f)
  if f == 612 then manager.machine.debugger:command('trace /home/claude/rx/test/out/v68/trace.log') end
  if f == 620 then manager.machine.debugger:command('trace off') end
  if f == 100 then sp:write_u8(0xBB8C, CH); sp:write_u8(0xBB8D, SR) end
  local lv = sp:read_u8(sp:read_u16(0x8988))
  local key = string.format("st%d lives %d round %d", sp:read_u8(0x8020), lv, sp:read_u8(sp:read_u16(0x898A)))
  if key ~= LASTK then log:write(string.format("CHG f%d %s fuel %02x cheats %02x\n", f, key, sp:read_u8(sp:read_u16(0x898E) + 1), sp:read_u8(0xBB8C))); LASTK = key end
  if f % 50 == 0 then
    local ix = sp:read_u16(0x898E)
    local rp = sp:read_u16(0x898A)
    log:write(string.format("f%d st%d fuel %02x%02x round %d lives %d flags %d\n", f, sp:read_u8(0x8020), sp:read_u8(ix + 1), sp:read_u8(ix), sp:read_u8(rp), sp:read_u8(sp:read_u16(0x8988)), sp:read_u8(0x8250)))
  end
  if f == 2100 then rx.snap(OUTP .. "play.png") end
  local SN = tonumber(os.getenv("SNAPFROM") or "0")
  if SN > 0 and f >= SN and f < SN + 80 and f % 4 == 0 then rx.snap(string.format("%ss%04d.png", OUTP, f)) end
  if f == tonumber(os.getenv("FEND") or "3000") then log:close(); manager.machine:exit() end
end)
