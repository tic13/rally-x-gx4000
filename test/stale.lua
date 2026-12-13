-- stale.lua: how long visible map tiles stay different from the arcade map RAM (engine shadow vs arcade)
package.path = "/home/claude/rx/test/?.lua;" .. package.path
local rx = require("rxlib")
local sp = manager.machine.devices[":maincpu"].spaces["program"]
local age = {}
local hist = {attract = {}, play = {}}
local cpu = manager.machine.devices[":maincpu"]
local lastpc = {}
local who = {}
local clears = {attract = 0, play = 0}
local function cb(off, data, mask)
  local pc = cpu.state["PC"].value
  lastpc[(off - 0x8400) & 0x3FF] = pc
  if (pc == 0x20FE or pc == 0x1DE4) then clears[phase] = clears[phase] + 1 end
end
ST_T1 = sp:install_write_tap(0x8400, 0x87ff, "st1", cb)
ST_T2 = sp:install_write_tap(0x8c00, 0x8fff, "st2", cb)
local phase = "attract"
local function bucket(a) if a <= 2 then return 2 elseif a <= 5 then return 5 elseif a <= 10 then return 10 elseif a <= 20 then return 20 elseif a <= 40 then return 40 else return 99 end end
rx.press(":kbrow.9", 0x20, 2300, 10)
rx.at(2300, function() phase = "play" end)
rx.press(":kbrow.9", 0x01, 2600, 120)
local dirs = {0x01, 0x08, 0x02, 0x04, 0x01, 0x04, 0x02, 0x08, 0x10}
for i = 0, 70 do rx.press(":kbrow.9", dirs[i % 9 + 1], 2730 + i * 45, 40) end
rx.start(function(f)
  if f < 300 then return end
  local tx0, ty0 = sp:read_u8(0xBC04), sp:read_u8(0xBC05)
  local seen = {}
  for r = 0, 27 do
    local row = (ty0 + r) & 31
    for k = 0, 26 do
      local idx = row * 32 + ((tx0 + k) & 31)
      local d = sp:read_u8(0x8400 + idx) ~= sp:read_u8(0x9000 + idx) or sp:read_u8(0x8C00 + idx) ~= sp:read_u8(0x9400 + idx)
      if d then age[idx] = (age[idx] or 0) + 1; seen[idx] = true end
    end
  end
  for idx, a in pairs(age) do
    if not seen[idx] then
      local b = bucket(a); hist[phase][b] = (hist[phase][b] or 0) + 1; age[idx] = nil
      if a > 10 then local k = phase .. string.format(" %04X", lastpc[idx] or 0); who[k] = (who[k] or 0) + 1 end
    end
  end
  if f == 6000 then
    local o = io.open(os.getenv("SOUT"), "w")
    for _, ph in ipairs({"attract", "play"}) do
      local t = {}
      for _, b in ipairs({2, 5, 10, 20, 40, 99}) do t[#t + 1] = string.format("<=%d:%d", b, hist[ph][b] or 0) end
      o:write(ph .. " " .. table.concat(t, " ") .. "\n")
    end
    o:write(string.format("clears attract %.1f play %.1f\n", clears.attract / 1024, clears.play / 1024))
    for k, v in pairs(who) do o:write("who " .. k .. " " .. v .. "\n") end
    o:close(); manager.machine:exit()
  end
end)
