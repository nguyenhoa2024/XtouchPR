-- STOP AFTER 300 ms: the Stop button ends JavaScript that never returns.
local ok, js = pcall(require, 'jscore') if not ok then while true do sys.msleep(10) end end
pcall(function() js.context():eval 'while (true) {}' end)
sys.log('NOT STOPPED')
