-- STOP AFTER 300 ms: the Stop button reaches a function that runs on the main thread for the script, and a waiting spawn.
pcall(dispatch_sync, dispatch_get_main_queue(), function() while true do sys.msleep(10) end end)
require 'spawn'.run('sleep', '20')
sys.log('NOT STOPPED')
