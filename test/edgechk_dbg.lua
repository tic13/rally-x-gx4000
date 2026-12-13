-- edgechk.lua: play (start, drive, die...); every frame in states 2/3 count edge rows shown
-- with the wrong map row (MROW not next to its neighbour's, shadow not blank)
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local OUTP = os.getenv("OUTP")
for t = 300, 6000, 150 do rx.press(":kbrow.9", 0x20, t, 10) end
for i = 0, 300 do
  local m = ({0x04, 0x01, 0x04, 0x02, 0x08, 0x02, 0x04, 0x01})[(i % 8) + 1]
  rx.press(":kbrow.9", m, 730 + i * 40, 39)
end
local log = io.open(OUTP .. "edge.txt", "w")
local cnt = {[2] = 0, [3] = 0}; local frames = {[2] = 0, [3] = 0}
rx.start(function(f)
  local st = sp:read_u8(0x8020)
  if st == 2 or st == 3 then
    frames[st] = frames[st] + 1
    local tx0, ty0 = sp:read_u8(0xBC04), sp:read_u8(0xBC05)
    for _, e in ipairs({{0, 1, -1}, {28, 27, 1}}) do
      local r = (ty0 + e[1]) & 31; local n = (ty0 + e[2]) & 31
      local ok = sp:read_u8(0xB7E0 + r) == ((sp:read_u8(0xB7E0 + n) + e[3]) & 255)
      local shown = true
      for k = 0, 26 do   -- what is drawn (shadow) is that RAM row (not a fill since overwritten)
        local i = r * 32 + ((tx0 + k) & 31)
        if sp:read_u8(0x9000 + i) ~= sp:read_u8(0x8400 + i) then shown = false end
      end
      if not ok and shown and not DBG and f > 1000 then
        DBG = true
        local dbg = manager.machine.devices[":maincpu"].debug
        dbg:bpset(0xDA82, "", 'logerror "RG st=%02X\\n",b@0x8020; g')
        dbg:bpset(0xDA97, "", 'logerror "  edgeok f=%02X d=%02X e=%02X b=%02X\\n",f,d,e,b; g')
        dbg:bpset(0xDA9D, "", 'logerror "  FILL e=%02X b=%02X\\n",e,b; g')
        manager.machine:logerror(string.format("WRONG at f%d\n", f))
      end
      if not ok and shown then cnt[st] = cnt[st] + 1; log:write(string.format("f%d st%d edge %d mrow r %02x n %02x nsh %02x ty0 %d tx0 %d 8020 %02x\n", f, st, e[1], sp:read_u8(0xB7E0 + r), sp:read_u8(0xB7E0 + n), sp:read_u8(0x9000 + n * 32 + ((tx0 + 13) & 31)), ty0, tx0, st)) end
    end
  end
  if f == 9000 then log:write(string.format("st2 %d/%d st3 %d/%d\n", cnt[2], frames[2], cnt[3], frames[3])); log:close(); manager.machine:exit() end
end)
