-- sys.respring: the same respring the engine does for device.change_resolution. Runs after system_root.lua, which counts resprings from 1.
local before = _test_respring()
local ok, e = sys.respring() assert(ok == true and e == nil)
assert(_test_respring() == before + 1)
