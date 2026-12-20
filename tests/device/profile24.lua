-- Case 24, run alone under Instruments with a synthetic screen.
local start = sys.tick()
local nextSample, n, peak = 0, 0, 0
local function sample(phase)
    local rss = assert(app.used_memory())
    assert(rss > 0, "RSS unavailable")
    peak = math.max(peak, rss)
    print(phase, sys.tick()-start, n, rss, peak)
end
local function cycle(frame)
    assert(screen.snapshot())
    assert(type(screen.ocr()) == "string", "OCR")
    local gray = assert(cv.cvt_color(frame, "rgb2gray"))
    local mask = assert(cv.threshold(gray, 100, 255, "binary"))
    local edges = assert(cv.canny(mask, 50, 150))
    assert(edges:width()==1920 and edges:height()==1080, "edges")
end
local function run()
    print("phase elapsed_ms cycles rss_bytes sampled_peak_bytes")
    sample("baseline")
    local row = (string.char(0,0,0,255):rep(16)..string.char(255):rep(64)):rep(60)
    local frame = assert(image.new(1920,1080,row:rep(1080)))
    start = sys.tick()
    repeat
        cycle(frame)
        collectgarbage("collect") -- release native image userdata between iterations
        n = n+1
        local elapsed = sys.tick()-start
        if elapsed >= nextSample then
            sample("load")
            nextSample = elapsed + 5000
        end
    until elapsed >= 300000
    sample("end_load")
end
local ok, err = pcall(run)
if not ok then
    print("FAIL 24", n, sys.tick()-start)
    error(err)
end
print("24 workload complete; measure 30s idle after Lua exits")
