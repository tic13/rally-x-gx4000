-- coldiff.lua: differential test of the car collision loop (original ROM vs collfast)
-- env: CDPASS=orig|new CDPATCH CDOUT CDAT (loop start) CDAFTER CDN
local PASS = os.getenv("CDPASS")
local OUT = io.open(os.getenv("CDOUT"), "w")
local AT = tonumber(os.getenv("CDAT")); local AFTER = tonumber(os.getenv("CDAFTER"))
local N = tonumber(os.getenv("CDN") or "2000")
local cpu = manager.machine.devices[":maincpu"]
local sp = cpu.spaces["program"]
local reg = manager.machine.memory.regions[":maincpu"]
if PASS == "new" then
  for _, p in ipairs(dofile(os.getenv("CDPATCH"))) do reg:write_u8(p[1], p[2]) end
end
reg:write_u8(AFTER, 0x18); reg:write_u8(AFTER + 1, 0xFE)   -- test only: stop at the end of the loop
local cur = nil
CD_TAP = sp:install_write_tap(0x8000, 0x9fff, "cd", function(off, data, mask)
  if cur and not (off >= 0x8300 and off < 0x8400) then cur[#cur + 1] = string.format("%04X=%02X", off, data) end
end)
math.randomseed(4321)
local rnd = math.random
local n, waiting, wait = 0, false, 0
local function st(name) return cpu.state[name].value end
local function setst(name, v) cpu.state[name].value = v end
local function setup()
  n = n + 1
  for a = 0x8000, 0x9FFF do sp:write_u8(a, rnd(0, 255)) end
  local spread = ({4, 12, 40, 255})[rnd(1, 4)]
  local bx, by = rnd(0, 255), rnd(0, 255)
  for c = 0, 7 do
    local b = 0x8088 + c * 32
    for _, f in ipairs({5, 7, 8, 10}) do sp:write_u8(b + f, (((f == 5 or f == 8) and bx or by) + rnd(0, spread)) & 255) end
    sp:write_u8(b + 0x13, (rnd(100) <= 75) and 0 or rnd(1, 3))
  end
  sp:write_u8(0xA080, 0)
  setst("BC", rnd(0, 0xFFFF)); setst("DE", rnd(0, 0xFFFF)); setst("HL", rnd(0, 0xFFFF))
  setst("IX", rnd(0, 0xFFFF)); setst("IY", rnd(0, 0xFFFF))
  setst("SP", 0x8400); setst("IFF1", 0); setst("IFF2", 0)
  setst("PC", AT)
  cur = {}
  waiting, wait = true, 0
end
emu.register_frame_done(function()
  if waiting then
    local pc = st("PC")
    if pc < AFTER or pc > AFTER + 2 then
      wait = wait + 1
      if wait > 30 then OUT:write(n .. " TIMEOUT PC=" .. string.format("%04X", pc) .. "\n"); OUT:close(); manager.machine:exit() end
      return
    end
    local w = cur; cur = nil
    OUT:write(string.format("%d BC=%04X DE=%04X IX=%04X IY=%04X n=%d %s\n", n, st("BC"), st("DE"), st("IX"), st("IY"), #w, table.concat(w, " ")))
    waiting = false
  end
  if n >= N then OUT:close(); manager.machine:exit(); return end
  setup()
end)
