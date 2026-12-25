-- std_lang.lua: the language of the built-in shell: tokens, grammar, expansion, running. std_builtins.lua has the commands that belong to it, std_shell.lua the programs.
-- The model is dash 0.5.11 (order of expansion, texts, exit codes); with st.bash the additions of bash. Commands are read and run one by one, as a real shell does: a mistake in line 9 does not stop line 8.
-- A tree node is a table with t = 'cmd', 'seq', 'if', …: see "running". A word is a list of parts: {s=text, q=quoted} | {v=name, …} | {c=program} | {a=arithmetic word}, q = inside double quotes.
local P, N, C = ...
local L = {}
local sub, find, byte, match, char, gsub, gmatch, concat, unpack = string.sub, string.find, string.byte, string.match, string.char, string.gsub, string.gmatch, table.concat, table.unpack
local attr, getenv = lfs.attributes, os.getenv
local function set(s) local t = {} for w in gmatch(s, '%S+') do t[w] = true end return t end
L.set = set

-- ---------- errors ----------
-- error objects: {exit=n} ends this shell, {abort=n} a mistake a plain builtin made (the shell goes on), {late=true} the time of `timeout` is over.
local function warn(st, msg, line)
  local e = st.fds[2] if not e then return end
  local at = line or st.line
  if st.bash then e((st.zero or 'bash') .. ': line ' .. at .. ': ' .. (st.cmdname and st.cmdname .. ': ' or '') .. msg .. '\n')
  else e((st.zero or 'sh') .. ': ' .. at .. ': ' .. (st.cmdname and st.cmdname .. ': ' or '') .. msg .. '\n') end
end
local function fail(st, msg, code)                                       -- a mistake that ends the shell, or the builtin it happens in
  if msg then warn(st, msg) end
  code = code or st.bash and 1 or 2
  if code == 127 and st.sub then code = 1 end                           -- bash: only the outermost shell ends with 127
  if st.plain then error({ abort = code }, 0) end
  error({ exit = code, discard = st.bash and code == 1 }, 0)
end
L.warn, L.fail = warn, fail

-- ---------- tokens and grammar ----------
local KEYWORD = set '! { } case do done elif else esac fi for if in then until while'
local ENDS = set 'eof ) ;; do done elif else esac fi then } ;& ;;&'      -- what can follow a list
local NAME = { eof = 'end of file', ['\n'] = 'newline', redir = 'redirection', word = 'word' }
local SPECIALS = '*@#?-$!0123456789'
local META = "[ \t\n;&|<>()'\"\\$`]"
local ANSI = { a = '\a', b = '\b', e = '\27', E = '\27', f = '\f', n = '\n', r = '\r', t = '\t', v = '\v', ['\\'] = '\\', ["'"] = "'", ['"'] = '"', ['?'] = '?' }
local function lit(w, s, q)                                              -- adds text to a word
  local l = w[#w]
  if l and l.s and l.q == q then l.s = l.s .. s else w[#w + 1] = { s = s, q = q } end
end
local function plaintext(w) local t = {} for k, p in ipairs(w) do t[k] = p.s or '' end return concat(t) end
local SPECIAL = set '. : break continue eval exec exit export local readonly return set shift times trap unset'
L.SPECIAL = SPECIAL

function L.parser(src, st, line)                                         -- -> function(how): 1 a line of commands, 2 all of it, 'text' the parts of a here-document. Second result: true at the end
  src = src or ''
  local i, n, last, pushed = 1, #src, nil, false
  local bash, alias, using, blank = st.bash, st.alias, {}, false
  local docs = {}                                                        -- here-documents whose text comes after this line
  local wd, wtext, quoted, rd, rawmark, regexword                        -- of the last token: parts, the text when it is one plain word, has quotes; the redirection
  local list, command, parts, readtoken
  line = line or 1

  local function count(a, b) if find(src, '\n', a, true) then local _, k = gsub(sub(src, a, b), '\n', '') line = line + k end end
  local function bnl() while byte(src, i) == 92 and byte(src, i + 1) == 10 do i = i + 2 line = line + 1 end end      -- "\ newline" is nothing
  local function syntax(msg)
    st.line = line
    if bash then
      local e, name = st.fds[2], (st.zero or 'bash') .. (st.cmdname == 'eval' and ': eval' or st.script and '' or ': -c')
      if e then
        if msg.near then
          local text, k = '', 0 for l in gmatch(src .. '\n', '([^\n]*)\n') do k = k + 1 if k == line then text = l break end end
          e(('%s: line %d: syntax error near unexpected token `%s\'\n%s: line %d: `%s\'\n'):format(name, line, msg.near, name, line, text))
        elseif msg.close then e(('%s: line %d: unexpected EOF while looking for matching `%s\'\n%s: line %d: syntax error: unexpected end of file\n'):format(name, msg.at or line, msg.close, name, line + 1))
        else e(('%s: line %d: %s\n'):format(name, line, msg.text or 'syntax error: unexpected end of file')) end
      end
      if st.plain or st.cmdname == 'eval' then error({ abort = 2 }, 0) end
      error({ exit = 2 }, 0)
    end
    fail(st, 'Syntax error: ' .. msg[1])
  end
  local function named(t) return NAME[t] or '"' .. t .. '"' end
  local function unexpected(want)
    local s = named(last) .. ' unexpected' .. (want and ' (expecting ' .. named(want) .. ')' or '')
    if last == 'eof' then line = bash and line + (byte(src, n) == 10 and 0 or 1) or line return syntax { s } end
    if last == '\n' then line = bash and line - 1 or line return syntax { s, near = 'newline' } end
    return syntax { s, near = last == 'word' and plaintext(wd) or last == 'redir' and rd.op or last }
  end

  local function program()                                               -- after "$(": the commands up to ")"
    local d, p, l, w, x, q, r, m, u = docs, pushed, last, wd, wtext, quoted, rd, rawmark, regexword
    local open = line
    docs, pushed, rawmark, regexword = {}, false, false, false
    local body = list(2)
    if readtoken() ~= ')' then if bash and last == 'eof' then syntax { '', close = ')', at = open } end unexpected(')') end
    docs, pushed, last, wd, wtext, quoted, rd, rawmark, regexword = d, p, l, w, x, q, r, m, u
    return body
  end
  local function backquote(w, q)
    local b, from = {}, line i = i + 1
    while true do
      local e = find(src, '[`\\]', i)
      if not e or e == n and byte(src, e) == 92 then count(i, n) syntax { 'EOF in backquote substitution', close = '`', at = from } end
      if e > i then b[#b + 1] = sub(src, i, e - 1) count(i, e - 1) end
      i = e + 1
      if byte(src, e) == 96 then break end
      local d = sub(src, i, i) i = i + 1
      if d == '\n' then line = line + 1
      elseif d == '\\' or d == '`' or d == '$' or q and d == '"' then b[#b + 1] = d
      else b[#b + 1] = '\\' .. d end
    end
    w[#w + 1] = { c = L.parser(concat(b), st, bash and from or 1)(2) or false, q = q }
  end
  local function name()                                                  -- letters, digits, "_"; also across "\ newline"
    local s = match(src, '^[%w_]*', i) i = i + #s
    while byte(src, i) == 92 and byte(src, i + 1) == 10 do bnl() local more = match(src, '^[%w_]*', i) s = s .. more i = i + #more end
    return s
  end
  local function braces(w, mode)                                         -- at "{" after "$"
    local q = mode ~= 'b'
    local p, inner = { q = q }, q and (mode == 'h' and 'h' or 'd') or 'b'
    w[#w + 1] = p
    i = i + 1 bnl()
    local c = sub(src, i, i)
    if bash and c == '!' and find(src, '^[%a_@*#%d]', i + 1) then p.ref = true i = i + 1 c = sub(src, i, i) end
    if find(c, '^[%a_]') then p.v = name()
    elseif find(c, '^%d') then p.v = match(src, '^%d+', i) i = i + #p.v
    elseif c == '#' then
      i = i + 1 bnl()
      if find(src, '^[%w_]', i) then p.len = true p.v = name()
      else
        local d = sub(src, i, i)
        if d ~= '}' and d ~= '' and find(SPECIALS, d, 1, true) and sub(src, i + 1, i + 1) == '}' then p.len = true p.v = d i = i + 1 else p.v = '#' end
      end
    elseif c ~= '' and c ~= '}' and find(SPECIALS, c, 1, true) then p.v = c i = i + 1
    else p.bad = true end
    bnl() c = sub(src, i, i)
    if bash and c == '[' and p.v and not p.bad then p.idx = {} i = i + 1 parts(p.idx, 'i', ']') bnl() c = sub(src, i, i) end
    if p.ref and (c == '*' or c == '@') and sub(src, i + 1, i + 1) == '}' then p.prefix = c i = i + 1 c = '}' end
    if c == '}' and not p.bad then i = i + 1 return end
    if not p.len and not p.bad then
      local d = c == ':' and sub(src, i + 1, i + 1) or ''
      if d ~= '' and find('-=?+', d, 1, true) then p.colon = true i = i + 1 c = d end
      if c ~= '' and find('-=?+', c, 1, true) then p.op = c i = i + 1
      elseif c == '#' or c == '%' then
        i = i + 1 bnl() inner = 'b' p.op = c
        if sub(src, i, i) == c then p.op = c .. c i = i + 1 end
      elseif bash and c == ':' then p.op = ':' i = i + 1 inner = 'd'
      elseif bash and c == '/' then
        i = i + 1 p.op = '/' c = sub(src, i, i)
        if c == '/' or c == '#' or c == '%' then p.kind = c i = i + 1 end
        p.pat = {} inner = 'b'
        if parts(p.pat, 'b', '/}') == '}' then p.w = {} return end
      elseif bash and (c == '^' or c == ',') then p.op = c i = i + 1 if sub(src, i, i) == c then p.op = c .. c i = i + 1 end inner = 'b'
      elseif bash and c == '@' then p.op = '@' i = i + 1
      else p.bad = true end
    else p.bad = true end
    p.w = {} parts(p.w, inner, '}')
  end
  local function dollar(w, mode)                                         -- at "$"
    local q = mode ~= 'b'
    i = i + 1 bnl()
    local c = sub(src, i, i)
    if c == '(' then
      i = i + 1 bnl()
      if sub(src, i, i) == '(' and not (bash and not L.closes(src, i + 1)) then
        i = i + 1
        local a = {} parts(a, 'a')
        w[#w + 1] = { a = a, q = q }
      else w[#w + 1] = { c = program() or false, q = q } end
    elseif c == '{' then braces(w, mode)
    elseif find(c, '^[%a_]') then w[#w + 1] = { v = name(), q = q, bare = true }
    elseif c ~= '' and find(SPECIALS, c, 1, true) then i = i + 1 w[#w + 1] = { v = c, q = q }
    elseif bash and not q and c == '"' then return                       -- $"…": a text to translate
    elseif bash and not q and c == "'" then
      local t = {} i = i + 1
      while true do
        local e = find(src, "['\\]", i) if not e then syntax { 'Unterminated quoted string', close = "'" } end
        t[#t + 1] = sub(src, i, e - 1) i = e + 1
        if byte(src, e) == 39 then break end
        c = sub(src, i, i)
        local o, x, u = match(src, '^[0-7][0-7]?[0-7]?', i), match(src, '^x(%x%x?)', i), match(src, '^[uU](%x+)', i)
        if o then t[#t + 1] = char(tonumber(o, 8) & 255) i = i + #o elseif x then t[#t + 1] = char(tonumber(x, 16)) i = i + 1 + #x
        elseif u then u = sub(u, 1, c == 'u' and 4 or 8) t[#t + 1] = utf8.char(tonumber(u, 16)) i = i + 1 + #u
        elseif c == 'c' then t[#t + 1] = char(byte(src, i + 1) & 31) i = i + 2
        else t[#t + 1] = ANSI[c] or '\\' .. c i = i + 1 end
      end
      quoted = true lit(w, concat(t), true)
    else lit(w, '$', q) end
  end
  -- mode: 'b' plain text, 'd' inside "…", 'h' a here-document, 'a' inside $((…)), 'i' an index of an array. close: the characters that end it (inside ${…}); the result is the one found.
  function parts(w, mode, close)
    local base = mode == 'b' or mode == 'i'
    local q, inner, level, from = not base, false, 0, line
    local stop
    if mode == 'a' then stop = "[()\"\\$`]" elseif mode == 'i' then stop = "[]['\"\\$`]" elseif base then stop = close and '[' .. close .. "'\"\\$`]" or regexword and "[ \t\n()'\"\\$`]" or META
    else stop = close and "[}\"\\$`]" or '["\\$`]' end
    while true do
      if i > n then
        if mode == 'a' then syntax { "Missing '))'", close = ')', at = from } elseif mode == 'd' then syntax { 'Unterminated quoted string', close = '"', at = from } elseif close then syntax { "Missing '}'", close = '}', at = from } end
        return
      end
      local e = find(src, stop, i) or n + 1
      if e > i then local s = sub(src, i, e - 1) if find(s, '\n', 1, true) then count(i, e - 1) end lit(w, s, q) i = e end
      if e <= n then
        local c = sub(src, i, i)
        if c == '$' then if rawmark then lit(w, '$', q) i = i + 1 else dollar(w, mode == 'i' and 'b' or mode) end
        elseif c == '`' then if rawmark then lit(w, '`', q) i = i + 1 else backquote(w, q) end
        elseif c == '\\' then
          local d = sub(src, i + 1, i + 1) i = i + 2
          if d == '\n' then line = line + 1
          elseif base then quoted = true lit(w, d == '' and '\\' or d, true)
          elseif d == '\\' or d == '`' or d == '$' or d == '"' and (mode ~= 'h' or close) or d == '}' and close then lit(w, d, true)
          else lit(w, '\\' .. d, true) end
        elseif base then
          if close and find(close, c, 1, true) and level == 0 then i = i + 1 return c end
          if c == "'" then
            local z = find(src, "'", i + 1, true) quoted = true
            if not z then local at = line count(i, n) syntax { 'Unterminated quoted string', close = "'", at = at } end
            count(i, z) lit(w, sub(src, i + 1, z - 1), true) i = z + 1
          elseif c == '"' then i = i + 1 quoted = true if byte(src, i) == 34 then i = i + 1 lit(w, '', true) else local r, k = regexword, #w regexword = false parts(w, 'd') regexword = r if not bash and w[k + 2] then lit(w, '', true) end end
          elseif mode == 'i' then level = level + (c == '[' and 1 or -1) lit(w, c, false) i = i + 1
          elseif regexword and c == '(' then level = level + 1 lit(w, c, false) i = i + 1
          elseif regexword and c == ')' and level > 0 then level = level - 1 lit(w, c, false) i = i + 1
          elseif regexword and level > 0 then lit(w, c, false) i = i + 1
          else return end
        elseif c == '"' then
          i = i + 1
          if close then inner = not inner elseif mode == 'd' then return elseif mode == 'h' or not bash then lit(w, '"', true) end      -- dash keeps it in $((…))
        elseif c == '}' then i = i + 1 if not inner then return c end lit(w, c, true)
        elseif c == '(' then i = i + 1 level = level + 1 lit(w, c, true)
        else                                                             -- ")" of an arithmetic expression
          i = i + 1
          if level > 0 then level = level - 1 lit(w, c, true)
          else bnl() if byte(src, i) == 41 then i = i + 1 return end lit(w, c, true) end
        end
      end
    end
  end

  local function heredocs()                                              -- at the beginning of the line after "<<"
    local d = docs docs = {}
    for _, r in ipairs(d) do
      local body, at, joined = {}, line, false
      while i <= n do
        local e = find(src, '\n', i, true)
        local t = sub(src, i, (e or n + 1) - 1)
        if r.strip and not joined then t = gsub(t, '^\t+', '') end
        i = (e or n) + 1 line = line + 1
        if not joined and t == r.delim then break end
        body[#body + 1] = e and t .. '\n' or t
        joined = not r.quoted and #match(t, '\\*$') % 2 == 1
      end
      if r.quoted then r.w = { { s = concat(body), q = true } } else r.w = L.parser(concat(body), st, at)('text') end
    end
  end
  local function word()
    quoted, wtext = false, nil
    local w, e = {}, find(src, META, i) or n + 1
    if regexword then parts(w, 'b')
    else
      if e > i then w[1] = { s = sub(src, i, e - 1), q = false } i = e end
      if e <= n and find(src, "^['\"\\$`]", e) then parts(w, 'b') end
    end
    if not quoted and #w == 1 then wtext = w[1].s end
    wd = w
    return 'word'
  end
  local function redirection(fd)
    local c = sub(src, i, i) i = i + 1 bnl()
    local d = sub(src, i, i)
    rd = { fd = fd or c == '<' and 0 or 1, op = c }
    if d == '>' or c == '<' and d == '<' or d == '&' or c == '>' and d == '|' then
      if not (c == '<' and d == '|') then
        i = i + 1 rd.op = c .. d
        if rd.op == '<<' then bnl() local x = sub(src, i, i) if x == '-' then rd.strip = true i = i + 1 elseif x == '<' then rd.op = '<<<' i = i + 1 end end
      end
    end
    return 'redir'
  end
  local function rawtoken()
    while true do
      i = find(src, '[^ \t]', i) or n + 1
      local c = byte(src, i)
      if not c then return 'eof' end
      if regexword and c ~= 10 then return word() end
      if c == 35 then i = find(src, '\n', i, true) or n + 1
      elseif c == 92 and byte(src, i + 1) == 10 then i = i + 2 line = line + 1
      elseif c == 10 then i = i + 1 line = line + 1 if docs[1] then heredocs() end return '\n'
      elseif c == 38 then                                                -- &
        i = i + 1 bnl() c = byte(src, i)
        if c == 38 then i = i + 1 return '&&' end
        if c == 62 then redirection(1) rd.op = rd.op == '>>' and '&>>' or '&>' return 'redir' end        -- of bash; a plain "&" and a ">" mean nothing sensible
        return '&'
      elseif c == 124 then
        i = i + 1 bnl() c = byte(src, i)
        if c == 124 then i = i + 1 return '||' end
        if bash and c == 38 then i = i + 1 return '|&' end
        return '|'
      elseif c == 59 then
        i = i + 1 bnl()
        if byte(src, i) == 59 then i = i + 1 if bash and byte(src, i) == 38 then i = i + 1 return ';;&' end return ';;' end
        if bash and byte(src, i) == 38 then i = i + 1 return ';&' end
        return ';'
      elseif c == 40 or c == 41 then i = i + 1 return char(c)
      elseif c == 60 or c == 62 then
        if bash and byte(src, i + 1) == 40 then                          -- <(…) >(…)
          i = i + 2 wd, wtext, quoted = {}, nil, false
          local body = program() wd = { { sub_ = c == 60 and '<' or '>', c = body or false, q = true } }
          return 'word'
        end
        return redirection()
      else
        if c >= 48 and c <= 57 then
          local d = match(src, bash and '^(%d+)[<>]' or '^(%d)[<>]', i)
          if d then i = i + #d return redirection(tonumber(d)) end
        end
        return word()
      end
    end
  end
  function readtoken(kw, nl, al)                                         -- kw: look for keywords, nl: skip newlines, al: replace aliases
    while true do
      local t = pushed and last or rawtoken()
      pushed = false
      if nl then while t == '\n' do t = rawtoken() end end
      last = t
      if t ~= 'word' or quoted or not wtext then return t end
      if kw and KEYWORD[wtext] then last = wtext return last end
      local a = (al or blank) and (not bash or st.shopt and st.shopt.expand_aliases) and alias[wtext]
      blank = false
      if not a then return t end
      local left = n - i + 1
      if using[wtext] and left + #wtext > using[wtext] then return t end       -- still inside the text of this alias
      using[wtext] = left
      src = a .. sub(src, i) i, n = 1, #a + left
      blank = find(a, '[ \t]$') ~= nil
    end
  end

  local function target(r)                                               -- the word after a redirection
    if r.op == '<<' then
      rawmark = true local t = readtoken() rawmark = false
      if t ~= 'word' then unexpected() end
      r.quoted, r.delim = quoted, plaintext(wd) docs[#docs + 1] = r
    else
      if readtoken() ~= 'word' then unexpected() end
      r.w = wd
    end
    return r
  end
  local function assignment()                                            -- NAME=value; bash: NAME+=value NAME[index]=value NAME=(…)
    local f = wd[1]
    if not f or not f.s or f.q then return end
    local v, eq = match(f.s, '^([%a_][%w_]*)=()')
    local a
    if v then a = { v = v }
    elseif bash then
      v, eq = match(f.s, '^([%a_][%w_]*)%+=()')
      if v then a = { v = v, add = true }
      else
        local open = match(f.s, '^[%a_][%w_]*()%[')
        if not open then return end
        local whole = 1                                                  -- the index can have parts of its own: look for "]=" in the plain ones
        while wd[whole] and not (wd[whole].s and not wd[whole].q and find(wd[whole].s, '%]%+?=', whole == 1 and open or 1)) do whole = whole + 1 end
        if not wd[whole] then return end
        local s = wd[whole].s
        local x, plus, y = match(s, '()%](%+?)=()', whole == 1 and open or 1)
        a = { v = sub(f.s, 1, open - 1), add = plus == '+', idx = {} }
        if whole == 1 then a.idx[1] = { s = sub(s, open + 1, x - 1), q = false }
        else a.idx[1] = { s = sub(f.s, open + 1), q = false } for k = 2, whole - 1 do a.idx[k] = wd[k] end a.idx[whole] = { s = sub(s, 1, x - 1), q = false } end
        a.w = { { s = sub(s, y), q = false }, unpack(wd, whole + 1) }
        if a.w[1].s == '' then table.remove(a.w, 1) end
        return a
      end
    end
    if not v then return end
    a.w = { { s = sub(f.s, eq), q = false }, unpack(wd, 2) }
    if a.w[1].s == '' then table.remove(a.w, 1) end
    if bash and #a.w == 0 and #wd == 1 and byte(src, i) == 40 then       -- (
      i = i + 1 a.list = {}
      while true do
        local t = readtoken(false, true)
        if t == ')' then break end
        if t ~= 'word' then unexpected() end
        local e = { w = wd }
        local k = wd[1] and wd[1].s and not wd[1].q and match(wd[1].s, '^%[(.-)%]=()')
        if k then
          local _, at = match(wd[1].s, '^%[(.-)%]=()')
          e.idx = { { s = k, q = false } } e.w = { { s = sub(wd[1].s, at), q = false }, unpack(wd, 2) }
        elseif wd[1] and wd[1].s and not wd[1].q and byte(wd[1].s) == 91 then
          for x = 2, #wd do
            local z = wd[x].s and not wd[x].q and match(wd[x].s, '^%]=()')
            if z then
              e.idx = { { s = sub(wd[1].s, 2), q = false }, unpack(wd, 2, x - 1) } e.w = { { s = sub(wd[x].s, z), q = false }, unpack(wd, x + 1) } break
            end
          end
        end
        if e.idx and e.w[1].s == '' then table.remove(e.w, 1) end
        a.list[#a.list + 1] = e
      end
    end
    return a
  end
  local function func(name, at)                                          -- the body of a function
    local f = { t = 'func', name = name, line = line } f.body = command(true) return f
  end
  local function simple()
    local at, words, sets, redir, first = line, {}, nil, nil, true
    local node = { t = 'cmd', line = at, words = words }
    while true do
      local t = readtoken(false, false, first)
      if t == 'word' then
        local a = first and assignment()
        if a then sets = sets or {} sets[#sets + 1] = a
        else
          words[#words + 1] = wd first = false
          if #wd == 1 and wd[1].s and (wd[1].q or not find(wd[1].s, '[~*?%[{]')) then wd.plain = wd[1].s end
          if bash and #words > 1 and node.declares and byte(src, i) == 40 then local b = assignment() if b then words[#words] = { array = b } end end
          if #words == 1 and wtext and L.DECLARES[wtext] then node.declares = true end
        end
      elseif t == 'redir' then redir = redir or {} redir[#redir + 1] = target(rd)
      elseif t == '(' and #words == 1 and not sets and not redir then
        local w = words[1] local name = #w == 1 and w[1].s
        if readtoken() ~= ')' then if bash then unexpected() end unexpected(')') end
        if not name or not bash and (w[1].q or not find(name, '^[%a_][%w_]*$') or SPECIAL[name]) then syntax { 'Bad function name', text = "`" .. plaintext(w) .. "': not a valid identifier" } end
        return func(name)
      else pushed = true break end
    end
    node.set, node.redir = sets, redir
    return node
  end
  local function conditional()                                           -- [[ … ]] after the first word
    local either
    local function prim()
      local t = readtoken(false, true)
      if t == '(' then local e = either() if readtoken(false, true) ~= ')' then unexpected(')') end return e end
      if t ~= 'word' then unexpected() end
      if wtext == '!' then return { 'not', prim() } end
      local a, atext = wd, wtext
      if atext and find(atext, '^%-%a$') then
        t = readtoken()
        if t == 'word' and wtext ~= ']]' then return { 'un', atext, wd } end
        pushed = true return { 'word', a }
      end
      t = readtoken()
      local op = t == 'redir' and (rd.op == '<' or rd.op == '>') and rd.op or t == 'word' and wtext and find(wtext, '^[=!]?[=~]$') and wtext or t == 'word' and wtext and find(wtext, '^%-%a%a$') and wtext
      if not op then pushed = true return { 'word', a } end
      if op == '=~' then regexword = true end
      t = readtoken() regexword = false
      if t ~= 'word' then unexpected() end
      return { 'bin', op, a, wd }
    end
    local function both() local e = prim() while readtoken(false, true) == '&&' do e = { 'and', e, prim() } end pushed = true return e end
    function either() local e = both() while readtoken(false, true) == '||' do e = { 'or', e, both() } end pushed = true return e end
    local e = either()
    if readtoken(false, true) ~= 'word' or wtext ~= ']]' then unexpected() end
    return e
  end
  function command(nl)
    local at = line
    local t = readtoken(true, nl, true)
    local node, close
    if t == 'if' then
      node = { t = 'if' } local c = node
      repeat
        c.cond = list(0) if readtoken(true) ~= 'then' then unexpected('then') end
        c.yes = list(0)
        t = readtoken(true)
        if t == 'elif' then c.no = { t = 'if' } c = c.no end
      until t ~= 'elif'
      if t == 'else' then c.no = list(0) else pushed = true end
      close = 'fi'
    elseif t == 'while' or t == 'until' then
      node = { t = 'while', neg = t == 'until' }
      node.cond = list(0) if readtoken(true) ~= 'do' then unexpected('do') end
      node.body = list(0) close = 'done'
    elseif t == 'for' then
      if bash and find(src, '^[ \t]*%(%(', i) then                       -- for ((a; b; c))
        i = select(2, find(src, '^[ \t]*%(%(', i)) + 1
        local w = {} parts(w, 'a')
        local three, k = { {}, {}, {} }, 1
        for _, p in ipairs(w) do
          if p.s then
            local from = 1
            while true do
              local e = find(p.s, ';', from, true)
              lit(three[k], sub(p.s, from, (e or 0) - 1), true)
              if not e then break end
              k = math.min(k + 1, 3) from = e + 1
            end
          else three[k][#three[k] + 1] = p end
        end
        node = { t = 'cfor', line = at, three = three }
        t = readtoken(true, true) if t == ';' then t = readtoken(true, true) end
        if t == '{' then node.body = list(0) close = '}'
        else if t ~= 'do' then unexpected('do') end node.body = list(0) close = 'done' end
      else
        if readtoken() ~= 'word' or quoted or not wtext or not find(wtext, '^[%a_][%w_]*$') then syntax { 'Bad for loop variable', near = last ~= 'word' and last, text = last == 'word' and "`" .. plaintext(wd) .. "': not a valid identifier" } end
        node = { t = 'for', name = wtext, line = at }
        t = readtoken(true, true, true)
        if t == 'in' then
          node.words = {}
          while readtoken() == 'word' do node.words[#node.words + 1] = wd end
          if last ~= '\n' and last ~= ';' then unexpected() end
        elseif t ~= ';' then pushed = true end
        t = readtoken(true, true, true)
        if bash and t == '{' then node.body = list(0) close = '}'
        else if t ~= 'do' then unexpected('do') end node.body = list(0) close = 'done' end
      end
    elseif t == 'case' then
      if readtoken() ~= 'word' then unexpected('word') end
      node = { t = 'case', word = wd, arms = {}, line = at }
      if readtoken(true, true, true) ~= 'in' then unexpected('in') end
      t = readtoken(true, true)
      while t ~= 'esac' do
        local arm = {}
        if t == '(' then readtoken() end
        while true do
          if bash and last ~= 'word' and not KEYWORD[last] then unexpected(')') end      -- dash takes whatever comes
          arm[#arm + 1] = wd or {}
          if readtoken() ~= '|' then break end
          readtoken()
        end
        if last ~= ')' then unexpected(')') end
        arm.body = list(2)
        node.arms[#node.arms + 1] = arm
        t = readtoken(true, true)
        if t ~= 'esac' then
          if t ~= ';;' and t ~= ';&' and t ~= ';;&' then unexpected(';;') end
          arm.go = t ~= ';;' and t
          t = readtoken(true, true)
        end
      end
    elseif t == '(' then
      local e = byte(src, i) == 40 and L.closes(src, i + 1)
      if e and (bash or L.calculates(sub(src, i + 1, e - 1))) then
        i = i + 1 node = { t = 'arith', w = {}, line = at } parts(node.w, 'a')
      else node = { t = 'sub', line = at, body = list(0) } close = ')' end
    elseif t == '{' then node = { t = 'group', body = list(0) } close = '}'
    elseif t == 'word' and wtext == '[[' then node = { t = 'cond', line = at, e = conditional() }
    elseif t == 'word' and bash and wtext == 'function' then
      if readtoken() ~= 'word' then unexpected() end
      local f = plaintext(wd)
      if readtoken() == '(' then if readtoken() ~= ')' then unexpected(')') end else pushed = true end
      return func(f)
    elseif t == 'word' and bash and wtext == 'time' then
      readtoken() local p = last == 'word' and wtext == '-p' if not p then pushed = true end
      return { t = 'time', posix = p, body = command() }
    elseif t == 'word' and bash and wtext == 'select' then
      if readtoken() ~= 'word' then unexpected() end
      node = { t = 'select', name = wtext, words = {}, line = at }
      if readtoken(true, true) == 'in' then while readtoken() == 'word' do node.words[#node.words + 1] = wd end else pushed = true node.words = nil end
      if readtoken(true, true) ~= 'do' then unexpected('do') end
      node.body = list(0) close = 'done'
    elseif t == 'word' or t == 'redir' then pushed = true return simple()
    else unexpected() end
    if close and readtoken(true) ~= close then unexpected(close) end
    local redir
    while readtoken(not redir, false, not redir) == 'redir' do redir = redir or {} redir[#redir + 1] = target(rd) end      -- behind the first one there are no keywords
    pushed = true
    if node.t == 'sub' then node.redir = redir return node end
    if redir and node.t == 'group' and not bash then                     -- as dash: { (…) 2>a; } >b forgets 2>a, the braces leave no node of their own
      local b = node.body while b and b.t == 'group' do b = b.body end
      if b and b.t == 'sub' then b.redir = redir return node end
    end
    if redir then return { t = 'redir', line = at, redir = redir, body = node } end
    return node
  end
  local function pipeline(nl)
    local neg
    while readtoken(true, nl, true) == '!' do neg = not neg nl = false if not bash then readtoken(true, false, true) break end end
    pushed = true
    if bash and neg ~= nil and (last == ';' or last == '\n' or last == 'eof') then return { t = 'not', body = { t = 'seq' } } end
    local node = command()
    local t = readtoken()
    if t == '|' or t == '|&' then
      local all = { t = 'pipe', node }
      repeat
        if t == '|&' then local k = #all all[k] = { t = 'redir', line = line, redir = { { fd = 2, op = '>&', w = { { s = '1', q = false } } } }, body = all[k] } end
        all[#all + 1] = command(true) t = readtoken()
      until t ~= '|' and t ~= '|&'
      node = all
    end
    pushed = true
    if neg then return { t = 'not', body = node } end
    return node
  end
  local function andor()
    local a = pipeline()
    while true do
      local t = readtoken()
      if t ~= '&&' and t ~= '||' then pushed = true return a end
      a = { t = t == '&&' and 'and' or 'or', a, pipeline(true) }
    end
  end
  function list(how)                                                     -- 1: one line; 0: at least one command; 2: maybe none
    local nl, all = how ~= 1, nil
    while true do
      local t = readtoken(true, nl, true)
      if t == '\n' then return all end
      if t == 'eof' then pushed = true return all, not all end
      pushed = true
      if how == 2 and ENDS[t] then return all end
      if how == 0 then how = 2 end
      local node = andor()
      t = readtoken()
      if t == '&' then node = { t = 'bg', line = line, body = node } end
      if not all then all = node elseif all.t == 'seq' and all.open then all[#all + 1] = node else all = { t = 'seq', open = true, all, node } end
      if t == '\n' then pushed = true
      elseif t == 'eof' then pushed = true return all
      elseif t ~= ';' and t ~= '&' then
        if not nl then unexpected() end
        pushed = true return all
      end
    end
  end
  return function(how)
    if how == 'text' then local w = {} parts(w, 'h') return w end
    return list(how or 1)
  end
end
function L.closes(s, i)                                                  -- s:sub(i - 2, i - 1) is "((": where the "))" of an arithmetic command is, nil when it is something else
  local level, n = 0, #s
  while true do
    i = find(s, "[()'\"\\]", i) if not i then return end
    local c = byte(s, i)
    if c == 40 then level = level + 1
    elseif c == 41 then if level == 0 then return byte(s, i + 1) == 41 and i or nil end level = level - 1
    elseif c == 92 then i = i + 1
    else i = find(s, char(c), i + 1, true) if not i then return end end
    i = i + 1
  end
end
-- sh has no ((…)): there it is a subshell in a subshell. Scripts written for bash use it all the same, so what can only be a calculation is one.
function L.calculates(s) return find(s, '[-+*/%%<>=&|^!~]') and not find(s, "[%a_][%w_]*[ \t]+[%w\"'$./]") and not find(s, '[\n;#"\'`]') and not find(s, '^%s*[%a_][%w_]*%s*$') end
L.DECLARES = set 'declare typeset local export readonly'

-- ---------- variables ----------
-- st.var[name]: text, table (array of bash: v = {index = text}, assoc = true for words as index), false = unset. Not there: the environment. st.exp, st.ro: marks. A subshell sees the tables of its parent.
local DEFS = ' \t\n'
local DYNAMIC = { PPID = function() return tostring(sys.getppid()) end, IFS = function() return DEFS end, OPTIND = function() return '1' end, PWD = function(st) return L.pwd(st) end, PS4 = function() return '+ ' end }
local BASHVAR = {
  LINENO = function(st) return tostring(st.line) end, RANDOM = function() return tostring(math.random(0, 32767)) end, SECONDS = function(st) return ('%d'):format((N.mach_ms() - st.root.begun) // 1000) end,
  BASH_VERSION = function() return '5.1.16(1)-release' end, BASH_VERSINFO = function() return { v = { [0] = '5', '1', '16', '1', 'release', 'arm-apple-darwin' } } end, BASH = function() return '/bin/bash' end,
  UID = function() return tostring(N.shell_uid()) end, EUID = function() return tostring(N.shell_uid()) end, PIPESTATUS = function(st) return { v = st.pipestatus or { [0] = tostring(st.code) } } end,
  HOSTNAME = function() return (sys.utsname() or {}).nodename or 'localhost' end, OSTYPE = function() return 'darwin' end, EPOCHSECONDS = function() return tostring(os.time()) end, BASHPID = function(st) st.root.self = true return tostring(sys.getpid()) end,
  FUNCNAME = function(st) return { v = st.funcname and { [0] = st.funcname } or {} } end, SHLVL = function() return '1' end,
}
local function raw(st, name)                                             -- text | table | nil
  local v = st.var[name]
  if v ~= nil then return v or nil end
  local d = DYNAMIC[name] or st.bash and BASHVAR[name]
  if d then return d(st) end
  return getenv(name)
end
local FLAGS = { { 'notify', 'b' }, { 'nounset', 'u' }, { 'allexport', 'a' }, { 'noclobber', 'C' }, { 'emacs', 'E' }, { 'vi', 'V' }, { 'verbose', 'v' }, { 'xtrace', 'x' }, { 'stdin', 's' }, { 'noexec', 'n' }, { 'monitor', 'm' }, { 'interactive', 'i' }, { 'ignoreeof', 'I' }, { 'noglob', 'f' }, { 'errexit', 'e' } }
L.FLAGS = FLAGS
local function get(st, name)                                             -- a variable or parameter as text, nil = not set
  local v = st.var[name]
  if type(v) == 'string' then return v end
  local c = byte(name)
  if c and (c < 65) then                                                 -- ? $ ! # - 0 1 …
    if name == '?' then return tostring(st.code) elseif name == '#' then return tostring(#st.args) elseif name == '0' then return st.zero or st.bash and 'bash' or 'sh'
    elseif name == '$' then st.root.self = true return tostring(sys.getpid()) elseif name == '!' then return st.lastjob      -- root.self: this shell has named itself, see kill
    elseif name == '-' then local t = {} for _, f in ipairs(FLAGS) do if st.opt[f[2]] then t[#t + 1] = f[2] end end return concat(t) .. (st.bash and 'hBc' or '')
    elseif find(name, '^%d+$') then return st.args[tonumber(name)] end
  end
  v = raw(st, name)
  if type(v) == 'table' then return v.assoc and v.v['0'] or v.v[0] end
  return v
end
local function assign(st, name, value)
  if st.ro and st.ro[name] then fail(st, st.bash and name .. ': readonly variable' or name .. ': is read only') end
  if st.int and st.int[name] and type(value) == 'string' then value = tostring(L.arith(st, value)) end
  local old = st.var[name]
  if type(old) == 'table' and type(value) == 'string' then
    old = L.own(st, name) old.v[old.assoc and '0' or 0] = value
  else st.var[name] = value end
  if name == 'OPTIND' then st.optpos = nil elseif name == 'IFS' then st.ifs = nil end
  if st.opt.a then st.exp[name] = true end
end
function L.own(st, name, assoc)                                          -- the array of this name, a copy when it belongs to the parent shell
  local a = raw(st, name)
  if type(a) == 'string' then a = { v = assoc and { ['0'] = a } or { [0] = a }, assoc = assoc }
  elseif not a then a = { v = {}, assoc = assoc }
  elseif rawget(st.var, name) ~= a then local c = {} for k, v in next, a.v do c[k] = v end a = { v = c, assoc = a.assoc }
  else return a end
  st.var[name] = a return a
end
local function keys(a) local t = {} for k in next, a.v do t[#t + 1] = k end table.sort(t) return t end
function L.isset(st, s)                                                   -- -v name, -v name[index]
  local n, k = match(s, '^([%a_][%w_]*)%[(.*)%]$') local v = raw(st, n or s)
  if not n or type(v) ~= 'table' then return v ~= nil and (type(v) ~= 'table' or v.v[0] ~= nil) end
  if k == '@' or k == '*' then return next(v.v) ~= nil end
  return v.v[v.assoc and k or L.arith(st, k)] ~= nil
end
local function unset(st, name)
  if st.ro and st.ro[name] then fail(st, st.bash and name .. ': cannot unset: readonly variable' or name .. ': is read only') end
  st.var[name] = false st.exp[name] = false
  if name == 'IFS' then st.ifs = nil end
end
local function exported(st, name) local e = st.exp[name] if e ~= nil then return e end return st.var[name] == nil and getenv(name) ~= nil or st.var[name] and getenv(name) ~= nil end
function L.names(st)                                                     -- all variables: {name = text}
  local all, t = {}, st.var
  while t do for k, v in next, t do if all[k] == nil then all[k] = v end end t = getmetatable(t) t = t and t.__index end
  for _, l in ipairs(N.environ()) do local k, v = match(l, '^([^=]*)=(.*)$') if k and all[k] == nil then all[k] = v end end
  for k, v in next, all do if type(v) == 'table' then all[k] = v.v[0] or v.v['0'] or '' elseif not v then all[k] = nil end end
  return all
end
function L.environment(st)                                               -- what a program gets
  local all, out = L.names(st), {}
  for k, v in next, all do if exported(st, k) and find(k, '^[%a_][%w_]*$') then out[k] = v end end
  return out
end
L.get, L.raw, L.assign, L.unset, L.exported, L.keys = get, raw, assign, unset, exported, keys

-- ---------- arithmetic ----------
local function strtol(s, at)                                             -- number at the beginning of the text as strtoimax(…, 0) reads it -> value, next position | nil; third: out of range
  local neg, i = match(s, '^%s*([+-]?)()', at)
  local digits, base, e = match(s, '^0[xX](%x+)()', i), 16, nil
  if digits then e = i + 2 + #digits
  else digits = match(s, '^0[0-7]*', i) base = 8 if digits then e = i + #digits else digits = match(s, '^%d+', i) base = 10 if not digits then return end e = i + #digits end end
  local v, over = 0, false
  if base == 10 and #digits < 19 or #digits < 16 then v = tonumber(digits, base)
  else
    local d = gsub(digits, '^0+', '')
    if base == 16 then over = #d > 16 or #d == 16 and byte(d) >= 56 elseif base == 8 then over = #d > 21 else over = #d > 19 or #d == 19 and d > '9223372036854775807' end
    if over and not (neg == '-' and base == 10 and d == '9223372036854775808') then v = neg == '-' and math.mininteger or math.maxinteger return v, e, true end
    if over then return math.mininteger, e, false end
    v = tonumber(d, base) or 0
  end
  return neg == '-' and -v or v, e, false
end
L.strtol = strtol
local PRIORITY = { ['||'] = 1, ['&&'] = 2, ['|'] = 3, ['^'] = 4, ['&'] = 5, ['=='] = 6, ['!='] = 6, ['<'] = 7, ['>'] = 7, ['<='] = 7, ['>='] = 7, ['<<'] = 8, ['>>'] = 8, ['+'] = 9, ['-'] = 9, ['*'] = 10, ['/'] = 10, ['%'] = 10, ['**'] = 11 }
local OPERATORS = { '<<=', '>>=', '&&', '||', '<<', '>>', '<=', '>=', '==', '!=', '+=', '-=', '*=', '/=', '%=', '&=', '^=', '|=', '++', '--', '**' }
local TWO, THREE = {}, {} for _, o in ipairs(OPERATORS) do if #o == 3 then THREE[o] = true else TWO[o] = true end end
local BINARY = {
  ['|'] = function(a, b) return a | b end, ['^'] = function(a, b) return a ~ b end, ['&'] = function(a, b) return a & b end, ['=='] = function(a, b) return a == b and 1 or 0 end, ['!='] = function(a, b) return a ~= b and 1 or 0 end,
  ['<'] = function(a, b) return a < b and 1 or 0 end, ['>'] = function(a, b) return a > b and 1 or 0 end, ['<='] = function(a, b) return a <= b and 1 or 0 end, ['>='] = function(a, b) return a >= b and 1 or 0 end,
  ['<<'] = function(a, b) return a << (b & 63) end, ['>>'] = function(a, b) b = b & 63 if a >= 0 then return a >> b end return ~(~a >> b) end,
  ['+'] = function(a, b) return a + b end, ['-'] = function(a, b) return a - b end, ['*'] = function(a, b) return a * b end,
  ['/'] = function(a, b) if a == math.mininteger and b == -1 then return a end local q = a // b if q < 0 and q * b ~= a then q = q + 1 end return q end,
  ['%'] = function(a, b) if b == -1 then return 0 end return math.fmod(a, b) end,
  ['**'] = function(a, b) local r = 1 while b > 0 do if b & 1 == 1 then r = r * a end a = a * a b = b >> 1 end return r end,
}
local compiled, ncompiled = {}, 0
-- An expression becomes a function(st) -> integer. bash adds ++ -- ** , arrays, base#digits and variables that hold expressions.
local calculator
function calculator(text, bash)
  local key = bash and '\1' .. text or text
  local f = compiled[key] if f then return f end
  local s, i, tok, val, from, head = gsub(text, '\\\n', ''), 1, nil, nil, 1, 0
  local function bad(st, what, at)
    if bash then
      st.line = st.line
      local shown = gsub(text, '^%s+', '')
      if find(what, '^value') then local e = select(2, find(shown, at, 1, true)) if e then shown = sub(shown, 1, e) end end
      fail(st, shown .. ': ' .. (what == 'division by zero' and 'division by 0' or what == 'expecting primary' and 'syntax error: operand expected' or what == 'expecting EOF' and 'syntax error in expression' or what) .. ' (error token is "' .. at .. '")')
    end
    fail(st, 'arithmetic expression: ' .. what .. ': "' .. text .. '"')
  end
  local function stop(what, at) error({ calc = what, at = at or sub(s, from) }, 0) end
  local function lex()
    i = find(s, '[^ \t\n\r]', i) or #s + 1 from = i
    local c = sub(s, i, i)
    if c == '' then tok = 'eof' return end
    if find(c, '%d') then
      if bash then
        local base, d = match(s, '^(%d+)#([%w@_]+)', i)
        if base then
          base = tonumber(base) local v = 0
          for ch in gmatch(d, '.') do
            local x = find(ch, '%d') and byte(ch) - 48 or find(ch, '%l') and byte(ch) - 87 or find(ch, '%u') and byte(ch) - (base <= 36 and 55 or 29) or ch == '@' and 62 or 63
            if x >= base then stop('value too great for base') end v = v * base + x
          end
          i = i + #match(s, '^%d+#[%w@_]+', i) tok, val = 'num', v return
        end
        d = match(s, '^[%w_]+', i) if find(d, '^0%d*[89]') or not find(d, '^0[xX]') and find(d, '%a') then stop('value too great for base', d) end
      end
      val, i = strtol(s, i) tok = 'num' return
    end
    local w = match(s, '^[%a_][%w_]*', i)
    if w then tok, val = 'name', w i = i + #w return end
    if bash and (c == '+' or c == '-') and sub(s, i + 1, i + 1) == c and tok ~= 'name' and not find(s, '^%s*[%a_]', i + 2) then tok = c i = i + 1 return end      -- "5--1" is 5 - -1
    local o = sub(s, i, i + 2)
    if not THREE[o] then o = sub(s, i, i + 1) if not TWO[o] or not bash and (o == '++' or o == '--' or o == '**') then o = c end end
    if not find(o, '^[-+*/%%<>=&|^!~?:()]') and not (bash and find(o, '^[],[]')) then stop('expecting primary') end
    tok = o i = i + #o
  end
  local expression, ternary
  local function variable(st, name)
    if bash then
      local v = get(st, name) if not v then if st.opt.u then fail(st, name .. ': unbound variable', 127) end return 0 end
      local x, e = strtol(v) if x and not find(v, '%S', e) and not find(v, '^%s*[+-]?0%d') then return x end
      if find(v, '^%s*$') then return 0 end
      st.nest = (st.nest or 0) + 1 if st.nest > 100 then st.nest = 0 fail(st, name .. ': expression recursion level exceeded (error token is "' .. name .. '")') end
      local r = calculator(v, true)(st) st.nest = st.nest - 1 return r
    end
    local v = get(st, name) or ''
    if v == '' then return 0 end
    local x, e, over = strtol(v)
    if not x and find(v, '^%s*$') then return 0 end
    if not x or over or find(v, '%S', e) then fail(st, 'Illegal number: ' .. v) end
    return x
  end
  local function place(name)                                             -- something that can be assigned to: read, write
    if bash and tok == '[' then
      local depth, j = 0, i                                              -- up to the "]" of this index; its meaning is known at run time: a word (declare -A) or an expression
      while true do local c = sub(s, j, j) if c == '' then stop('expecting primary') elseif c == '[' then depth = depth + 1 elseif c == ']' then if depth == 0 then break end depth = depth - 1 end j = j + 1 end
      local text_ = sub(s, i, j - 1) i = j + 1 tok = 'name' lex()
      local function at(st) local v = raw(st, name) if type(v) == 'table' and v.assoc then return text_ end local k = calculator(text_, true)(st) if k < 0 and type(v) == 'table' then local top = -1 for x in next, v.v do if x > top then top = x end end k = k + top + 1 end return k end
      return function(st) local v = raw(st, name) local k = at(st) if type(v) == 'table' then v = v.v[k] elseif k ~= 0 then v = nil end return v and v ~= '' and calculator(v, true)(st) or 0 end,
        function(st, x) local k = at(st) L.own(st, name).v[k] = tostring(x) end
    end
    return function(st) return variable(st, name) end, function(st, x) assign(st, name, tostring(x)) end
  end
  local function primary()
    if tok == 'num' then local v = val lex() return function() return v end end
    if tok == 'name' then
      local name, first = val, from == head lex()
      local read, write = place(name)
      if tok == '++' or tok == '--' then local d = tok == '++' and 1 or -1 lex() return function(st) local v = read(st) write(st, v + d) return v end end
      local o = tok
      if first and (o == '=' or (#o > 1 and sub(o, -1) == '=' and not PRIORITY[o])) then
        lex() local rest = ternary()
        if o == '=' then return function(st) local v = rest(st) write(st, v) return v end end
        local op = sub(o, 1, -2) local fn = BINARY[op]
        return function(st) local a, b if bash then a, b = read(st), rest(st) else b = rest(st) a = read(st) end if b == 0 and (op == '/' or op == '%') then bad(st, 'division by zero', '0') end a = fn(a, b) write(st, a) return a end
      end
      return read
    end
    local o = tok
    if o == '(' then lex() local e = expression() if tok ~= ')' then stop("expecting ')'") end lex() return e end
    if o == '-' then lex() local e = primary() return function(st) return -e(st) end end
    if o == '+' then lex() return primary() end
    if o == '!' then lex() local e = primary() return function(st) return e(st) == 0 and 1 or 0 end end
    if o == '~' then lex() local e = primary() return function(st) return ~e(st) end end
    if o == '++' or o == '--' then
      lex() if tok ~= 'name' then local e = primary() return o == '++' and e or e end
      local name = val lex() local read, write = place(name) local d = o == '++' and 1 or -1
      return function(st) local v = read(st) + d write(st, v) return v end
    end
    stop('expecting primary', o == 'eof' and L.lasttoken(s) or nil)
  end
  local function binary(level)
    local a = primary()
    while true do
      local o = tok local p = PRIORITY[o]
      if not p or p < level then return a end
      lex()
      local from_, x = from, a
      local b = binary(o == '**' and p or p + 1)
      if o == '&&' then a = function(st) return x(st) ~= 0 and b(st) ~= 0 and 1 or 0 end
      elseif o == '||' then a = function(st) return (x(st) ~= 0 or b(st) ~= 0) and 1 or 0 end
      elseif o == '/' or o == '%' then local fn, rest = BINARY[o], sub(s, from_) a = function(st) local l, r = x(st), b(st) if r == 0 then bad(st, 'division by zero', rest) end return fn(l, r) end
      else local fn = BINARY[o] a = function(st) return fn(x(st), b(st)) end end
    end
  end
  function ternary(third)
    head = third and 0 or from                                           -- only the first name of an expression can be assigned to
    local a = binary(1)
    if tok ~= '?' then return a end
    lex() local b = expression() if tok ~= ':' then stop("expecting ':'") end
    lex() local c = ternary(true)
    return function(st) if a(st) ~= 0 then return b(st) end return c(st) end
  end
  function expression()
    local a = ternary()
    while bash and tok == ',' do lex() local x, b = a, ternary() a = function(st) x(st) return b(st) end end
    return a
  end
  local ok, e = pcall(function()
    lex()
    if tok == 'eof' and bash then return function() return 0 end end
    local e = expression()
    if tok ~= 'eof' then stop(bash and (tok == '=' or #tok > 1 and sub(tok, -1) == '=') and 'attempted assignment to non-variable' or 'expecting EOF') end
    return e
  end)
  if ok then f = e
  elseif type(e) == 'table' and e.calc then local what, at = e.calc, e.at f = function(st) bad(st, what, at) end
  else error(e, 0) end
  if ncompiled > 1000 then compiled, ncompiled = {}, 0 end
  compiled[key] = f ncompiled = ncompiled + 1
  return f
end
function L.lasttoken(s) return match(s, '([^%s%w_]+)%s*$') or s end
function L.arith(st, text, bash) return calculator(text, bash or st.bash)(st) end

-- ---------- patterns ----------
local CLASS = { alpha = '%a', digit = '%d', alnum = '%w', upper = '%u', lower = '%l', space = '%s', punct = '%p', cntrl = '%c', xdigit = '%x', print = '[ -~]', graph = '[!-~]', blank = '[ \t]' }
local pats, npats = {}, 0
local function bracket(p, i)                                             -- at "[" -> regular expression, next position | nil: a plain character
  local neg, k = match(p, '^%[([!^]?)()', i) local member, first, any = {}, true, false
  while true do
    local c = sub(p, k, k)
    if c == '' then return end
    if c == ']' and not first then k = k + 1 break end
    first = false
    local class, after = match(p, '^%[:(%a+):%]()', k)
    if class then
      local m = CLASS[class] if m then for x = 1, 127 do if find(char(x), m) then member[x] = true any = true end end end k = after
    else
      if c == '\\' and k < #p then k = k + 1 c = sub(p, k, k) end
      k = k + 1
      local lo, hi = byte(c), byte(c)
      if sub(p, k, k) == '-' and sub(p, k + 1, k + 1) ~= ']' and k + 1 <= #p then
        k = k + 1 c = sub(p, k, k)
        if c == '\\' and k < #p then k = k + 1 c = sub(p, k, k) end
        hi = byte(c) k = k + 1
      end
      for x = lo, hi do member[x] = true any = true end
    end
  end
  if not any then return neg ~= '' and '.' or '[^\1-\255]', k end
  local t = {}
  for x = 1, 255 do if member[x] and not find(']^-[', char(x), 1, true) then t[#t + 1] = char(x) end end
  local s = (member[93] and ']' or '') .. concat(t) .. (member[91] and '[' or '')
  if s == '' and member[94] and neg == '' then s = member[45] and '-^' or nil if not s then return '\\^', k end else s = s .. (member[94] and '^' or '') .. (member[45] and '-' or '') end
  return '[' .. (neg ~= '' and '^' or '') .. s .. ']', k
end
-- A pattern of the shell ("\x" is a plain x) -> {lit = text} | {re = matcher, back = matcher of the reversed text}
local function pattern(p, icase)
  local key = icase and '\1' .. p or p
  local o = pats[key] if o then return o end
  if not find(p, '[*?[\\]') and not icase then o = { lit = p }
  else
    local t, i, plain, n = {}, 1, not icase, #p
    while i <= n do
      local c = sub(p, i, i)
      if c == '\\' and i < n then c = sub(p, i + 1, i + 1) i = i + 2 t[#t + 1] = find(c, '[%w%s"\'/_%-,:;=@#%%&<>~!`]') and c or byte(c) > 127 and c or '\\' .. c
      elseif c == '*' then plain = false if t[#t] ~= '.*' then t[#t + 1] = '.*' end i = i + 1
      elseif c == '?' then plain = false t[#t + 1] = '.' i = i + 1
      else
        local re, after if c == '[' then re, after = bracket(p, i) end
        if re then plain = false t[#t + 1] = re i = after
        else i = i + 1 t[#t + 1] = find(c, '[%w%s"\'/_%-,:;=@#%%&<>~!`]') and c or byte(c) > 127 and c or '\\' .. c end
      end
    end
    if plain then o = { lit = (gsub(p, '\\(.)', '%1')) }
    else
      local back = {} for k = #t, 1, -1 do back[#back + 1] = t[k] end
      o = { re = N.shell_regex(concat(t), true, icase), rev = concat(back), icase = icase, src = concat(t) }
    end
  end
  if npats > 1000 then pats, npats = {}, 0 end
  pats[key] = o npats = npats + 1
  return o
end
local function matches(o, s) if o.lit then return o.lit == s end return o.re(s, 1, 4) == #s end
local function trim(s, op, p)                                            -- ${s#p} ${s##p} ${s%p} ${s%%p}
  local o = pattern(p)
  local l = o.lit
  if op == '#' or op == '##' then
    if l then return sub(s, 1, #l) == l and sub(s, #l + 1) or s end
    local e = o.re(s, 1, op == '#' and 3 or 4) return e and sub(s, e + 1) or s
  end
  if l then return #l > 0 and sub(s, -#l) == l and sub(s, 1, -#l - 1) or s end
  o.back = o.back or N.shell_regex(o.rev, true, o.icase)
  local e = o.back(s:reverse(), 1, op == '%' and 3 or 4) return e and sub(s, 1, #s - e) or s
end
L.pattern, L.matches = pattern, matches
-- Files for a pattern with "/" parts. nil = none.
local function active(s) return find(s, '[*?]') or find(s, '%[.*%]') end
local function glob(st, pat)
  local found = { '' }
  local rest = pat
  while rest ~= '' do
    local comp, slashes comp, slashes, rest = match(rest, '^([^/]*)(/*)(.*)$')
    local nxt, isdir = {}, slashes ~= ''
    if not active((gsub(comp, '\\.', ''))) then
      local name = gsub(comp, '\\(.)', '%1') .. slashes
      for _, d in ipairs(found) do if name == slashes or lfs.symlinkattributes(d .. name, 'mode') and (not isdir or attr(d .. name, 'mode') == 'directory') then nxt[#nxt + 1] = d .. name end end
    else
      local o, dots, l = pattern(comp), find(comp, '^\\?%.'), nil
      for _, d in ipairs(found) do
        l = {}
        local ok, it, obj = pcall(lfs.dir, d == '' and '.' or d)
        if ok then for f in it, obj do if (dots or byte(f) ~= 46) and matches(o, f) then l[#l + 1] = f end end end
        table.sort(l)
        for _, f in ipairs(l) do if not isdir or attr(d .. f, 'mode') == 'directory' then nxt[#nxt + 1] = d .. f .. slashes end end
      end
    end
    found = nxt
    if #found == 0 then return end
  end
  return found
end

-- ---------- expansion ----------
-- The result of the parts is a list of pairs in `buf`: text, kind. Kinds: 0 plain (a pattern can be in it), 1 quoted, 2 from an expansion (split at IFS, pattern), 3 the border between two parameters of "$@".
local run_parts, exec, sub_state, subrun
local function ifs_of(st)
  local f = st.ifs if f then return f end
  local s = get(st, 'IFS') or DEFS
  f = { s = s, set = '[%z' .. gsub(s, '%W', '%%%0') .. ']', first = sub(s, 1, 1), space = {}, white = not find(s, '[^ \t\n]') }
  for c in gmatch(s, '[ \t\n]') do f.space[byte(c)] = true end f.space[0] = true
  for c in gmatch(s, '.') do f[byte(c)] = true end f[0] = true
  st.ifs = f return f
end
local function home(st, s, colon, last)                                   -- "~", "~/x" at the beginning of s -> replacement of "~…", rest. colon: ":" ends it too; last: nothing follows the text
  local user, rest = match(s, colon and '^~([^/:]*)(.*)$' or '^~([^/]*)(.*)$')
  if rest == '' and not last then return end
  if user == '' then local h = get(st, 'HOME') return h, rest end
  if user == 'root' or user == 'mobile' then return user == 'root' and '/var/root' or '/var/mobile', rest end
  if user == '+' and st.bash then return L.pwd(st), rest end
end
local function single(st, w, vartilde)                                   -- one text: no splitting, no file names. vartilde: "~" also after "="-like places (":")
  if w.plain then return w.plain end
  local n = #w
  if n == 0 then return '' end
  if n == 1 and w[1].s and (w[1].q or not find(w[1].s, '~', 1, true)) then return w[1].s end
  local buf = { n = 0 } run_parts(st, w, buf, false, vartilde and 'v' or 'w')
  if buf.n == 2 then return buf[1] end
  local t = {} for k = 1, buf.n, 2 do t[#t + 1] = buf[k] end return concat(t)
end
local function aspattern(st, w)                                          -- a text in which quoted characters have a "\" in front
  local n = #w
  local p
  if n == 1 and w[1].s and not w[1].q and byte(w[1].s) ~= 126 then p = w[1].s
  else
    local buf, t = { n = 0 }, {} run_parts(st, w, buf, false, 'w')
    for k = 1, buf.n, 2 do t[#t + 1] = buf[k + 1] == 1 and gsub(buf[k], '[]*?[\\!^%-]', '\\%0') or buf[k] end
    p = concat(t)
  end
  if byte(p, #p) == 92 and not st.bash and #match(p, '\\*$') % 2 == 1 then return '[^\1-\255]' end        -- dash: a pattern that ends with an open "\" fits nothing
  return p
end
local function asregex(st, w)                                            -- the right side of =~: quoted characters mean themselves
  local buf, t = { n = 0 }, {} run_parts(st, w, buf, false, 'w')
  for k = 1, buf.n, 2 do t[#t + 1] = buf[k + 1] == 1 and gsub(buf[k], '[][*?\\^$.+(){}|]', '\\%0') or buf[k] end
  return concat(t)
end
local function substitute(st, body)                                      -- $(…)
  if not body then st.subcode = 0 return '' end
  if st.depth > 60 then fail(st, 'too many levels of substitution') end
  local out, k = {}, 0
  local s = sub_state(st) s.depth = st.depth + 1
  s.fds = { [0] = st.fds[0], [1] = function(x) k = k + 1 out[k] = x end, [2] = st.fds[2] }
  for fd, v in next, st.fds do if fd > 2 then s.fds[fd] = v end end
  if st.bash and not st.posix then s.opt.e = nil end
  st.subcode = subrun(s, body, false)
  local r = concat(out)
  if find(r, '\0', 1, true) then r = gsub(r, '%z', '') end
  local e = #r while byte(r, e) == 10 do e = e - 1 end
  return e == #r and r or sub(r, 1, e)
end
local function index(st, p, name, write)                                 -- the index of ${a[index]} -> text or number; second result '@' or '*' when it means all
  local w = p.idx
  if #w == 1 and (w[1].s == '@' or w[1].s == '*') and not w[1].q then return w[1].s, w[1].s end
  local s, a = single(st, w), raw(st, name)
  if type(a) == 'table' and a.assoc then if s == '' then
      if write then local t = {} for k, x in ipairs(w) do t[k] = x.s or x.v and '$' .. x.v or '' end fail(st, name .. '[' .. concat(t) .. ']: bad array subscript') end
      warn(st, name .. ': bad array subscript')
    end
    return s
  end
  local k = L.arith(st, s)
  if k < 0 then local top = -1 if type(a) == 'table' then for x in next, a.v do if x > top then top = x end end elseif a then top = 0 end k = k + top + 1 end
  return k
end
local function elements(st, name) local a, t = raw(st, name), {} if type(a) == 'table' then for _, k in ipairs(keys(a)) do t[#t + 1] = a.v[k] end elseif a then t[1] = a end return t end
local function unbound(st, p, name) return fail(st, st.bash and name .. ': unbound variable' or name .. ': parameter not set', st.bash and 127) end

local function changed(st, p, v)                                         -- the operators of bash on one text
  local op = p.op
  if op == '/' then
    local pat = aspattern(st, p.pat)
    local with, o = single(st, p.w), pattern(pat)
    if pat == '' then return p.kind == '#' and with .. v or p.kind == '%' and v .. with or v end
    if p.kind == '#' then local e if o.lit then e = sub(v, 1, #o.lit) == o.lit and #o.lit else e = o.re(v, 1, 4) end return e and with .. sub(v, e + 1) or v end
    if p.kind == '%' then local r = trim(v, '%%', pat) return r ~= v and r .. with or v end
    if v == '' then return matches(o, '') and with or '' end
    local t, i, all = {}, 1, p.kind == '/'
    local re = o.lit and function(s, at) return find(s, o.lit, at, true) end or o.re
    while i <= #v do
      local a, b = re(v, i, 1) if not a or b < a then break end
      t[#t + 1] = sub(v, i, a - 1) t[#t + 1] = with i = b + 1
      if not all then break end
    end
    return concat(t) .. sub(v, i)
  elseif op == '^' or op == '^^' or op == ',' or op == ',,' then
    local fn, pat = byte(op) == 94 and string.upper or string.lower, aspattern(st, p.w)
    local o = pat ~= '' and pattern(pat)
    local function one(c) if not o or matches(o, c) then return fn(c) end end
    if #op == 1 then return (gsub(v, '^.', one)) end
    return (gsub(v, '.', one))
  elseif op == '@' then
    local k = single(st, p.w)
    if k == 'Q' then return L.quote(v, true) elseif k == 'U' then return v:upper() elseif k == 'L' then return v:lower() elseif k == 'u' then return (gsub(v, '^.', string.upper)) elseif k == 'E' then return (L.escapes(v, true)) end
    return v
  end
  return trim(v, op, aspattern(st, p.w))
end
local function range(st, p, n, list)                                     -- ${x:from:len} -> first, last (1…)
  local t, depth, cut = single(st, p.w), 0, nil
  for k = 1, #t do local c = sub(t, k, k) if c == '(' or c == '?' then depth = depth + 1 elseif c == ')' then depth = depth - 1 elseif c == ':' then if depth == 0 then cut = k break end depth = depth - 1 end end
  local from = L.arith(st, cut and sub(t, 1, cut - 1) or t) local len = cut and L.arith(st, sub(t, cut + 1))
  if from < 0 then from = n + from if from < 0 then return 1, 0 end end
  local last = n
  if len then if len < 0 then if list then fail(st, sub(t, cut + 1) .. ': substring expression < 0') end last = n + len if last < from then fail(st, sub(t, cut + 1) .. ': substring expression < 0') end else last = math.min(n, from + len) end end
  return from + 1, last
end
local function put(buf, text, kind) local n = buf.n buf[n + 1], buf[n + 2] = text, kind buf.n = n + 2 end

local function parameters(st, p, buf, full, args, star)                  -- $@ $* and the arrays of bash
  local q = p.q
  if p.op and #args > 0 and not find('-=?+', p.op, 1, true) then
    local t = {}
    if p.op == ':' then
      local list = args if p.v == '@' or p.v == '*' then list = { get(st, '0'), unpack(args) } end
      local base = list ~= args and 1 or 0
      local a, b = range(st, p, #list - base + base, true)
      if base == 1 and match(single(st, p.w), '^%s*%-') then b = b end
      for k = a, b do t[#t + 1] = list[k] end
    else for k, v in ipairs(args) do t[k] = changed(st, p, v) end end
    args = t
  end
  if star and q or not full then put(buf, concat(args, get(st, 'IFS') and ifs_of(st).first or ' '), q and 1 or 2)
  elseif q then
    for k, v in ipairs(args) do if k > 1 then put(buf, '', 3) end put(buf, v, 1) end
    if #args > 0 and not st.bash then buf.hard = buf.hard or {} buf.hard[buf.n + 1] = true end        -- see expand
  elseif #args > 0 then put(buf, concat(args, '\0'), 2) end
end
local function variable(st, p, buf, full, mode)
  local name, op, q = p.v, p.op, p.q
  if p.bad then fail(st, st.bash and '${' .. (p.v or '') .. plaintext(p.w or {}) .. '}: bad substitution' or 'Bad substitution') end
  if p.prefix then
    local t = {} for k in next, L.names(st) do if sub(k, 1, #name) == name then t[#t + 1] = k end end table.sort(t)
    return parameters(st, { q = q }, buf, full, t, p.prefix == '*')
  end
  local star = name == '*'
  local many = (star or name == '@') and st.args
  if p.idx then
    local k, all = index(st, p, name)
    if all then
      star = k == '*' many = elements(st, name)
      if p.ref then many = {} local a = raw(st, name) if type(a) == 'table' then for x, y in ipairs(keys(a)) do many[x] = tostring(y) end elseif a then many = { '0' } end end
      if p.len then return put(buf, tostring(#many), q and 1 or 2) end
    else p = setmetatable({ key = k }, { __index = p }) end
  elseif p.ref then
    local to = get(st, name) if not to then fail(st, name .. ': invalid indirect expansion') end
    local a, b = match(to, '^([%a_][%w_]*)%[(.*)%]$')
    p = setmetatable({ v = a or to, ref = false, idx = a and { { s = b, q = false } } or false }, { __index = p })
    return variable(st, p, buf, full, mode)
  end
  local v
  if many then
    if st.bash and p.len then return put(buf, tostring(#many), q and 1 or 2) end
    if not op and not p.len then return parameters(st, p, buf, full, many, star) end
    if st.bash and op and not find('-=?+', op, 1, true) then return parameters(st, p, buf, full, many, star) end
    v = #many > 0 and concat(many, get(st, 'IFS') and ifs_of(st).first or ' ') or nil
  elseif p.key then local a = raw(st, name) if type(a) == 'table' then v = a.v[p.key] elseif p.key == 0 or p.key == '0' then v = a end
  else v = get(st, name) end
  if op == '-' or op == '+' or op == '=' or op == '?' then
    local empty = v == nil or p.colon and v == ''
    if op == '+' and empty then if q then put(buf, '', 1) end return end
    if op == '+' or op == '-' and empty then
      local n = buf.n run_parts(st, p.w, buf, full, full and 'x' or 'w', not q)
      if q and buf.n == n and not (st.bash and p.w[1] and p.w[1].v == '@') then put(buf, '', 1) end
      return
    end
    if empty then
      local text = single(st, p.w)
      if op == '=' then
        if not find(name, '^[%a_]') then fail(st, st.bash and '$' .. name .. ': cannot assign in this way' or name .. ': bad variable name') end
        assign(st, name, text) v = text
      else fail(st, name .. ': ' .. (#p.w > 0 and text or p.colon and (st.bash and 'parameter null or not set' or 'parameter not set or null') or 'parameter not set'), st.bash and 127) end
    end
    if many then return parameters(st, { q = q }, buf, full, many, star) end
    return put(buf, v, q and 1 or 2)
  end
  if v == nil then
    if st.opt.u and not many and (name ~= '!' or st.bash) then unbound(st, p, name) end
    v = ''
  end
  if p.len then v = tostring(#v)
  elseif op == ':' then local a, b = range(st, p, #v) v = sub(v, a, b)
  elseif op then v = changed(st, p, v) end
  if v ~= '' or q then return put(buf, v, q and 1 or 2) end
end
-- mode: 'w' "~" at the beginning, 'v' also after ":" (assignments), 'x' plain text of ${…-text}: split like an expansion when `split`.
function run_parts(st, w, buf, full, mode, split)
  for k = 1, #w do
    local p = w[k]
    local s = p.s
    if s then
      if p.q then put(buf, s, 1)
      else
        if find(s, '~', 1, true) and mode then
          if k == 1 and byte(s) == 126 then local h, rest = home(st, s, mode == 'v', #w == 1) if h then put(buf, h, 1) s = rest end end
          if mode == 'v' then
            local from = 1
            while true do
              local at = find(s, ':~', from, true) if not at then break end
              local h, rest = home(st, sub(s, at + 1), true, k == #w)
              if h then put(buf, sub(s, 1, at), 0) put(buf, h, 1) s = rest from = 1 else from = at + 2 end
            end
          end
        end
        if s ~= '' then put(buf, s, split and full and 2 or 0) end
      end
    elseif p.v or p.bad then variable(st, p, buf, full, mode)
    elseif p.a then put(buf, tostring(L.arith(st, single(st, p.a))), p.q and 1 or 2)
    elseif p.sub_ then put(buf, L.process(st, p), 1)
    else local v = substitute(st, p.c) if v ~= '' or p.q then put(buf, v, p.q and 1 or 2) end end
  end
end
local function field(st, cur, out)                                       -- one finished field: pairs text, pattern allowed
  local n = #cur
  if not st.opt.f then
    local wild = false
    for k = 2, n, 2 do if cur[k] and find(cur[k - 1], '[*?[]') then wild = true end end
    if wild then
      local t = {}
      for k = 1, n, 2 do t[#t + 1] = cur[k + 1] and cur[k] or gsub(cur[k], '[]*?[\\!^%-]', '\\%0') end
      local pat = concat(t)
      if active((gsub(pat, '\\.', ''))) then
        local found = glob(st, pat)
        if found then for _, f in ipairs(found) do out[#out + 1] = f end return end
        if st.bash and st.shopt and st.shopt.nullglob then return end
      end
    end
  end
  if n == 2 then out[#out + 1] = cur[1] return end
  local t = {} for k = 1, n, 2 do t[#t + 1] = cur[k] end
  out[#out + 1] = concat(t)
end
local function alternatives(w)                                           -- brace expansion of bash: a word -> list of words. Only unquoted "{", ",", "}" count.
  local flat = {}                                                        -- plain text one character each, other parts whole
  for _, p in ipairs(w) do if p.s and not p.q then for c in gmatch(p.s, '.') do flat[#flat + 1] = c end else flat[#flat + 1] = p end end
  local function expand(t)
    for i = 1, #t do
      if t[i] == '{' and not (t[i - 1] == '$') then
        local depth, cuts, close = 0, {}, nil
        for j = i + 1, #t do
          if t[j] == '{' then depth = depth + 1 elseif t[j] == '}' then if depth == 0 then close = j break end depth = depth - 1 elseif t[j] == ',' and depth == 0 then cuts[#cuts + 1] = j end
        end
        if close then
          local items = {}
          if #cuts > 0 then
            local a = i + 1 cuts[#cuts + 1] = close
            for _, b in ipairs(cuts) do items[#items + 1] = { unpack(t, a, b - 1) } a = b + 1 end
          else
            local plain = true for j = i + 1, close - 1 do if type(t[j]) ~= 'string' then plain = false end end
            local s = plain and concat(t, '', i + 1, close - 1) or ''
            local a, b, step = match(s, '^(%-?%d+)%.%.(%-?%d+)$') if not a then a, b, step = match(s, '^(%-?%d+)%.%.(%-?%d+)%.%.(%-?%d+)$') end
            local x, y = match(s, '^(%a)%.%.(%a)$') if not x then x, y, step = match(s, '^(%a)%.%.(%a)%.%.(%-?%d+)$') if not x then a, b, step = match(s, '^(%-?%d+)%.%.(%-?%d+)%.?%.?(%-?%d*)$') if not a then step = nil end end end
            if a or x then
              local width = a and (find(a, '^%-?0%d') or find(b, '^%-?0%d')) and math.max(#a, #b) or 0
              local from, to = a and tonumber(a) or byte(x), a and tonumber(b) or byte(y)
              step = math.abs(tonumber(step ~= '' and step or nil) or 1) if step == 0 then step = 1 end
              if math.abs(to - from) // step > 100000 then return { t } end
              for v = from, to, from <= to and step or -step do local e = x and char(v) or width > 0 and ('%0' .. width .. 'd'):format(v) or tostring(v) local it = {} for c in gmatch(e, '.') do it[#it + 1] = c end items[#items + 1] = it end
            end
          end
          if #items > 0 then
            local out, head, tail = {}, { unpack(t, 1, i - 1) }, expand { unpack(t, close + 1) }
            for _, it in ipairs(items) do for _, mid in ipairs(expand(it)) do for _, r in ipairs(tail) do
              local x = { unpack(head) } for _, c in ipairs(mid) do x[#x + 1] = c end for _, c in ipairs(r) do x[#x + 1] = c end out[#out + 1] = x
            end end end
            return out
          end
        end
      end
    end
    return { t }
  end
  local all = expand(flat)
  if #all == 1 then return { w } end
  for k, t in ipairs(all) do local v = {} for _, c in ipairs(t) do local l = v[#v] if type(c) ~= 'string' then v[#v + 1] = c elseif l and l.bare and not l.q and find(c, '[%w_]') then v[#v] = { v = l.v .. c, bare = true } else lit(v, c, false) end end all[k] = v end
  return all
end
local function expand(st, w, out)                                        -- a word -> its fields, added to out
  if w.plain then out[#out + 1] = w.plain return end
  if st.bash and not w.whole then
    for _, p in ipairs(w) do
      if p.s and not p.q and find(p.s, '{', 1, true) then
        local all = alternatives(w)
        if #all > 1 then for _, x in ipairs(all) do x.whole = true expand(st, x, out) end return end
        w.whole = true break
      end
    end
  end
  local buf = { n = 0 }
  run_parts(st, w, buf, true, 'w')
  local n = buf.n
  if n == 0 then return end
  if n == 2 and (buf[2] == 1 or not find(buf[1], buf[2] == 0 and '[*?[]' or '[^%w_./:=+-]')) and (buf[2] ~= 2 or buf[1] ~= '' and ifs_of(st).s == DEFS) then out[#out + 1] = buf[1] return end
  local ifs = ifs_of(st)
  local cur, has = {}, false
  local places, hard = buf.hard, false                                   -- dash: in the first expansion behind a "$@" each separator counts, white space too
  for k = 1, n, 2 do
    local s, kind = buf[k], buf[k + 1]
    if places and places[k] then hard = true end
    if kind == 0 then cur[#cur + 1], cur[#cur + 2] = s, true has = true
    elseif kind == 1 then cur[#cur + 1], cur[#cur + 2] = s, false has = true
    elseif kind == 3 then field(st, has and cur or { '', false }, out) cur, has = {}, false
    else
      local p, len = 1, #s
      while p <= len do
        local at = find(s, ifs.set, p)
        if not at then cur[#cur + 1], cur[#cur + 2] = sub(s, p), true has = true break end
        if at > p then cur[#cur + 1], cur[#cur + 2] = sub(s, p, at - 1), true has = true end
        local spc = ifs.space[byte(s, at)]
        p = at + 1
        if hard then field(st, has and cur or { '', false }, out) cur, has = {}, false
        elseif has or not spc then
          field(st, has and cur or { '', false }, out) cur, has = {}, false
          while p <= len do
            local c = byte(s, p)
            if not ifs[c] then break end
            if not ifs.space[c] then if not spc then break end spc = false end
            p = p + 1
          end
        end
      end
      hard = false
    end
  end
  if has then field(st, cur, out) end
end
L.expand, L.single, L.aspattern, L.ifs_of, L.glob = expand, single, aspattern, ifs_of, glob

-- ---------- input ----------
-- timeout: the moment (N.mach_ms) at which everything below the command ends. Asked before each command, each file and each folder; a program outside is ended with its group.
local limits = setmetatable({}, { __mode = 'k' })                        -- by task: two tasks can run commands at the same time
local function left() local l = limits[coroutine.running()] return l and l - N.mach_ms() end                       -- milliseconds, nil = no limit
-- While the shell waits, other tasks of the script run. The folder belongs to the whole process, so they get back the one the script has.
local cwd, base                                                          -- the folder of this process as the shell knows it (the parts of a pipeline take turns and each has its own); the one of the script
local function go(dir) if dir and cwd ~= dir then lfs.chdir(dir) cwd = dir end end
local function nap(ms)
  local here = cwd
  if here and base and here ~= base then lfs.chdir(base) end
  sys.msleep(ms)
  if here then cwd = lfs.currentdir() go(here) end
end
local function tick() nap(0) local l = left() if l and l <= 0 then error({ late = true }, 0) end end        -- Stop works here too
local turns = 0
local function step() turns = turns + 1 if turns & 7 == 0 or next(limits) then tick() end end                      -- before each command: Stop is asked every eighth time, a limit always
L.limits, L.left, L.tick = limits, left, tick
function L.pwd(st) if not st.cwd then st.cwd = cwd or lfs.currentdir() end return st.logical or st.cwd end
function L.chdir(st, dir, logical) if not lfs.chdir(dir) then return false end cwd = lfs.currentdir() st.cwd, st.logical = cwd, logical return true end
-- A Reader is an input that is read piece by piece: a text (chunk), a file, or the output of a command that runs in a coroutine and goes on only when more is wanted.
local Reader = {} Reader.__index = Reader
L.Reader = Reader
-- What a coroutine hands up as a table is not output of its own: {wake = moment} a background job sleeps, {to = coroutine, s = text} a text for the pipe of one further out.
local function relay(v) if v.to == coroutine.running() then coroutine.yield(v.s) else coroutine.yield(v) end end
function L.reader(s) return setmetatable({ chunk = s ~= '' and s or nil, pos = 1 }, Reader) end
function Reader:resume()                                                 -- -> a piece, nil at the end
  local co, here = self.co, cwd
  while coroutine.status(co) ~= 'dead' do
    local ok, v = coroutine.resume(co)
    go(here)
    if not ok then error(v, 0) end
    if type(v) == 'table' then relay(v)
    elseif coroutine.status(co) ~= 'dead' and v and v ~= '' then return v end
  end
end
function Reader:pull()
  if self.chunk then
    local rest = self.pos == 1 and self.chunk or sub(self.chunk, self.pos)
    self.chunk = nil
    if rest ~= '' then return rest end
  end
  if self.file then
    tick()
    local data, reason = self.file:read(65536)
    if reason then self.file = nil self.reason = reason return end
    return data
  end
  if self.co then return self:resume() end
end
function Reader:line(delim, limit)                                       -- -> text, true when the delimiter (or the limit) was reached
  local parts = nil
  while true do
    local chunk = self.chunk
    if not chunk then
      chunk = self:pull() self.chunk, self.pos = chunk, 1
      if not chunk then return parts and concat(parts) or '', false end
    end
    local pos = self.pos
    local j = find(chunk, delim or '\n', pos, true)
    if limit then
      local available = (j or #chunk + 1) - pos
      if available >= limit then
        self.pos = pos + limit
        local s = sub(chunk, pos, pos + limit - 1) if parts then parts[#parts + 1] = s return concat(parts), true end return s, true
      end
      limit = limit - available
    end
    if j then
      self.pos = j + 1 if self.pos > #chunk then self.chunk = nil end
      local s = sub(chunk, pos, j - 1) if parts then parts[#parts + 1] = s return concat(parts), true end return s, true
    end
    parts = parts or {} parts[#parts + 1] = sub(chunk, pos)
    self.chunk = nil
  end
end
function Reader:records()
  local i = 0
  return function() local l, nl = self:line() if nl or #l > 0 then i = i + 1 return i, l, nl end end
end
function Reader:all()
  local a = self:pull() if not a then return '' end
  local b = self:pull() if not b then return a end
  local t = { a, b }
  for s in self.pull, self do t[#t + 1] = s end
  return concat(t)
end

-- ---------- output files ----------
local dirty                                                              -- the file with something in its buffer (only one at a time, so the order on disk is right): written before a command runs that could look at it
local function flush() if dirty then local f = dirty dirty = nil f:flush() end end
L.flush = flush
local targets = setmetatable({}, { __mode = 'k' })                       -- writer -> path (cat: "input file is output file")
L.targets = targets
local function nothing() end
local Guard = { __close = function(g)
  if g.st then g.st.fds = g.old end
  for k = 1, #g do local f = g[k] if dirty == f then dirty = nil elseif dirty then flush() end f:close() end
end }
local function writer(f, name)
  local function w(s) if s ~= '' then if dirty ~= f then flush() dirty = f end local ok, e = f:write(s) if not ok then return nil, e end end return true end
  targets[w] = name return w
end
local function reason(e, code, opening)
  local text = match(tostring(e), '([^:]*)$') text = gsub(text, '^%s+', '')
  if code == 2 or code == 20 or not code and find(text, 'No such file') then return opening and 'No such file' or 'Directory nonexistent' end
  return text
end
local function redirect(st, list, guard)                                 -- -> the new table of descriptors | nil after a message
  local fds = {} for k, v in next, st.fds do fds[k] = v end
  guard.st, guard.old = st, st.fds
  local bash = st.bash
  st.fds = fds                                                           -- messages go where 2 points to by then
  for _, r in ipairs(list) do
    local op, fd = r.op, r.fd
    if op == '<<' then
      local w = r.w or {}
      if w.plain or #w == 0 or #w == 1 and w[1].s then fds[fd] = L.reader(single(st, w))
      else                                                               -- a mistake in the text spoils the command, not the shell
        local was = st.plain st.plain = true
        local ok, text = pcall(single, st, w)
        st.plain = was
        if not ok then if type(text) == 'table' and text.abort then return end error(text, 0) end
        fds[fd] = L.reader(text)
      end
    elseif op == '<<<' then fds[fd] = L.reader(single(st, r.w) .. '\n')
    else
      local name
      if bash and op ~= '>&' and op ~= '<&' then local l = {} expand(st, r.w, l) if #l ~= 1 then warn(st, plaintext(r.w) .. ': ambiguous redirect') return end name = l[1] else name = single(st, r.w) end
      if op == '>&' or op == '<&' then
        if name == '-' then fds[fd] = false
        elseif find(name, bash and '^%d+%-?$' or '^%d$') then
          local move = match(name, '^(%d+)%-$')
          local from = fds[tonumber(move or name)]
          if not from then warn(st, name .. ': Bad file descriptor') return end
          fds[fd] = from
          if move then fds[tonumber(move)] = false end
        elseif bash and op == '>&' then op = '&>'
        else if bash then warn(st, name .. ': ambiguous redirect') return end fail(st, 'Syntax error: Bad fd number') end
      end
      if op ~= '>&' and op ~= '<&' then
        local dev = match(name, '^/dev/(%a+)$') local same = match(name, '^/dev/fd/(%d+)$')
        same = dev == 'stdin' and 0 or dev == 'stdout' and 1 or dev == 'stderr' and 2 or same and tonumber(same)
        if same then
          if not fds[same] then warn(st, bash and name .. ': No such file or directory' or 'cannot open ' .. name .. ': No such file') return end
          fds[fd] = fds[same] if op == '&>' or op == '&>>' then fds[2] = fds[same] end
        elseif dev == 'null' then
          if op == '<' then fds[fd] = L.reader('') else fds[fd] = nothing if op == '&>' or op == '&>>' then fds[1], fds[2] = nothing, nothing end end
        else
          flush()
          local mode = op == '<' and 'rb' or op == '<>' and 'r+b' or (op == '>>' or op == '&>>') and 'ab' or 'wb'
          local f, e, code
          if mode == 'wb' and op ~= '>|' and st.opt.C and attr(name, 'mode') == 'file' then e, code = bash and 'cannot overwrite existing file' or 'File exists', 17
          else f, e, code = io.open(name, mode) if not f and op == '<>' and code == 2 then f, e, code = io.open(name, 'w+b') end end
          if not f then
            if bash then warn(st, name .. ': ' .. (match(tostring(e), '([^:]*)$'):gsub('^%s+', ''))) else warn(st, (op == '<' and 'cannot open ' or 'cannot create ') .. name .. ': ' .. reason(e, code, op == '<')) end
            return
          end
          guard[#guard + 1] = f
          if op == '<' then fds[fd] = setmetatable({ file = f, path = name }, Reader)
          elseif op == '<>' then fds[fd] = setmetatable({ file = f, path = name, put = writer(f, name) }, Reader)
          else
            local w = writer(f, name)
            if op == '&>' or op == '&>>' then fds[1], fds[2] = w, w else fds[fd] = w end
          end
        end
      end
    end
  end
  return fds
end
local function output(st, fd)                                            -- the function that writes to a descriptor
  local v = st.fds[fd]
  if type(v) == 'function' then return v end
  if type(v) == 'table' and v.put then return v.put end
  return nil
end
local function closed() return nil, 'Bad file descriptor' end

-- ---------- running ----------
-- A subshell: the same view of everything, changes stay in it.
local function child(t) return setmetatable({}, { __index = t }) end
function sub_state(st)
  local opt = {} for k, v in next, st.opt do opt[k] = v end
  return { var = child(st.var), exp = child(st.exp), ro = st.ro and child(st.ro), int = st.int, funcs = child(st.funcs), alias = child(st.alias), hashed = child(st.hashed), opt = opt, traps = child(st.ignored or {}), ignored = st.ignored, args = st.args, zero = st.zero, bash = st.bash,
    shopt = st.shopt, code = st.code, line = st.line, depth = st.depth, calls = st.calls, cmdname = st.cmdname, fds = st.fds, root = st.root, script = st.script, cwd = st.cwd, logical = st.logical, bg = st.bg, locals = st.locals and {}, funcname = st.funcname, jobs = {}, lastjob = st.lastjob,
    loops = st.loops, loopsource = st.loopsource, optpos = st.optpos, posix = st.posix, sub = true }
end
local function leave(st, code)                                           -- the end of a shell: trap … EXIT
  local t = st.traps.EXIT
  if not t or t == '' then return code end
  st.traps.EXIT = nil st.code = code st.plain, st.cmdname, st.skip = nil, nil, nil
  local ok, e = pcall(L.eval, st, t)
  if ok then return code end
  if type(e) == 'table' and e.exit and not e.killed then return e.exit end
  error(e, 0)
end
local function body(st, node, tested, redir)
  if redir then
    local guard <close> = setmetatable({}, Guard)
    local fds = redirect(st, redir, guard)
    if not fds then return st.bash and 1 or 2 end
    return exec(st, node, tested)
  end
  return exec(st, node, tested)
end
function subrun(st, node, tested, redir)                                 -- runs a tree in the state of a subshell -> exit code
  local here, fds = cwd, st.fds
  go(st.cwd)
  local ok, e = pcall(body, st, node, tested, redir)
  st.fds = fds
  if not ok then if type(e) == 'table' and (e.exit or e.abort) and not e.killed then e = (e.exit or e.abort) & 255 ok = true end end
  if ok and rawget(st.traps, 'EXIT') then ok, e = pcall(leave, st, e) end
  if st.umask then L.setumask(st.umask) end
  go(here)
  if ok then return e & 255 end
  error(e, 0)
end
local function pending(st)                                               -- traps of signals that have come: a matter of the outermost shell
  local root = st.root
  if st ~= root.st then return end
  root.signaled = false
  for sig in next, root.signals do
    local t = st.traps[sig]
    root.signals[sig] = nil
    if t and t ~= '' then local code = st.code L.eval(st, t) st.code = code end
  end
end

local EX = {}
local BUILTIN, find_program, program_name                                -- from std_builtins.lua: names of the builtins, a program in PATH, "/bin/sed" -> "sed"
function L.lookup(b, f, p) BUILTIN, find_program, program_name = b, f, p end
local CHECKED = { cmd = true, sub = true, pipe = true, bg = true, cond = true, arith = true, time = true }        -- where `set -e` looks
function exec(st, n, tested)                                             -- tested: part of a condition, set -e does not count
  if not n or st.opt.n then return 0 end                                 -- set -n, sh -n: only read
  local t = n.t
  local code = EX[t](st, n, tested)
  st.code = code
  if code ~= 0 and CHECKED[t] and not tested then
    if st.traps.ERR and st.bash then L.eval(st, st.traps.ERR) st.code = code end
    if st.opt.e then error({ exit = code }, 0) end
  end
  if st.root.signaled then pending(st) end
  return code
end
function EX.seq(st, n, tested)
  local code = 0
  for k = 1, #n do code = exec(st, n[k], tested) if st.skip then break end end
  return code
end
function EX.group(st, n, tested) return exec(st, n.body, tested) end
EX['and'] = function(st, n, tested) local code = exec(st, n[1], true) if code ~= 0 or st.skip then return code end return exec(st, n[2], tested) end
EX['or'] = function(st, n, tested) local code = exec(st, n[1], true) if code == 0 or st.skip then return code end return exec(st, n[2], tested) end
EX['not'] = function(st, n) return exec(st, n.body, true) == 0 and 1 or 0 end
EX['if'] = function(st, n, tested)
  local code = exec(st, n.cond, true)
  if st.skip then return code end
  if code == 0 then return exec(st, n.yes, tested) end
  if n.no then return exec(st, n.no, tested) end
  return 0
end
-- break, continue and return leave a mark: st.skip = 'break' | 'continue' | 'return', st.levels. Every list looks at it, as in dash.
local function skipping(st)                                              -- in a loop: what is left to do after this turn
  local s = st.skip
  if not s then return end
  if s == 'return' then return s end
  st.levels = st.levels - 1
  if st.levels <= 0 then st.skip = nil return s end
  return 'break'
end
EX['while'] = function(st, n, tested)
  local code, neg = 0, n.neg
  local source = st.loopsource
  st.loops = st.loops + 1 st.loopsource = st.fds[0]
  while true do
    local c = exec(st, n.cond, true)
    local s = skipping(st)
    if s == 'return' then code = c break elseif s == 'break' then break end
    if not s then
      if (c == 0) == neg then break end
      code = exec(st, n.body, tested)
      s = skipping(st)
      if s == 'break' or s == 'return' then break end
    end
  end
  st.loops = st.loops - 1 st.loopsource = source
  return code
end
local function trace(st, text) local e = output(st, 2) if e then local p = get(st, 'PS4') or '' if find(p, '[$`]') then p = single(st, L.parser(p, st)('text')) end e(p .. text .. '\n') end end
EX['for'] = function(st, n, tested)
  st.line = n.line
  local list = st.args
  if n.words then list = {} for _, w in ipairs(n.words) do expand(st, w, list) end end
  local code = 0
  st.loops = st.loops + 1
  for k = 1, #list do
    if st.bash and st.opt.x then local t = {} for x, v in ipairs(list) do t[x] = L.quote(v) end trace(st, 'for ' .. n.name .. ' in ' .. concat(t, ' ')) end
    assign(st, n.name, list[k])
    code = exec(st, n.body, tested)
    local s = skipping(st)
    if s == 'break' or s == 'return' then break end
  end
  st.loops = st.loops - 1
  return code
end
function EX.cfor(st, n, tested)
  st.line = n.line
  local a, b, c = n.three[1], n.three[2], n.three[3]
  local function calc(w) local t = single(st, w) if find(t, '%S') then return L.arith(st, t) end return 1 end
  calc(a) local code = 0
  st.loops = st.loops + 1
  while calc(b) ~= 0 do
    code = exec(st, n.body, tested)
    local s = skipping(st)
    if s == 'break' or s == 'return' then break end
    calc(c)
  end
  st.loops = st.loops - 1
  return code
end
function EX.select(st, n, tested)
  local list, code = st.args, 0
  if n.words then list = {} for _, w in ipairs(n.words) do expand(st, w, list) end end
  st.loops = st.loops + 1
  while true do
    local e = output(st, 2) or nothing
    for k, v in ipairs(list) do e(k .. ') ' .. v .. '\n') end
    e('#? ')
    local r = st.fds[0] local l, nl if r then l, nl = r:line() end
    if not l or not nl and l == '' then e('\n') code = 1 break end
    assign(st, 'REPLY', l) assign(st, n.name, list[tonumber(l) or 0] or '')
    code = exec(st, n.body, tested)
    local s = skipping(st)
    if s == 'break' or s == 'return' then break end
  end
  st.loops = st.loops - 1
  return code
end
EX['case'] = function(st, n, tested)
  st.line = n.line
  local x = single(st, n.word)
  if st.bash and st.opt.x then trace(st, 'case ' .. L.quote(x) .. ' in') end
  local code, k, arms, hit = 0, 1, n.arms, false
  while arms[k] do
    local arm = arms[k]
    if not hit then for _, w in ipairs(arm) do if matches(pattern(aspattern(st, w), st.shopt and st.shopt.nocasematch), x) then hit = true break end end end
    if hit then
      code = exec(st, arm.body, tested)
      if not arm.go or st.skip then break end
      if arm.go == ';;&' then hit = false end
    end
    k = k + 1
  end
  return code
end
function EX.func(st, n) st.funcs[n.name] = n return 0 end
function EX.redir(st, n, tested)
  st.line = n.line
  local guard <close> = setmetatable({}, Guard)
  local fds = redirect(st, n.redir, guard)
  if not fds then return st.bash and 1 or 2 end
  local code = exec(st, n.body, tested)
  if st.fds ~= fds then guard.old = L.kept(guard.old, fds, st.fds) end
  return code
end
function L.kept(old, inner, now)                                         -- `exec 3>x` inside a redirected group stays
  local t = {} for k, v in next, old do t[k] = v end
  for k, v in next, now do if inner[k] ~= v then t[k] = v end end
  return t
end
EX['sub'] = function(st, n, tested) st.line = n.line return subrun(sub_state(st), n.body, tested, n.redir) end
local function drain(r)                                                  -- the reader of a pipe is gone: the writer goes on until a pipe would be full, then it ends
  local co, room, here = r.co, 65536, cwd
  local ok, v = true, nil
  while coroutine.status(co) == 'suspended' and room > 0 do
    ok, v = coroutine.resume(co)
    if not ok then break end
    if type(v) == 'table' then relay(v) elseif v then room = room - #v end
  end
  if coroutine.status(co) == 'suspended' then coroutine.close(co) end
  go(here)
  if not ok then error(v, 0) end
end
function EX.pipe(st, n, tested)
  local last, data, readers, codes = #n, st.fds[0], {}, {}
  for k = 1, last do local w = n[k].words w = w and w[1] and w[1].plain if w and C[w] and not BUILTIN[w] then st.hashed[w] = true end end      -- `type` tells: looked up before the parts start
  for k = 1, last - 1 do
    local s, node = sub_state(st), n[k]
    local fds = {} for x, v in next, st.fds do fds[x] = v end
    fds[0] = data
    local co
    fds[1] = function(x)
      if x ~= '' then local here = cwd if coroutine.running() == co then coroutine.yield(x) else coroutine.yield({ to = co, s = x }) end go(here) end
      return true
    end
    s.fds = fds s.cwd = s.cwd or cwd
    co = coroutine.create(function() codes[k] = subrun(s, node, tested) end)
    limits[co] = limits[coroutine.running()]
    data = setmetatable({ co = co }, Reader)
    readers[k] = data
    data.chunk, data.pos = data:resume(), 1                              -- the parts begin in their order: each runs up to its first output
  end
  local s = sub_state(st)
  local fds = {} for x, v in next, st.fds do fds[x] = v end
  fds[0] = data s.fds = fds
  local ok, code = pcall(subrun, s, n[last], tested)
  for k = last - 1, 1, -1 do
    if ok then ok = pcall(drain, readers[k]) elseif coroutine.status(readers[k].co) == 'suspended' then coroutine.close(readers[k].co) end
  end
  if not ok then error(code, 0) end
  if st.bash or st.opt.pipefail then
    codes[last] = code
    local t = {} for k = 1, last do t[k - 1] = tostring(codes[k] or 141) end st.pipestatus = t
    if st.opt.pipefail then for k = 1, last do if (codes[k] or 141) ~= 0 then code = codes[k] or 141 end end end
  end
  return code
end
-- Background jobs take turns: one runs until it sleeps; whoever sleeps or waits runs the others.
function EX.bg(st, n)
  local s = sub_state(st)
  local copy, t = {}, st.var while t do for k, v in next, t do if copy[k] == nil then copy[k] = v end end t = getmetatable(t) t = t and t.__index end s.var = copy
  s.opt.e = st.opt.e s.bg = true
  local fds = {} for x, v in next, st.fds do fds[x] = v end fds[0] = L.reader('') s.fds = fds s.cwd = s.cwd or cwd
  local root = st.root
  local job = { pid = 100000 + #root.jobs + 1 }                          -- above every process number of iOS
  job.co = coroutine.create(function() return subrun(s, n.body, false) end)
  limits[job.co] = limits[coroutine.running()]
  root.jobs[#root.jobs + 1] = job st.jobs[#st.jobs + 1] = job job.number = #st.jobs
  st.lastjob = tostring(job.pid)
  L.turn(job)
  return 0
end
function L.turn(job)                                                     -- lets a job run until it sleeps
  local here, ok, v = cwd, nil, nil
  while true do
    ok, v = coroutine.resume(job.co)
    go(here)
    if ok and type(v) == 'table' and v.to then relay(v) else break end
  end
  if not ok then job.code = 2 if type(v) ~= 'table' or v.late then error(v, 0) end if v.killed then job.code = v.exit end return end
  if coroutine.status(job.co) == 'dead' then job.code = v else job.wake = v.wake end
end
local function alive(job) return not job.code and coroutine.status(job.co) == 'suspended' end
L.alive = alive
function L.pause(st, ms)                                                 -- sleep: the other jobs go on meanwhile
  local till = N.mach_ms() + ms
  if st.bg and coroutine.isyieldable() then coroutine.yield({ wake = till }) return end
  while true do
    local now, first, job = N.mach_ms(), till, nil
    for _, j in ipairs(st.root.jobs) do if alive(j) and j.wake < first then first, job = j.wake, j end end
    local l = left()
    if l and now + l < first then nap(math.max(0, l)) tick() end
    if first > now then nap(first - now) end
    if not job then if first <= now or N.mach_ms() >= till then return end else L.turn(job) end
  end
end
function L.finish(st, job, limit)                                        -- waits for a job -> exit code
  while alive(job) do
    tick()
    if limit and N.mach_ms() > limit then return end
    local first = job
    for _, j in ipairs(st.root.jobs) do if alive(j) and j.wake < first.wake then first = j end end
    local now = N.mach_ms()
    if st.bg and coroutine.isyieldable() then coroutine.yield({ wake = first.wake })
    elseif first.wake > now then local d, l = first.wake - now, left() nap(l and math.min(d, math.max(0, l)) or d) end
    if alive(first) and N.mach_ms() >= first.wake then L.turn(first) end
  end
  return job.code or 0
end
function EX.arith(st, n)
  st.line = n.line
  local text = single(st, n.w)
  if st.opt.x then trace(st, '(( ' .. text .. ' ))') end
  local was, name = st.plain, st.cmdname st.plain, st.cmdname = true, '(('
  local ok, v = pcall(L.arith, st, text, true)
  st.plain, st.cmdname = was, name
  if ok then return v == 0 and 1 or 0 end
  if type(v) == 'table' and v.abort then return 1 end
  error(v, 0)
end
function EX.time(st, n, tested)
  local t, c = N.mach_ms(), os.clock()
  local code = exec(st, n.body, tested)
  t, c = (N.mach_ms() - t) / 1000, os.clock() - c
  local e = output(st, 2)
  if e then
    if n.posix then e(('real %.2f\nuser %.2f\nsys 0.00\n'):format(t, c)) else e(('\nreal\t%dm%.3fs\nuser\t%dm%.3fs\nsys\t0m0.000s\n'):format(t // 60, t % 60, c // 60, c % 60)) end
  end
  return code
end
function EX.cond(st, n)                                                  -- [[ … ]]
  st.line = n.line
  local function test(e)
    local k = e[1]
    if k == 'not' then return not test(e[2]) elseif k == 'and' then return test(e[2]) and test(e[3]) elseif k == 'or' then return test(e[2]) or test(e[3]) end
    if k == 'word' then return single(st, e[2]) ~= '' end
    if k == 'un' then
      if e[2] == '-v' then return L.isset(st, single(st, e[3])) end
      return L.unary(st, e[2], single(st, e[3]))
    end
    local op, a = e[2], single(st, e[3])
    if op == '=' or op == '==' or op == '!=' then return matches(pattern(aspattern(st, e[4]), st.shopt and st.shopt.nocasematch), a) == (op ~= '!=') end
    if op == '=~' then
      local re = N.shell_regex(asregex(st, e[4]), true, st.shopt and st.shopt.nocasematch)
      if not re then return nil end
      local m = { re(a) }
      if not m[1] then assign(st, 'BASH_REMATCH', { v = {} }) return false end
      local v = { [0] = sub(a, m[1], m[2]) } for x = 3, #m do v[x - 2] = m[x] end
      st.var.BASH_REMATCH = { v = v } return true
    end
    local b = single(st, e[4])
    if op == '<' then return a < b elseif op == '>' then return a > b end
    if L.NUMERIC[op] then return L.NUMERIC[op](L.arith(st, a), L.arith(st, b)) end
    return L.binary(st, op, a, b)
  end
  if st.opt.x then trace(st, '[[ ' .. L.shown(st, n.e) .. ' ]]') end
  local r = test(n.e)
  if r == nil then return 2 end
  return r and 0 or 1
end
function L.shown(st, e)                                                  -- for set -x
  local k = e[1]
  if k == 'word' then return '-n ' .. L.quote(single(st, e[2])) elseif k == 'un' then return e[2] .. ' ' .. L.quote(single(st, e[3])) elseif k == 'bin' then return L.quote(single(st, e[3])) .. ' ' .. e[2] .. ' ' .. L.quote(single(st, e[4])) end
  return k == 'not' and '! ' .. L.shown(st, e[2]) or L.shown(st, e[2])
end

-- Commands. How a command of ours reads: STREAM gets the Reader, the names in QUIET never read, the others get all of the input as one text.
local STREAM = set 'sort sed cut awk head read cat tr grep egrep fgrep mapfile readarray unzip zip rm cp mv ln'
local QUIET = set [[: true false echo printf test [ cd pwd set shift export readonly unset local return break continue exit eval . source exec trap type command hash alias unalias getopts times ulimit umask let kill wait jobs
  basename dirname mkdir rmdir touch chmod chown ls find seq date sleep which uname id whoami hostname readlink realpath stat du df mktemp expr yes ps pgrep pkill pidof killall uptime env nohup nice sudo ionice time timeout
  launchctl uiopen open uicache plutil defaults sysctl reboot ldrestart sbreload respring curl wget declare typeset shopt builtin chdir fg bg bash sh]]
local PASS = set 'eval . source command exec env nohup nice sudo ionice time timeout bash sh builtin'     -- these run other commands with the same input
L.STREAM, L.QUIET, L.PASS = STREAM, QUIET, PASS
function L.input(st, name, argv)                                         -- the third argument of a command
  local r = st.fds[0]
  if type(r) ~= 'table' then return '' end
  if STREAM[name] or PASS[name] then return r end
  if QUIET[name] then return '' end
  if r == st.loopsource then for k = 2, #argv do if byte(argv[k]) ~= 45 then return '' end end end       -- in `while read` a command with operands leaves the list alone
  return r:all()
end
local function assignments(st, list, saved)                              -- NAME=value … -> what `set -x` shows. saved: for the time of a command; gets what to put back
  local shown = st.opt.x and {}
  for _, a in ipairs(list) do
    local v
    if a.list then if saved then saved[#saved + 1] = { a.v, rawget(st.var, a.v), rawget(st.exp, a.v) } end v = L.array(st, a) if shown then shown[#shown + 1] = a.v .. '=(' .. L.listed(st, a) .. ')' end
    else
      v = single(st, a.w, true)
      if saved then saved[#saved + 1] = { a.v, rawget(st.var, a.v), rawget(st.exp, a.v) } end
      if shown then shown[#shown + 1] = a.v .. (a.add and '+=' or '=') .. (st.bash and L.quote(v) or v) end
      if a.idx then
        if st.ro and st.ro[a.v] then fail(st, a.v .. ': readonly variable') end
        local k = index(st, a, a.v, true) local arr = L.own(st, a.v)
        arr.v[k] = a.add and (arr.v[k] or '') .. v or v
      else
        if a.add then v = st.int and st.int[a.v] and (get(st, a.v) or '0') .. '+(' .. v .. ')' or (get(st, a.v) or '') .. v end
        assign(st, a.v, v)
      end
    end
    if saved then st.exp[a.v] = true end
  end
  return shown
end
function L.array(st, a)                                                  -- NAME=(…)
  if st.ro and st.ro[a.v] then fail(st, a.v .. ': readonly variable') end
  local old = raw(st, a.v)
  local assoc, arr, at = type(old) == 'table' and old.assoc, nil, 0
  if a.add then arr = L.own(st, a.v) if not assoc then for k in next, arr.v do if k >= at then at = k + 1 end end end else arr = { v = {}, assoc = assoc } end
  local pairs_ = {}
  for _, e in ipairs(a.list) do
    if e.idx then
      local k = single(st, e.idx) if not assoc then k = L.arith(st, k) at = k + 1 end
      pairs_[#pairs_ + 1] = { k, single(st, e.w) }
    else local l = {} expand(st, e.w, l) for _, v in ipairs(l) do pairs_[#pairs_ + 1] = { at, v } at = at + 1 end end
  end
  for _, p in ipairs(pairs_) do arr.v[p[1]] = p[2] end
  st.var[a.v] = arr
  return arr
end
function L.listed(st, a) local arr, t = raw(st, a.v), {} for _, k in ipairs(keys(arr)) do t[#t + 1] = L.quote(arr.v[k]) end return concat(t, ' ') end

local external
function L.setexternal(f) external = f end
local function call_function(st, f, argv)
  if st.calls >= 1000 then fail(st, 'Maximum function recursion depth (1000) reached') end
  local args, locals, loops, fname, name = st.args, st.locals, st.loops, st.funcname, st.cmdname
  st.args = { unpack(argv, 2) } st.locals = {} st.loops = 0 st.calls = st.calls + 1 st.funcname = argv[1]
  local code
  code = exec(st, f.body, st.testedcall)
  if st.skip == 'return' then st.skip = nil end
  for k = #st.locals, 1, -1 do local l = st.locals[k] if l.opt then st.opt = l.opt else st.var[l[1]] = l[2] st.exp[l[1]] = l[3] if l[1] == 'IFS' then st.ifs = nil end end end
  st.args, st.locals, st.loops, st.calls, st.funcname, st.cmdname = args, locals, loops, st.calls - 1, fname, name
  return code
end
-- One command with its arguments -> exit code. plain: no functions (command, xargs, find -exec).
local WRITERS = set 'echo printf : true false read shift'                -- these cannot look at a file that is still in the buffer
local DIRECT = set 'cat tee yes env nohup nice sudo ionice time timeout bash sh xargs find unzip zip'      -- these pass on what others write, or write at once
local function invoke(st, argv, plain)
  local name = argv[1]
  step()
  if cwd ~= st.cwd then go(st.cwd) end                                   -- another task with a shell of its own may have had its turn
  local f = not plain and st.funcs[name]
  if f then return call_function(st, f, argv) end
  if dirty and not WRITERS[name] then flush() end
  local key, fn, builtin = name, C[name], BUILTIN[name]
  if not fn or not builtin then
    if builtin then warn(st, name .. (st.bash and ': command not found' or ': not found')) return 127 end
    local path = find(name, '/', 1, true)
    if path then key = program_name(name) fn = C[key] builtin = BUILTIN[key] end
    if not builtin then
      if name == '' then warn(st, st.bash and ': command not found' or ': Permission denied') return st.bash and 127 or 126 end
      if not fn or st.var.PATH and not path and find_program(st, name, true) then return external(st, argv) end
      st.hashed[name] = true
    end
    if path and key ~= 'sh' and key ~= 'bash' then argv[1] = key end
  end
  local fds = st.fds
  local out, err = fds[1], fds[2]
  if type(out) ~= 'function' then out = output(st, 1) or closed end
  if type(err) ~= 'function' then err = output(st, 2) or closed end
  local input = QUIET[key] and not PASS[key] and '' or L.input(st, key, argv)
  local was, cmd = st.plain, st.cmdname
  if builtin then st.cmdname = name end
  if SPECIAL[key] and not st.bash and not plain then
    local code = fn(st, argv, input, out, err) or 0
    st.cmdname = cmd
    return code
  end
  if key == 'umask' and argv[2] then L.saveumask(st) end
  st.plain = true
  local ok, code
  if builtin or DIRECT[key] then ok, code = pcall(fn, st, argv, input, out, err)
  else                                                                   -- programs write in blocks, messages at once: so `2>&1` shows them in the order of the original
    local t, n, size = {}, 0, 0
    local function block(s)
      n = n + 1 t[n] = s size = size + #s
      if size >= 4096 then local all = concat(t, '', 1, n) n, size = 0, 0 return out(all) end
      return true
    end
    if targets[out] then targets[block] = targets[out] end
    ok, code = pcall(fn, st, argv, input, block, err)
    if n > 0 and ok then out(n == 1 and t[1] or concat(t, '', 1, n)) end
  end
  st.plain, st.cmdname = was, cmd
  if ok then return code or 0 end
  if type(code) == 'table' and code.abort then return code.abort end
  error(code, 0)
end
function L.call(st, argv, input, out, err)                               -- for commands that run commands: xargs, find -exec, env, timeout …
  local old, fds = st.fds, nil
  local guard <close> = setmetatable({ st = st, old = old }, Guard)
  if type(input) == 'string' then input = L.reader(input) end
  if input ~= old[0] or out ~= old[1] or err ~= old[2] then
    fds = {} for k, v in next, old do fds[k] = v end
    fds[0], fds[1], fds[2] = input, out ~= closed and out or false, err ~= closed and err or false
    st.fds = fds
  end
  return invoke(st, argv, true)
end
local function perform(st, n, argv, tested, errfd)                       -- a simple command whose words are expanded and whose redirections are made
  local name, sets = argv[1], n.set
  local traced
  if not name then
    if sets then
      traced = assignments(st, sets)
      if traced then local now = st.fds st.fds = { [2] = errfd } trace(st, concat(traced, st.bash and '\n+ ' or ' ')) st.fds = now end
    end
    return st.subcode
  end
  local saved
  local f = st.funcs[name]
  if sets then
    if not (SPECIAL[name] and not f and not st.bash) then saved = {} end
    traced = assignments(st, sets, saved)
  end
  if st.opt.x then
    local t = traced or {}
    if st.bash then if #t > 0 then t = { concat(t, '\n+ ') .. '\n+' } end for _, v in ipairs(argv) do t[#t + 1] = L.quote(v) end else for _, v in ipairs(argv) do t[#t + 1] = v end end
    local now = st.fds st.fds = { [2] = errfd } trace(st, concat(t, ' ')) st.fds = now
  end
  local code
  st.testedcall = tested
  if name == 'exec' and not f and argv[2] then
    table.remove(argv, 1)
    if argv[1] == '--' then table.remove(argv, 1) end
    st.cmdname = 'exec' local key = program_name(argv[1]) or argv[1]
    if not C[key] and not find_program(st, argv[1]) then warn(st, argv[1] .. ': not found') error({ exit = 127, killed = false }, 0) end
    st.cmdname = nil st.traps.EXIT = nil
    error({ exit = invoke(st, argv, true) }, 0)
  end
  code = invoke(st, argv)
  if saved then for k = #saved, 1, -1 do local s = saved[k] st.var[s[1]] = s[2] st.exp[s[1]] = s[3] if s[1] == 'IFS' then st.ifs = nil end end end
  return code
end
function EX.cmd(st, n, tested)
  st.line = n.line st.subcode = 0
  local argv, words = {}, n.words
  local declares = n.declares or not st.bash and words[2] and (words[1].plain and L.DECLARES[words[1].plain])
  for k = 1, #words do
    local w = words[k]
    if w.plain then argv[#argv + 1] = w.plain
    elseif w.array then
      local a = w.array argv[#argv + 1] = a.v st.pending = st.pending or {} st.pending[a.v] = a
    elseif declares and w[1] and w[1].s and not w[1].q and find(w[1].s, '^[%a_][%w_]*%+?=') then
      for _, x in ipairs(st.bash and alternatives(w) or { w }) do
        local eq = find(x[1].s, '=', 1, true)
        argv[#argv + 1] = sub(x[1].s, 1, eq) .. single(st, { { s = sub(x[1].s, eq + 1), q = false }, unpack(x, 2) }, true)
      end
    else expand(st, w, argv) end
  end
  if not n.redir then
    local code = perform(st, n, argv, tested, st.fds[2])
    if st.after then L.afterwards(st) end
    return code
  end
  local guard <close> = setmetatable({}, Guard)
  local errfd = st.fds[2]
  local fds = redirect(st, n.redir, guard)
  if not fds then
    if argv[1] and SPECIAL[argv[1]] and not st.bash then error({ exit = 2 }, 0) end
    return st.bash and 1 or 2
  end
  if argv[1] == 'exec' and not argv[2] then
    if st.opt.x then st.fds = { [2] = errfd } trace(st, 'exec') end
    guard.old = fds
    for k = #guard, 1, -1 do st.root.handles[#st.root.handles + 1] = guard[k] guard[k] = nil end
    return 0
  end
  local code = perform(st, n, argv, tested, errfd)
  if st.fds ~= fds then guard.old = L.kept(guard.old, fds, st.fds) end
  if st.after then L.afterwards(st) end
  return code
end

-- ---------- starting ----------
function L.eval(st, text, line, tested)                                          -- commands in a text, in this shell
  local next_, code = L.parser(text, st, line or 1), 0
  while true do
    local n, done = next_(1)
    if done then return code end
    if n then code = exec(st, n, tested) if st.skip then return code end end
  end
end
function L.run(st, n) return exec(st, n) end
L.subrun = subrun
function L.substate(st) return sub_state(st) end
function L.capture(st, body)                                             -- the output of a tree as text
  local t = {}
  local s = sub_state(st) s.fds = L.kept(st.fds, {}, { [1] = function(x) t[#t + 1] = x end })
  subrun(s, body, false) return concat(t)
end
local function main(st, text)
  if not st.bash then return L.eval(st, text) end
  local next_, code = L.parser(text, st, 1), 0
  while true do                                                          -- bash goes on with the next line after a mistake in an expansion
    local n, done = next_(1)
    if done then return code end
    if n then
      local ok, e = pcall(exec, st, n)
      if ok then code = e elseif type(e) == 'table' and e.discard then code = e.exit st.code = code st.plain, st.cmdname = nil, nil else error(e, 0) end
      if st.skip then return code end
    end
  end
end
-- o: input (Reader), out, err (functions), zero, args, bash, script (the text is a file), opt (letters), parent (state whose environment it gets)
function L.start(text, o)
  if not o.parent then cwd = lfs.currentdir() base = cwd end
  local here = cwd
  local st = { var = {}, exp = {}, funcs = {}, alias = {}, hashed = {}, opt = o.opt or {}, traps = {}, args = o.args or {}, zero = o.zero, bash = o.bash, code = 0, subcode = 0, line = 1, depth = 0, calls = 0, loops = 0, jobs = {}, script = o.script, cwd = cwd }
  st.fds = { [0] = o.input, [1] = o.out, [2] = o.err }
  if o.parent then
    local p = o.parent
    st.depth, st.bg = p.depth + 1, p.bg
    if st.depth > 40 then fail(p, 'too many shells inside each other') end
    local t, seen = p.var, {}
    while t do                                                           -- what the parent has set or removed; the rest is in the environment of the process
      for k, v in next, t do if not seen[k] then
        seen[k] = true
        if type(v) == 'table' then v = v.v[0] or v.v['0'] end
        if v and exported(p, k) then st.var[k] = v st.exp[k] = true elseif getenv(k) then st.var[k] = false end
      end end
      t = getmetatable(t) t = t and t.__index
    end
    for k, v in next, p.fds do if k > 2 then st.fds[k] = v end end
    if p.ignored then st.ignored = p.ignored for k in next, p.ignored do st.traps[k] = '' end end
  end
  st.root = { jobs = {}, signals = {}, handles = {}, begun = N.mach_ms(), st = st }
  local first = st.fds
  local ok, e = pcall(main, st, text)
  if not ok and type(e) == 'table' and (e.exit or e.abort) and not e.killed then ok, e = true, e.exit or e.abort end
  if st.traps.EXIT and ok then ok, e = pcall(leave, st, e & 255) if not ok and type(e) == 'table' and e.exit then ok, e = true, e.exit end end
  -- What still runs in the background gets up to ten seconds; a real shell would leave it running.
  if ok and st.root.jobs[1] then
    local limit = N.mach_ms() + 10000
    for _, j in ipairs(st.root.jobs) do if alive(j) then local done, x = pcall(L.finish, st, j, limit) if not done then ok, e = false, x break end end end
  end
  for _, j in ipairs(st.root.jobs) do if coroutine.status(j.co) == 'suspended' then coroutine.close(j.co) end end
  flush()
  for _, h in ipairs(st.root.handles) do pcall(h.close, h) end
  if st.umask then L.setumask(st.umask) end
  go(here)
  if not o.parent then cwd = nil end
  if ok then return e & 255 end
  if type(e) == 'table' and e.killed then return e.exit, e.exit - 128 end      -- and the signal: `kill -9 $$`
  error(e, 0)
end
return L
