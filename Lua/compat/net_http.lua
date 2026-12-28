-- http.*_stream, http.sse, http.new_proxy_session, http.request, cookies, forms, simple_http. Loaded at the first use.
local P, N = ...
local error = P.error                                                    -- names functions as the calling line does (Lua/handbook/handbook.lua)
local pcall, type, tonumber, tostring, setmetatable, getmetatable = pcall, type, tonumber, tostring, setmetatable, getmetatable
local M = {}
N.load('asyncreq')(P, N.request_mt)                                                                             -- the methods of s.__req: net_asyncreq.lua
local function bad(n, what, name, want, got) P.fail(("bad argument #%d%s to '%s' (%s expected, got %s)"):format(n, what and '(' .. what .. ')' or '', name, want, got)) end
local function is_session(v) return type(v) == 'userdata' and getmetatable(v) == N.session_mt end
local function text(name, ...) local v = ... if type(v) == 'number' then v = tostring(v) end if type(v) ~= 'string' then bad(1, nil, name, 'string', select('#', ...) < 1 and 'no value' or type(v)) end return v end

-- ---------- one streamed request ----------
local Raw = {} Raw.__index = Raw
local DEFAULT_IDLE = 60                                                                             -- seconds without data; assumption: URLRequest's own default
local function clock() return sys.mtime() end
local function open(session, method, o, name)                                                        -- `raw` does nothing here: the address is always escaped
  local url, headers, body = P.http_prepare(method, o, method ~= 'GET' and method ~= 'HEAD', false, name) if not url then return nil, headers end
  local spec = { method = method, url = url, timeout = tonumber(o.timeout) or DEFAULT_IDLE, body = method ~= 'GET' and method ~= 'HEAD' }
  local h, any = {}, false for k, v in pairs(headers) do k, v = tostring(k), tostring(v) if not (k .. v):find('[\r\n%z]') then h[k] = v any = true end end if any then spec.headers = h end
  return N.net_open(json.encode(spec), body, session)
end
local function raw_stream(session, method, o, name)
  local req, e = open(session, method, o, name)
  return setmetatable({ __closed = false, __poll_interval_ms = math.max(1, math.tointeger(tonumber(o.poll_interval_ms)) or 10), __req = req or nil, __failed = not req and tostring(e) or nil, __response_ready = false }, Raw)
end
local function pump(s)                                                                              -- one look at the request: data | nil; sets the response and __end
  if s.__failed then s.__response_ready, s.__response_code, s.__response_headers, s.__end = true, -1, {}, 'network_error:' .. s.__failed return end
  local ready, done, status, lines, data, failure = s.__req:poll()
  if lines then local h = {} for l in lines:gmatch('[^\n]+') do local k, v = l:match('^(.-): ?(.*)$') if k then h[k] = v end end s.__response_headers = h end
  if ready and not s.__response_ready then s.__response_ready, s.__response_code, s.__response_headers = true, status, s.__response_headers or {} end
  if done then s.__end = failure and 'network_error:' .. P.english_error(failure) or 'eof' end
  return data
end
local function wait(s, timeout, look)                                                               -- timeout in ms; none or negative: no limit
  timeout = tonumber(timeout) if timeout and timeout < 0 then timeout = nil end local from = clock()
  while true do
    local a = look() if a then return a end
    if timeout and clock() - from >= timeout then return nil end
    sys.msleep(s.__poll_interval_ms)
  end
end
function Raw:close(reason)
  if not self.__closed then self.__closed, self.__close_reason = true, reason == nil and 'closed' or reason local r = self.__req self.__req = nil if r then r:close() end end
  return true
end
Raw.__gc = function(self) local r = rawget(self, '__req') if r then r:close() end end
function Raw:is_closed() return self.__closed end
function Raw:response(timeout)
  if self.__closed then return nil, nil, self.__close_reason end
  local ok = wait(self, timeout, function()
    if not self.__response_ready then local d = pump(self) if d then self.__ahead = (self.__ahead or '') .. d end end return self.__response_ready
  end)
  if not ok then return nil, nil, 'timeout' end return self.__response_code, self.__response_headers, nil
end
function Raw:read(timeout)
  if self.__closed then return nil, self.__close_reason end
  local d = wait(self, timeout, function()
    if self.__ahead then local a = self.__ahead self.__ahead = nil return a end
    if self.__end then return true end local a = pump(self) return a or self.__end and true
  end)
  if not d then return nil, 'timeout' end
  if d == true then self:close(self.__end) return nil, self.__close_reason end return d
end
local function options(o, name)
  if type(o) == 'function' then return { on_data = o, on_event = o } end
  if o == nil then return {} end if type(o) ~= 'table' then bad(1, 'options', name, 'table.function', type(o)) end return o
end
-- Shared by both listen(): `check` may refuse the response, `step` gives the next item.
local function listen(s, o, item_cb, check, step)
  if s.__closed then if type(o.on_close) == 'function' then pcall(o.on_close, s.__close_reason, s) end return nil, s.__close_reason end
  local function call(f, ...) if type(f) ~= 'function' then return end local ok, r = pcall(f, ...) if not ok then return 'callback_error:' .. tostring(r) end if r == true then return 'stopped' end end
  local function finish(reason)
    s:close(reason) reason = s.__close_reason local good = reason == 'eof' or reason == 'stopped'
    if not good and type(o.on_error) == 'function' then pcall(o.on_error, reason, s) end
    if type(o.on_close) == 'function' then pcall(o.on_close, reason, s) end
    if good then return true, reason end return nil, reason
  end
  local code, headers = s:response() local e = call(o.on_response, code, headers, s) or check and check(code, headers) if e then return finish(e) end
  while true do
    if s.__closed then return finish() end
    local d, why = step(s) if not d then return finish(why) end
    e = call(item_cb, d, s) if e and not s.__closed then return finish(e) end
  end
end
function Raw:listen(o) o = options(o, 'http_raw_stream.listen') return listen(self, o, o.on_data, nil, self.read) end

-- ---------- server-sent events ----------
local Sse = {} Sse.__index = Sse
local function connect(s) s.__raw = s.__build_stream() s.__buffer, s.__data_lines, s.__raw_lines, s.__events, s.__event_bytes = '', {}, {}, {}, 0 s.__closed, s.__close_reason, s.__event, s.__id, s.__retry = false, nil, nil, nil, nil end
local function dispatch(s)
  if #s.__data_lines > 0 then
    s.__events[#s.__events + 1] = { event = s.__event or 'message', data = table.concat(s.__data_lines, '\n'), id = s.__id, retry = s.__retry, raw = table.concat(s.__raw_lines, '\n') }
  end
  s.__data_lines, s.__raw_lines, s.__event_bytes, s.__event, s.__id, s.__retry = {}, {}, 0, nil, nil, nil
end
local function line(s, l)                                                                           -- nil, or the reason to give up
  if l:sub(-1) == '\r' then l = l:sub(1, -2) end if l == '' then return dispatch(s) end
  s.__raw_lines[#s.__raw_lines + 1] = l local f, v = l:match('^([^:]*): ?(.*)$') if not f then f, v = l, '' end
  if f == 'data' then s.__data_lines[#s.__data_lines + 1] = v s.__event_bytes = s.__event_bytes + #v if s.__event_bytes > s.__max_event_bytes then return 'event_too_large' end
  elseif f == 'event' then s.__event = v elseif f == 'id' and not v:find('\0', 1, true) then s.__id, s.__last_event_id = v, v elseif f == 'retry' then s.__retry = math.tointeger(tonumber(v)) end
end
local function feed(s, chunk)                                                                       -- only LF ends a line there, a CR in front of it is taken off
  local b, from = s.__buffer .. chunk, 1
  while true do
    local i = b:find('\n', from, true) if not i then break end local l = b:sub(from, i - 1) from = i + 1
    local why = line(s, l) if why then return why end
  end
  s.__buffer = b:sub(from) if #s.__buffer > s.__max_buffer_bytes then return 'buffer_overflow' end
end
function Sse:close(reason) if not self.__closed then self.__closed, self.__close_reason = true, reason == nil and 'closed' or reason self.__raw:close(self.__close_reason) end return true end
Sse.__gc = function(self) local r = rawget(self, '__raw') if r then r:close() end end
function Sse:is_closed() return self.__closed end
function Sse:last_event_id() return self.__last_event_id end
function Sse:response(timeout) if self.__closed then return nil, nil, self.__close_reason end return self.__raw:response(timeout) end
function Sse:next(timeout)
  if self.__closed then return nil, self.__close_reason end local from = clock() timeout = tonumber(timeout) if timeout and timeout < 0 then timeout = nil end
  while true do
    if #self.__events > 0 then return table.remove(self.__events, 1) end
    local d, why = self.__raw:read(timeout and math.max(0, timeout - (clock() - from)))
    if not d then if why == 'timeout' then return nil, why end if self.__buffer ~= '' then line(self, self.__buffer) self.__buffer = '' end self:close(why) return nil, self.__close_reason end
    why = #d > self.__max_buffer_bytes and 'buffer_overflow' or feed(self, d) if why then self:close(why) return nil, why end
  end
end
function Sse:reconnect() self.__raw:close() connect(self) return true end
function Sse:listen(o)
  o = options(o, 'sse_stream.listen')
  return listen(self, o, type(o.on_event) == 'function' and o.on_event or o.on_message, function(code, headers)
    if self.__require_ok_status and (code < 200 or code > 299) then return 'invalid_status:' .. code end
    if not self.__require_event_stream then return end local ct for k, v in pairs(headers) do if k:lower() == 'content-type' then ct = v end end ct = tostring(ct)
    if not ct:lower():find('^%s*text/event%-stream') then return 'invalid_content_type:' .. ct end
  end, self.next)
end
-- arguments: [session,] [method,] options
local function stream_args(name, method, ...)
  local a, n, session = table.pack(...), 1 if is_session(a[1]) then session, n = a[1], 2 elseif a[1] == nil or type(a[1]) ~= 'table' and type(a[1]) ~= 'string' or not method and type(a[1]) ~= 'string' then bad(1, 'session', name, 'http_session_object', type(a[1])) end
  if not method then method = a[n] n = n + 1 if type(method) ~= 'string' then bad(n - 1, 'method', name, 'string', n - 1 > a.n and 'no value' or type(method)) end end
  local o = a[n] if type(o) ~= 'table' then bad(n, 'options', name, 'table', n > a.n and 'no value' or type(o)) end
  if type(o.url) ~= 'string' then bad(n, 'options.url', name, 'string', type(o.url)) end return session, method:upper(), o
end
function M.stream(name, method) return function(...) local s, m, o = stream_args(name, method, ...) return raw_stream(s, m, o, name:match('[^.]*$')), nil end end
function M.sse(...)
  local session, _, o = stream_args('http.sse', 'GET', ...)
  local s = setmetatable({ __poll_interval_ms = math.max(1, math.tointeger(tonumber(o.poll_interval_ms)) or 10), __max_buffer_bytes = tonumber(o.max_buffer_bytes) or 1048576, __max_event_bytes = tonumber(o.max_event_bytes) or 262144,
    __require_ok_status = o.require_ok_status ~= false, __require_event_stream = o.require_event_stream ~= false, __last_event_id = type(o.last_event_id) == 'string' and o.last_event_id or nil }, Sse)
  s.__build_stream = function()
    local q, seen = {}, {} for k, v in pairs(o) do q[k] = v end q.headers = {} for k, v in pairs(P.http_headers(o.headers)) do local low = tostring(k):lower() seen[low] = true if low ~= 'last-event-id' then q.headers[k] = v end end
    if not seen.accept then q.headers.Accept = 'text/event-stream' end if not seen['cache-control'] then q.headers['Cache-Control'] = 'no-cache' end
    if s.__last_event_id then q.headers['Last-Event-ID'] = s.__last_event_id end
    return raw_stream(session, type(o.method) == 'string' and o.method:upper() or 'GET', q)
  end
  connect(s) return s, nil
end

-- ---------- requests through a proxy session ----------
local function session_request(method, session, url, timeout, headers, data, raw)
  local name = 'http.' .. method:lower() local o = url
  if type(url) ~= 'table' then
    if type(url) ~= 'string' then bad(2, 'url', name, 'string.table', url == nil and 'no value' or type(url)) end
    if timeout ~= nil and not tonumber(timeout) then bad(3, 'timeout', name, 'opt.number', type(timeout)) end
    if method == 'GET' or method == 'HEAD' then raw, data = data, nil end o = { url = url, timeout = timeout, headers = (type(headers) == 'table' or type(headers) == 'string') and headers or nil, data = data, raw = raw }
  elseif type(o.url) ~= 'string' then local l = P.outside(1) local by = debug.getinfo(l + 1, 'l') error(("bad argument #1 to field '%s' (field `url` must be a string)"):format(method:lower()), by and by.currentline > 0 and l + 1 or 0) end
  local limit = (tonumber(o.timeout) or 10) * 1000 if limit <= 0 then return -1, nil, nil end
  local q = setmetatable({ timeout = limit / 1000 }, { __index = o }) local s, from = raw_stream(session, method, q), clock()
  local parts, size = {}, 0
  while true do
    local left = limit - (clock() - from) if left <= 0 then s:close() return -1, nil, nil end
    local d, why = s:read(left)
    if d then size = size + #d parts[#parts + 1] = d if size > 200 << 20 then s:close() return -1, '', 'http: more than 200 MB, use http.download' end
    elseif why == 'timeout' then s:close() return -1, nil, nil
    elseif why ~= 'eof' then if s.__response_code ~= -1 and why:find('Code=-1001', 1, true) then return -1, nil, nil end return -1, '', (why:gsub('^network_error:', '')) else break end
  end
  local body = table.concat(parts)
  if o.download_file then if not file.write(o.download_file, body) then error(("bad argument #1 to field '%s' (field `download_file` must be a valid path)"):format(method:lower()), 0) end body = o.download_file end
  return s.__response_code, P.header_json(s.__response_headers), body
end
P.http_session = session_request
-- http.request(method, url | options [, timeout, headers, data, raw]); the older http.request{…} of XtouchPR is passed on.
function M.request(old) return function(a, ...)
  if type(a) == 'table' then return old(a, ...) end
  local session, method = nil, a local r = table.pack(...) if is_session(a) then session, method = a, table.remove(r, 1) r.n = r.n - 1 end
  if type(method) ~= 'string' then bad(1, 'session', 'http.request', 'http_session_object', type(a)) end
  if type(r[1]) ~= 'string' and type(r[1]) ~= 'table' then bad(session and 3 or 2, 'url', 'http.request', 'string.table', r[1] == nil and 'no value' or type(r[1])) end
  if session then return session_request(method:upper(), session, table.unpack(r, 1, 5)) end return P.http_call(method:upper(), table.unpack(r, 1, 5))
end end
function M.new_proxy_session(t)
  if type(t) ~= 'table' then bad(1, nil, 'http.new_proxy_session', 'table', t == nil and 'no value' or type(t)) end
  local p, lines, any = {}, {}, false local function wrong(k, w) P.fail(("bad argument #1 to 'http.new_proxy_session' (field `%s` must be a %s)"):format(k, w)) end
  for _, k in ipairs { 'HTTP', 'HTTPS' } do
    local port, host, on = t[k .. 'Port'], t[k .. 'Proxy'], t[k .. 'Enable']
    if port ~= nil then if math.type(port) ~= 'integer' then wrong(k .. 'Port', 'number') end p[k .. 'Port'] = port end
    if host ~= nil then if type(host) ~= 'string' then wrong(k .. 'Proxy', 'string') end p[k .. 'Proxy'] = host end
    if on ~= nil then p[k .. 'Enable'] = type(on) == 'number' and math.tointeger(on) or on and 1 or 0 end
  end
  local ks = {} for k in pairs(p) do ks[#ks + 1] = k end table.sort(ks)
  for _, k in ipairs(ks) do local v = tostring(p[k]) if not v:find('^[%w_]+$') then v = '"' .. v:gsub('["\\]', '\\%0') .. '"' end lines[#lines + 1] = ('    %s = %s;\n'):format(k, v) any = true end
  local s, e = N.net_session(any and json.encode(p) or '{}') if not s then error(e, 0) end
  M.text[s] = '{\n' .. table.concat(lines) .. '}' return s
end
M.text = setmetatable({}, { __mode = 'k' })

-- ---------- cookies, escapes, forms ----------
function M.cookies_for_url(...) return N.net_cookies(text('http.cookies_for_url', ...), false) end
function M.delete_cookies_for_url(...) N.net_cookies(text('?', ...), true) return true end
function M.escape(...) return (text('http.escape', ...):gsub('[^%w%-_%.~]', function(c) return ('%%%02X'):format(c:byte()) end)) end
local function unescape(s) if not utf8.len(s) then return '' end return (s:gsub('%%(%x%x)', function(h) return string.char(tonumber(h, 16)) end)) end      -- as there: a text that is no UTF-8 gives nothing
function M.unescape(...) return unescape(text('http.unescape', ...)) end
local function arrays(t)                                                                            -- keys "0".."n-1" -> a list
  local n = 0 for k, v in pairs(t) do n = n + 1 if type(v) == 'table' then t[k] = arrays(v) end end
  if n == 0 then return t end local l = {} for i = 1, n do local v = t[tostring(i - 1)] if v == nil then return t end l[i] = v end
  return type(json.array_mt) == 'table' and setmetatable(l, json.array_mt) or l
end
function M.form_urlencoded_to_table(...)
  local out = {}
  for pair in text('http.form_urlencoded_to_table', ...):gmatch('[^&]+') do
    local k, v = pair:match('^([^=]+)=(.*)$')
    if k then
      k, v = unescape(k):match('^%Z*'), unescape(v):match('^%Z*') local base, rest = k:match('^([^%[]+)(%[.*)$') local t, last, depth = out, base or k, 0
      for sub in (rest or ''):gmatch('%[([^%[%]]*)') do                                        -- "a[b" counts like "a[b]", "[]" is no step
        if sub ~= '' then depth = depth + 1 if depth > 32 then break end if type(t[last]) ~= 'table' then t[last] = {} end t, last = t[last], sub end
      end
      t[last] = v
    end
  end
  for k, v in pairs(out) do if type(v) == 'table' then out[k] = arrays(v) end end return out
end

-- ---------- simple_http: the body, or nil unless the answer is 2xx ----------
local function simple(name, code, _, body) if code and code >= 200 and code < 300 then return body end return nil end
local function seconds(n, v, name) if v ~= nil and not tonumber(v) then bad(n, 'timeout', name, 'opt.number', type(v)) end return v end
function M.simple_get(url, timeout, headers) if type(url) ~= 'string' then bad(1, 'url', 'simple_http.get', 'string', url == nil and 'no value' or type(url)) end return simple('get', http.get(url, seconds(2, timeout, 'simple_http.get'), headers)) end
function M.simple_post(url, data, timeout, headers) if type(url) ~= 'string' then bad(1, 'url', 'simple_http.post', 'string', url == nil and 'no value' or type(url)) end return simple('post', http.post(url, seconds(3, timeout, 'simple_http.post'), headers, data)) end
return M
