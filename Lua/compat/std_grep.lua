-- std_grep.lua: grep, egrep, fgrep for the built-in shell, after GNU grep 3.7. The text is searched in blocks: lines without a match cost next to nothing.
local C, N, _, _, _, tick, _, L = ...
local sub, find, byte, match, gsub, gmatch, concat = string.sub, string.find, string.byte, string.match, string.gsub, string.gmatch, table.concat
local attr, sattr = lfs.attributes, lfs.symlinkattributes
local LONG = { ['basic-regexp'] = 'G', ['extended-regexp'] = 'E', ['fixed-strings'] = 'F', ['perl-regexp'] = 'P', regexp = 'e', file = 'f', ['ignore-case'] = 'i', ['no-ignore-case'] = 'j', ['word-regexp'] = 'w', ['line-regexp'] = 'x', ['null-data'] = 'z',
  ['no-messages'] = 's', ['invert-match'] = 'v', ['max-count'] = 'm', ['byte-offset'] = 'b', ['line-number'] = 'n', ['line-buffered'] = 'U', ['with-filename'] = 'H', ['no-filename'] = 'h', label = 'label', ['only-matching'] = 'o', quiet = 'q', silent = 'q',
  ['binary-files'] = 'binary', text = 'a', directories = 'd', devices = 'D', recursive = 'r', ['dereference-recursive'] = 'R', include = 'include', exclude = 'exclude', ['exclude-from'] = 'exclude-from', ['exclude-dir'] = 'exclude-dir',
  ['files-without-match'] = 'L', ['files-with-matches'] = 'l', count = 'c', ['initial-tab'] = 'T', null = 'Z', ['before-context'] = 'B', ['after-context'] = 'A', context = 'C', color = 'color', colour = 'color', binary = 'U', ['group-separator'] = 'separator',
  ['no-group-separator'] = 'noseparator', help = 'help', version = 'version' }
local VALUED = { e = true, f = true, m = true, A = true, B = true, C = true, d = true, D = true, label = true, binary = true, include = true, exclude = true, ['exclude-from'] = true, ['exclude-dir'] = true, separator = true }
local compiled, ncompiled = {}, 0
C.grep = function(_, argv, input, out, err)
  local f, files, patterns, given, k = {}, {}, {}, false, 2
  local includes, excludes, dirs = {}, {}, {}
  local usage = "Usage: grep [OPTION]... PATTERNS [FILE]...\nTry 'grep --help' for more information.\n"
  local function lines_of(text) for l in gmatch(text .. '\n', '([^\n]*)\n') do patterns[#patterns + 1] = l end given = true end
  local function set(c, v)                                               -- -> exit code when something is wrong
    if c == 'e' then lines_of(v)
    elseif c == 'f' then
      local text if v == '-' then text = type(input) == 'table' and input:all() or input else text = attr(v, 'mode') ~= 'directory' and file.reads(v) end
      if not text then err('grep: ' .. v .. ': ' .. (attr(v, 'mode') and 'Is a directory' or 'No such file or directory') .. '\n') return 2 end
      given = true if text ~= '' then lines_of((gsub(text, '\n$', ''))) end
    elseif c == 'm' then f.m = match(v, '^%s*[+-]?%d+$') and tonumber(v) if not f.m then err('grep: invalid max count\n') return 2 end if f.m < 0 then f.m = nil end
    elseif c == 'A' or c == 'B' or c == 'C' then local n = match(v, '^%d+$') if not n then err('grep: ' .. v .. ': invalid context length argument\n') return 2 end f[c] = tonumber(n)
    elseif c == 'include' then includes[#includes + 1] = v elseif c == 'exclude' then excludes[#excludes + 1] = v elseif c == 'exclude-dir' then dirs[#dirs + 1] = (gsub(v, '(.)/+$', '%1'))
    elseif c == 'exclude-from' then for l in gmatch(file.reads(v) or '', '[^\n]+') do excludes[#excludes + 1] = l end
    elseif c == 'separator' then f.separator = v elseif c == 'noseparator' then f.separator = false
    elseif c == 'E' or c == 'F' or c == 'P' or c == 'G' then f.kind = c
    elseif c == 'y' or c == 'i' then f.i = true elseif c == 'j' then f.i = nil
    elseif c == 'I' then f.binary = 'without-match'
    elseif c == 'h' then f.h, f.H = true, nil elseif c == 'H' then f.H, f.h = true, nil
    elseif c == 'l' or c == 'L' then f.l, f.L = c == 'l', c == 'L'
    else f[c] = v or true end
  end
  local digits
  while argv[k] do
    local v = argv[k]
    k = k + 1
    if v == '--' then for j = k, #argv do files[#files + 1] = argv[j] end break end
    if find(v, '^%-%-') then
      local name, eq, value = match(v, '^%-%-([^=]*)(=?)(.*)$')
      local c = LONG[name]
      if not c and name ~= '' then local hits, kinds = {}, 0 for n, x in next, LONG do if sub(n, 1, #name) == name then if not hits[x] then hits[x] = true kinds = kinds + 1 end c = x end end if kinds ~= 1 then c = nil end end
      if not c then err("grep: unrecognized option '" .. v .. "'\n" .. usage) return 2 end
      if c == 'help' then out(usage) return 0 elseif c == 'version' then out('grep (built in) 3.7\n') return 0 end
      if VALUED[c] then if eq == '' then value = argv[k] k = k + 1 end if not value then err("grep: option '--" .. name .. "' requires an argument\n" .. usage) return 2 end
      elseif eq == '' or c ~= 'color' then value = nil end
      local bad = set(c, value) if bad then return bad end
    elseif find(v, '^%-.') then
      local j = 2
      while j <= #v do
        local c = sub(v, j, j) j = j + 1
        if find(c, '%d') then digits = (digits and j > 3 and digits or '') .. c f.C = tonumber(digits)
        elseif VALUED[c] then
          local value = sub(v, j) if value == '' then value = argv[k] k = k + 1 end
          if not value then err("grep: option requires an argument -- '" .. c .. "'\n" .. usage) return 2 end
          local bad = set(c, value) if bad then return bad end
          break
        elseif c == 'V' then out('grep (built in) 3.7\n') return 0
        elseif find('EFGPiywxzsvbnHhoqaIrRLlcTZU', c, 1, true) then set(c)
        else err("grep: invalid option -- '" .. c .. "'\n" .. usage) return 2 end
      end
    else files[#files + 1] = v end
  end
  if not given then if not files[1] then err(usage) return 2 end lines_of(table.remove(files, 1)) end
  if f.kind == nil then f.kind = argv[1] == 'egrep' and 'E' or argv[1] == 'fgrep' and 'F' or 'G' end
  local before, after = f.B or f.C, f.A or f.C
  if f.o or f.l or f.L or f.c or f.q then if f.l or f.L or f.c or f.q then before, after = nil, nil end end
  local separator = f.separator if separator == nil then separator = '--' end
  local sep = f.z and '\0' or '\n'

  if (f.m == 0 or #patterns == 0 and not f.v or #patterns == 1 and patterns[1] == '' and f.v and not f.x and not f.w) and not f.L then return 1 end      -- nothing can be selected
  -- all patterns as one matcher
  local re
  if #patterns > 0 then
    local text = concat(patterns, '\n')
    local dialect = (f.kind == 'P' and 'perl' or 'grep') .. (f.x and 'x' or f.w and 'w' or '')
    local key = concat({ dialect, f.kind, f.i and 'i' or '', sep, text }, '\1')
    re = compiled[key]
    if not re then
      if f.kind == 'F' then for n, p in ipairs(patterns) do patterns[n] = gsub(p, '[%[%].*^$\\]', '\\%0') end text = concat(patterns, '\n') end
      local e re, e = N.shell_regex(text, f.kind == 'E', f.i, false, dialect, sep)
      if not re then err('grep: ' .. e .. '\n') return 2 end
      if ncompiled > 200 then compiled, ncompiled = {}, 0 end compiled[key] = re ncompiled = ncompiled + 1
    end
  else re = function() end end

  local status, many = 1, #files > 1
  local function trouble(name, text) if not f.s then err('grep: ' .. name .. ': ' .. text .. '\n') end status = 2 end
  local lastgroup, used = 0, false                                       -- "--" stands between groups of lines, also of two files
  local hit = false
  local target = L.targets[out] and not f.q and not f.c and not f.l and not f.L and (not f.m or f.m > 1) and L.targets[out]
  local function search(r, name)                                         -- r: a Reader -> number of selected lines
    local shown = name or f.label or '(standard input)'
    local with = f.H or many and not f.h
    local quiet, count, left = f.c or f.l or f.L or f.q, 0, f.m or math.huge
    local number, offset, lastout, pending = 0, 0, -1, 0                 -- lines and bytes before this block; line written last; lines still to write behind a match
    local held = {}                                                      -- the last lines before this one, for -B
    local binary, told = false, false
    local plain = not (f.n or f.b or f.T or with) and not f.o
    local numbered = f.n or before or after
    local t, n = {}, 0
    local function put(s) n = n + 1 t[n] = s if n > 200 then out(concat(t, '', 1, n)) n = 0 end end
    local function head(mark, at)
      if with then if f.Z then put(shown .. '\0') else put(shown .. mark) end end
      if f.n then put(f.T and ('%2d'):format(number) .. mark or number .. mark) end
      if f.b then put(at .. mark) end
      if f.T and (with or f.n or f.b) then put('\t') end
    end
    local function show(text, at, selected)                              -- one line, or with -o its matches (with -v those are in the lines around)
      local mark = selected and ':' or '-'
      if not f.o then if not plain then head(mark, at) end put(text) put(sep)
      elseif selected ~= (f.v == true) then
        local p = 1
        while true do
          local x, y = re(text, p, 1)
          if not x or x > #text then break end
          if y >= x then head(mark, at + x - 1) put(sub(text, x, y)) put(sep) p = y + 1 else p = x + 1 end
        end
      end
      lastout = number
    end
    if left == 0 then return 0 end
    local rest = ''
    local over = false
    while not over do
      local chunk = r:pull()
      if not chunk then if r.reason then trouble(shown, r.reason) end if rest == '' then break end chunk = rest .. (sub(rest, -1) == sep and '' or sep) rest = '' over = true
      else
        if rest ~= '' then chunk = rest .. chunk end
        local stop = match(chunk, sep == '\n' and '^.*\n()' or '^.*%z()')
        if not stop then rest = chunk goto continue end
        rest = sub(chunk, stop) chunk = sub(chunk, 1, stop - 1)
      end
      if not binary and not f.a and not f.z and f.binary ~= 'text' and find(chunk, '\0', 1, true) then
        if f.binary == 'without-match' then return 0 end
        binary = true
      end
      if binary then chunk = gsub(chunk, '%z', '\n') end                 -- GNU grep takes them for the ends of lines
      local hushed = quiet or binary
      do
        local pos, len = 1, #chunk
        local x = re(chunk, 1, 1)
        while pos <= len do
          local stop                                                     -- the end of this line
          if hushed or not (before or after or f.v) then
            if f.v then stop = find(chunk, sep, pos, true)
            else                                                         -- straight to the line with the next match
              if not x or x > len then if numbered then local _, c = gsub(sub(chunk, pos), sep == '\n' and '\n' or '%z', '') number = number + c end break end
              if x > pos then local seg = sub(chunk, pos, x - 1) local from = match(seg, sep == '\n' and '^.*\n()' or '^.*%z()') if from then if numbered then local _, c = gsub(sub(seg, 1, from - 1), sep == '\n' and '\n' or '%z', '') number = number + c end pos = pos + from - 1 end end
              stop = find(chunk, sep, x, true)
            end
          else stop = find(chunk, sep, pos, true) end
          number = number + 1
          local selected = x ~= nil and x <= stop
          if selected then x = stop < len and re(chunk, stop + 1, 1) or nil end
          local wanted = selected ~= (f.v == true)
          if wanted and left > 0 then
            count = count + 1 left = left - 1 hit = true
            if f.q then return count end
            if binary and not quiet then out(concat(t, '', 1, n)) err('grep: ' .. shown .. ': binary file matches\n') return count end
            if f.l or f.L then return count end
            if not hushed then
              if (before or after) and used and separator and number - 1 - math.min(before or 0, #held) ~= lastout then put(separator) put('\n') end
              if before then
                local now = number
                for h = 1, #held do local v = held[h] number = v[2] show(v[1], v[3], false) end
                number = now held = {}
              end
              used = true
              show(sub(chunk, pos, stop - 1), offset + pos - 1, true)
              pending = after or 0
            end
          elseif not hushed then
            if left == 0 and pending == 0 then over = true
            elseif pending > 0 then pending = pending - 1 show(sub(chunk, pos, stop - 1), offset + pos - 1, false)
            elseif before and before > 0 then held[#held + 1] = { sub(chunk, pos, stop - 1), number, offset + pos - 1 } if #held > before then table.remove(held, 1) end end
          end
          if left == 0 and (pending == 0 or hushed) then
            over = true
            if r.file then local tail = sub(chunk, stop + 1) .. rest if tail ~= '' then r.chunk, r.pos = tail, 1 end end      -- what follows is for the next command
            break
          end
          pos = stop + 1
        end
        offset = offset + len
      end
      tick()
      ::continue::
    end
    if n > 0 then out(concat(t, '', 1, n)) end
    return count
  end
  local function report(count, name)
    local shown = name or f.label or '(standard input)'
    if f.q then return end
    if f.c and not (f.l or f.L) then out(((f.H or many and not f.h) and shown .. (f.Z and '\0' or ':') or '') .. count .. '\n') end
    if f.l and count > 0 or f.L and count == 0 then out(shown .. (f.Z and '\0' or '\n')) end
  end
  local done = false
  local function one(name, command)                                      -- a file. command: named on the command line
    if done then return end
    if name == '-' or name == '/dev/stdin' then
      local r = type(input) == 'table' and input or L.reader(input)
      if target and r.path and r.file then local a, b = attr(r.path), attr(target) if a and b and a.ino == b.ino and a.dev == b.dev then trouble('(standard input)', 'input file is also the output') return end end
      report(search(r, name ~= '-' and name or nil), name ~= '-' and name or nil) return
    end
    local info = attr(name)
    if info and info.mode == 'directory' then if f.d ~= 'skip' then trouble(name, 'Is a directory') end return end
    if target and info then L.flush() local b = attr(target) if b and b.ino == info.ino and b.dev == info.dev then trouble(name, 'input file is also the output') return end end
    local h <close> = io.open(name, 'rb')
    if not h then trouble(name, info and 'Permission denied' or 'No such file or directory') return end
    report(search(setmetatable({ file = h }, L.Reader), name), name)
    if f.q and hit then done = true end
  end
  local function fits(list, name, whole)                                 -- --include, --exclude: the name, or any end of the path
    for _, p in ipairs(list) do
      local o = L.pattern(p)
      if L.matches(o, name) then return true end
      if whole then if L.matches(o, whole) then return true end for tail in function() whole = match(whole, '^[^/]*/+(.*)$') return whole end do if L.matches(o, tail) then return true end end end
    end
    return false
  end
  local function skipped(name, path) if #includes > 0 and not fits(includes, name, path) then return true end return fits(excludes, name, path) end
  if f.r or f.R or f.d == 'recurse' then
    local bare = #files == 0
    if bare then files[1] = '.' end
    if not f.h then many = true end
    local seen = {}
    local function visit(path, top)
      if done then return end
      tick()
      local name = match(path, '[^/]+$') or path
      local mode = sattr(path, 'mode')
      if mode == 'link' then if not top and not f.R then return end mode = attr(path, 'mode') if not mode then trouble(path, 'No such file or directory') return end end
      if mode == 'directory' then
        if #dirs > 0 and (path ~= '.' and fits(dirs, name)) then return end
        local a = attr(path) local id = a.dev .. ':' .. a.ino
        if seen[id] then if not f.s then err('grep: ' .. path .. ': warning: recursive directory loop\n') end return end
        seen[id] = true
        local names = {} for n in lfs.dir(path) do if n ~= '.' and n ~= '..' then names[#names + 1] = n end end table.sort(names)
        for _, n in ipairs(names) do visit(bare and path == '.' and n or path .. (sub(path, -1) == '/' and '' or '/') .. n) end
        seen[id] = nil
      elseif not mode then trouble(path, 'No such file or directory')
      elseif (mode == 'file' or top) and not skipped(name, path) then one(path) end
    end
    if #files == 1 and attr(files[1], 'mode') ~= 'directory' and not f.H then many = false end
    for _, p in ipairs(files) do if p == '-' then one(p) else visit(p, true) end end
  else
    if #files == 0 then files[1] = '-' end
    for _, p in ipairs(files) do if p == '-' or not (#includes > 0 or #excludes > 0) or attr(p, 'mode') == 'directory' or not skipped(p) then one(p, true) end end
  end
  if f.q and hit then return 0 end
  return status == 2 and 2 or hit and 0 or 1
end
C.egrep = function(st, a, ...) a[1] = 'egrep' return C.grep(st, a, ...) end
C.fgrep = function(st, a, ...) a[1] = 'fgrep' return C.grep(st, a, ...) end
