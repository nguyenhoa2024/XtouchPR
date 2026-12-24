-- httpGet, httpPost and ftp.*: these go through curl in the original, so they do here (third_party/curl by way of lcurl). Loaded at the first use; without libcurl this gives nil and the older ways stay.
-- Bytes on the wire and answers as recorded from the original, tests/compat/observed_n4net.lua.
local P = ...
local have, curl = pcall(require, 'lcurl') if not have then return nil end
local M = {}
local function missing(url) return ('No such file `%s`.'):format(url) end
-- One transfer; the other tasks go on. `step` is asked after every round and ends the transfer by an answer other than nil. true | nil, number, text
local function run(set, step)
  local e, m = curl.easy(), curl.multi()
  local both <close> = setmetatable({}, { __close = function() pcall(m.remove_handle, m, e) pcall(m.close, m) pcall(e.close, e) end })
  local ok, why = pcall(e.setopt, e, set) if not ok then return nil, type(why) == 'userdata' and why:no() or 3, 'URL using bad/illegal format or missing URL' end
  m:add_handle(e)
  while true do
    local n = m:perform() local r = step and step(n) if r ~= nil then return r end if n == 0 then break end
    m:wait(15) sys.msleep(0)
  end
  local _, good, err = m:info_read() if good then return true, e:getinfo(curl.INFO_CONTENT_LENGTH_DOWNLOAD) end
  return nil, err and err:no() or 0, err and err:msg() or 'unknown error'
end
local function into(t) return function(s) t[#t + 1] = s return true end end
local function bad(i, fn, want, got)                                                              -- pcall(httpGet): '?' and no line
  local l = P.outside(1) local by = debug.getinfo(l + 1, 'l') by = by and by.currentline > 0 error(("bad argument #%d to '%s' (%s expected, got %s)"):format(i, by and fn or '?', want, got), by and l + 1 or 0)
end
local function text(i, v, fn, given) if type(v) == 'number' then v = tostring(v) end if type(v) ~= 'string' then bad(i, fn, 'string', v == nil and not given and 'no value' or type(v)) end return v end
local function number(i, v, fn) if v ~= nil and not tonumber(v) then bad(i, fn, 'opt.number', type(v)) end return tonumber(v) end

-- ---------- httpGet, httpPost: no redirections, nothing unpacked, certificates not checked, no cookies; a transfer that breaks or takes too long gives what has come ----------
local function web(url, seconds, more)
  if url:lower():find('^%s*file:') or seconds and seconds < 0 then return '' end
  local out = {} local set = { url = url:gsub(' ', '%%20'), writefunction = into(out), ssl_verifypeer = false, ssl_verifyhost = 0, nosignal = true } set.timeout_ms = math.ceil((seconds or 10) * 1000)      -- 0: no limit
  for k, v in pairs(more or {}) do set[k] = v end run(set) return table.concat(out)
end
function M.get(...) local url, s = ... url = text(1, url, 'httpGet', select('#', ...) > 0) return web(url, number(2, s, 'httpGet')) end
function M.post(...)
  local n, url, data, s, headers = select('#', ...), ... url, data = text(1, url, 'httpPost', n > 0), text(2, data, 'httpPost', n > 1) s = number(3, s, 'httpPost')
  local h = {} for k, v in pairs(type(headers) == 'table' and headers or {}) do if type(k) == 'string' and type(v) == 'string' and not (k .. v):find('[\r\n%z]') then h[#h + 1] = k .. ': ' .. v end end
  return web(url, s, { postfields = data, httpheader = h[1] and h or nil })
end

-- ---------- ftp ----------
local function base(url, seconds, more)
  local set = { url = url:gsub(' ', '%%20'), nosignal = true, connecttimeout_ms = math.ceil((seconds and seconds > 0 and seconds or 10) * 1000), writefunction = function() return true end, ssl_verifypeer = false, ssl_verifyhost = 0 }
  for k, v in pairs(more or {}) do set[k] = v end return set
end
-- The size, asked before everything else there: every failure but the connection's is a missing file.
local function size(url, seconds)
  local ok, n, why = run(base(url, seconds, { nobody = true })) if not ok then return nil, (n == 7 or n == 28) and "Couldn't connect to server" or missing(url) end
  n = math.tointeger(n) if not n or n < 0 then return nil, missing(url) end return n
end
-- The function is called whenever another `chunk` bytes are full. Without a size: every 10 ms or so, never at the end.
local function asked(callback, i)
  local ok, stop = pcall(callback, i) if not ok then if P.is_ctl(stop) then error(stop, 0) end sys.log('ftp: ' .. tostring(stop)) end return ok and stop == true
end
local function report(callback, chunk, info)
  local last, began, step, looked = 0, sys.mtime(), math.max(math.floor(chunk or 1), 1), sys.mtime()
  return function(count, over)
    if not callback or not chunk and over then return end
    if chunk then if count // step <= last then return end last = count // step
    else local t = sys.mtime() if t - looked < 10 or count == last then return end last, looked = count, t end
    return asked(callback, info(count, began)) and not over                                          -- too late after the last byte
  end
end
local function speed(count, began) return math.floor(count / math.max(sys.mtime() - began, 1) * 1000) end
function M.download(url, path, seconds, resume, callback, chunk)
  local total, why = size(url, seconds) if not total then return false, why end
  local start = resume and math.tointeger(file.size(path)) or 0 if start > total then start = 0 end
  local out <close>, e = io.open(path, start > 0 and 'ab' or 'wb') if not out then return false, e end
  local count, began, failed, stopped = 0, sys.mtime(), nil, nil
  local function info(n, from) return { resource_size = total, start_pos = start, size_download = n, speed_download = speed(n, from) } end
  if start == total and start > 0 then return true, info(0, began) end
  local tell = report(callback, chunk, info)
  local ok, _, words = run(base(url, seconds, { resume_from = start > 0 and start or nil, writefunction = function(s) local good, w = out:write(s) if not good then failed = w return false end count = count + #s return true end }),
    function(n) if tell(count, n == 0) then stopped = true return false end end)
  if stopped then return false, 'Failed writing received data to disk/application' end if not ok then return false, words end return true, info(count, began)
end
function M.upload(path, url, seconds, resume, callback, chunk)
  local total = file.size(path) if math.type(total) ~= 'integer' or lfs.attributes(path, 'mode') == 'directory' then return false, missing(path) end
  local src <close>, e = io.open(path, 'rb') if not src then return false, e end
  if url:sub(-1) == '/' then url = url .. string.encode_uri_component(path:match('[^/]*$')) end                      -- more than the original, which refuses a folder
  local start = 0 if resume then start = size(url, seconds) or 0 if start > total then start = 0 end end src:seek('set', start)
  local count, began, stopped = 0, sys.mtime(), nil
  local function info(n, from) return { resource_size = total, start_pos = start, size_upload = n, speed_upload = speed(n, from) } end
  if start == total and start > 0 then return true, info(0, began) end
  local tell, step = report(not chunk and callback or nil, nil, info), callback and chunk and math.max(math.floor(chunk), 1)
  local function piece(n)                                                                            -- with a size: called in front of every piece, with the bytes before it
    if stopped then return '' end if step then if count % step == 0 and asked(callback, info(count, began)) then stopped = true return '' end n = math.min(n, step - count % step) end
    local s = src:read(n) or '' count = count + #s return s
  end
  local ok, _, words = run(base(url, seconds, { upload = true, append = start > 0 or nil, infilesize_large = total - start, ftp_create_missing_dirs = curl.FTP_CREATE_DIR_RETRY or 2, readfunction = piece }),
    function(n) if tell(count, n == 0) then stopped = true return false end end)
  if stopped then return false, 'Transferred a partial file' end if not ok then return false, words end return true, info(count, began)
end
local function fetch(url, seconds, quote)
  local out = {} local ok, _, words = run(base(url, seconds, { writefunction = into(out), quote = quote })) if not ok then return nil, words end return table.concat(out)
end
function M.list(url, seconds) return fetch(url:sub(-1) == '/' and url or url .. '/', seconds) end
M.size = size
-- The size first, which fails for a folder: only a single file is ever deleted. The name counts from the folder of the login.
function M.rmf(url, seconds)
  if not url:find('^[Ff][Tt][Pp][Ss]?://') then return false, ('Invalid URL `%s`'):format(url) end
  local n, why = size(url, seconds) if not n then return false, why end local root, name = url:match('^(%a+://[^/]*)/(.*)$') name = string.decode_uri_component((name or ''):gsub(';type=%a$', ''))
  if name == '' or name:find('[\r\n%z]') then return false, missing(url) end local ok, e = fetch(root .. '/', seconds, { 'DELE ' .. name }) if not ok then return false, e end return true
end
function M.cmd(url, command, seconds)                                                               -- a command with LIST or NLST in it is left out
  if command:find('[\r\n%z]') then return nil, 'Quote command returned error' end return fetch(url, seconds, not command:find('LIST', 1, true) and not command:find('NLST', 1, true) and { command } or nil)
end
return M
