-- What the line functions of `file` say when the file cannot be written or is a folder, as the original 1.3.8-20261225 answered on 2026-12-27. Nothing is made: the folder is not there.
local D = os.tmpname() os.remove(D) local p, bad = D .. '/none/x', 0 local dir = D:match('^(.*)/')
local function eq(name, want, ...) local r = table.pack(file[name](...)) local got = tostring(r[1]) .. ' ' .. tostring(r[2]) if got ~= want then bad = bad + 1 sys.log('FAIL ' .. name .. ': ' .. got .. ', want ' .. want) end end
local none = 'false ' .. p .. ': No such file or directory'
eq('set_line', none, p, 1, 'x') eq('set_lines', none, p, { 'x' }) eq('insert_line', none, p, 1, 'x') eq('insert_lines', none, p, 1, { 'x' }) eq('remove_line', 'false Out of range', p, 1) eq('writes', none, p, 'x') eq('appends', none, p, 'x')
eq('set_line', 'false Not a file', dir, 1, 'x') eq('set_lines', 'false ' .. dir .. ': Is a directory', dir, { 'x' }) eq('insert_line', 'false Not a file', dir, 1, 'x') eq('remove_line', 'false Not a file', dir, 1)
assert(bad == 0, bad .. ' answers differ') sys.log('LINE ERRORS OK')
