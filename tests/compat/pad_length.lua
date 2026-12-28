-- A target shorter than the input leaves all bytes unchanged.
local src = "a\0é"
for _, pad in ipairs {string.pad_start, string.pad_end, string.lpad, string.rpad} do
  for _, length in ipairs {#src, 0, -1, math.mininteger} do
    assert(pad(src, length, "xy") == src)
  end
end
