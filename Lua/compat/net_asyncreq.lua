-- The request behind a stream (s.__req of http.*_stream), as the original shows it: async_http_request_object with
-- cancel, is_completion, is_response_ready, progress, read_chunk, response_head, results (observed 2026-12-25 on 1.3.8-20261225, docs/ORIGINAL-20261225.md).
-- Laid over the userdata of Lua/compat/net.c, whose poll() and close() the stream object keeps using; what one of the two reads, the other does not get.
local P, mt = ...
local type, select, pcall, error, setmetatable = type, select, pcall, error, setmetatable
local real_metatable = P.debug.getmetatable                                                            -- debug.getmetatable hands scripts a copy
if type(mt) ~= 'table' or type(mt.__index) ~= 'table' or mt.__index.is_completion then return end
local M, poll, close = mt.__index, mt.__index.poll, mt.__index.close
local state = setmetatable({}, { __mode = 'k' })
local function look(n, r)                                                                           -- the state after one more look at the request
  if n == 0 or type(r) ~= 'userdata' or real_metatable(r) ~= mt then error(("bad argument #1 to '?' (async_http_request_object expected, got %s)"):format(n == 0 and 'no value' or type(r)), 3) end
  local s = state[r] if not s then s = { ready = false, done = false, chunks = {}, sent = 0, to_send = 0, received = 0, to_receive = 0 } state[r] = s end
  if s.canceled then return s end
  local ok, ready, done, status, lines, data, failure, sent, to_send, received, to_receive = pcall(poll, r)
  if not ok then s.canceled, s.ready, s.done = true, true, true return s end                           -- closed by the stream object
  if lines then local h = {} for l in lines:gmatch('[^\n]+') do local k, v = l:match('^(.-): ?(.*)$') if k then h[k] = v end end s.headers = h end
  if ready and not s.ready then s.ready, s.status = true, status end
  if data and #data > 0 then s.chunks[#s.chunks + 1] = data end
  if done then s.done, s.ready = true, true if failure then s.failure = P.english_error and P.english_error(failure) or failure end end
  s.sent, s.to_send, s.received, s.to_receive = sent or s.sent, to_send or s.to_send, received or s.received, to_receive or s.to_receive
  return s
end
local function head(s)
  if not s.ready then return nil, nil end
  if s.failure and (s.status == nil or s.status < 0) then return -1, '' end
  return s.status, P.header_json(s.headers or {})
end
function M.is_response_ready(...) return look(select('#', ...), ...).ready end
function M.is_completion(...) return look(select('#', ...), ...).done end
function M.progress(...)
  local s = look(select('#', ...), ...)
  return { count_of_bytes_sent = s.sent, count_of_bytes_expected_to_send = s.to_send, count_of_bytes_received = s.received, count_of_bytes_expected_to_receive = s.to_receive }
end
function M.response_head(...) return head(look(select('#', ...), ...)) end
-- What has arrived since the last call | nil, nil when there is nothing (yet, or any more) | nil, the reason of a failure.
function M.read_chunk(...)
  local s = look(select('#', ...), ...)
  if s.canceled then return nil, 'request canceled' end
  if s.chunks[1] then local d = table.concat(s.chunks) s.chunks = {} return d, nil end
  if s.failure then return nil, s.failure end
  return nil, nil
end
function M.results(...) local s = look(select('#', ...), ...) local code, headers = head(s) return code, headers, s.failure or '' end
function M.cancel(...)
  local s = look(select('#', ...), ...) local r = ...
  if not s.canceled then s.canceled, s.ready, s.done = true, true, true pcall(close, r) end
end
