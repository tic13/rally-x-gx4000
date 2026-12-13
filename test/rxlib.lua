-- helper for automated MAME runs
local M = {}
M.frame = 0
M.actions = {}
M.held = {}
function M.at(f, fn) M.actions[#M.actions + 1] = {f = f, fn = fn} end
function M.field(portname, mask)
  local port = manager.machine.ioport.ports[portname]
  for name, fld in pairs(port.fields) do
    if fld.mask == mask then return fld end
  end
  error("no field " .. portname .. " " .. mask)
end
function M.press(portname, mask, from, len)
  M.at(from, function() M.field(portname, mask):set_value(1) end)
  M.at(from + len, function() M.field(portname, mask):clear_value() end)
end
function M.snap(path)
  for tag, scr in pairs(manager.machine.screens) do scr:snapshot(path) return end
end
function M.space(tag) return manager.machine.devices[tag].spaces["program"] end
function M.dump(tag, addr, len, path)
  local sp = M.space(tag)
  local f = io.open(path, "wb")
  local t = {}
  for i = 0, len - 1 do t[#t + 1] = string.char(sp:read_u8(addr + i)) end
  f:write(table.concat(t)); f:close()
end
function M.start(everyframe)
  emu.register_frame_done(function()
    M.frame = M.frame + 1
    if everyframe then everyframe(M.frame) end
    for _, a in ipairs(M.actions) do
      if a.f == M.frame then a.fn() end
    end
  end)
end
return M
