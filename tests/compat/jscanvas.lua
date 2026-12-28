-- `canvas` in jscore contexts. The first part: expression, then what the original (XXTouch 1.3.8-20261225) answered on 2026-12-26 on an iPhone; pixels are rrggbbaa, rows separated by |. "~" marks a promise.
-- What differs from the original is not in this list; it is in docs/ORIGINAL-20261225.md, "jscore". Text, PNG and PDF need iOS; the last part tests them against stand-ins (tests/jspdf_cg.h).
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local ok, js = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(js)) return end
local pre = [==[
function S(v) { return v === undefined ? 'undefined' : typeof v === 'string' ? v : typeof v === 'function' ? 'function ' + v.name + '/' + v.length : (function () { try { var j = JSON.stringify(v); return j === undefined ? String(v) : j } catch (e) { return String(v) } })() }
function T(e) { return 'THROW ' + (e && e.name) + ': ' + (e && e.message) + (e && e.code ? ' [' + e.code + ']' : '') }
function K(o) { return Object.getOwnPropertyNames(o).map(function (n) { var d = Object.getOwnPropertyDescriptor(o, n); return n + (d.get || d.set ? ':' + (d.get ? 'g' : '') + (d.set ? 's' : '') : typeof d.value === 'function' ? '()' + d.value.length : ':' + typeof d.value) + (d.enumerable ? '' : '-') }).join(' ') }
function P(c, x, y, w, h) { x = x || 0; y = y || 0; w = w || c.canvas.width; h = h || c.canvas.height; var d = c.getImageData(x, y, w, h).data, o = [], i, j, r; for (j = 0; j < h; j++) { r = []; for (i = 0; i < w; i++) { var k = (j * w + i) * 4; r.push([d[k], d[k + 1], d[k + 2], d[k + 3]].map(function (b) { return (b < 16 ? '0' : '') + b.toString(16) }).join('')) } o.push(r.join(' ')) } return o.join(' | ') }
function C(w, h, f) { var c = require('canvas').createCanvas(w, h).getContext('2d'); if (f) f(c); return c }
function D(w, h, f) { return P(C(w, h, f)) }
]==]
local observed = [===[
typeof require('canvas')
=> object
K(require('canvas'))
=> createCanvas()3 createImageData()0 loadImage()1 Canvas()0 CanvasGradient()0 CanvasPattern()0 Path2D()1 Image()0 ImageData()3 CanvasRenderingContext2D()0 DOMMatrix:undefined registerFont()2 deregisterAllFonts()0
Object.keys(require('canvas')).join(' ')
=> createCanvas createImageData loadImage Canvas CanvasGradient CanvasPattern Path2D Image ImageData CanvasRenderingContext2D DOMMatrix registerFont deregisterAllFonts
[require('canvas').createCanvas === createCanvas, require('canvas').Canvas === Canvas, require('canvas').Image === Image, require('canvas').loadImage === loadImage]
=> [true,true,true,true]
K(CanvasGradient) + ' ## ' + K(CanvasGradient.prototype)
=> length:number- name:string- prototype:object- ## constructor()0- addColorStop()2-
K(CanvasPattern) + ' ## ' + K(CanvasPattern.prototype)
=> length:number- name:string- prototype:object- ## constructor()0- setTransform()1-
K(Image) + ' ## ' + K(Image.prototype)
=> length:number- name:string- prototype:object- MODE_IMAGE:number MODE_MIME:number ## constructor()0- src:gs- dataMode:gs
K(ImageData) + ' ## ' + K(ImageData.prototype)
=> length:number- name:string- prototype:object- ## constructor()3-
String(createCanvas(4, 3)) + ' ' + createCanvas(4, 3).constructor.name + ' ' + (createCanvas(4, 3) instanceof Canvas)
=> [object Object] Canvas true
D(2, 2)
=> 00000000 00000000 | 00000000 00000000
D(2, 2, c => c.fillRect(0, 0, 1, 1))
=> 000000ff 00000000 | 00000000 00000000
D(2, 1, c => { c.fillStyle = 'rgba(255,0,0,0.5)'; c.fillRect(0, 0, 2, 1) })
=> ff000080 ff000080
D(2, 1, c => { c.fillStyle = 'rgba(200,100,50,0.3)'; c.fillRect(0, 0, 2, 1) })
=> c763324d c763324d
D(3, 2, c => { c.fillStyle = '#204060'; c.fillRect(0.5, 0.5, 2, 1) })
=> 1c3d5d3f 1e3e5e7f 1c3d5d3f | 1c3d5d3f 1e3e5e7f 1c3d5d3f
D(4, 4, c => { c.fillStyle = '#ff0000'; c.beginPath(); c.moveTo(0, 0); c.lineTo(4, 0); c.lineTo(0, 4); c.fill() })
=> ff0000ff ff0000ff ff0000ff ff000080 | ff0000ff ff0000ff ff000080 00000000 | ff0000ff ff000080 00000000 00000000 | ff000080 00000000 00000000 00000000
D(4, 4, c => { c.arc(2, 2, 2, 0, Math.PI * 2); c.fill() })
=> 00000049 000000e3 000000e3 00000049 | 000000e3 000000ff 000000ff 000000e3 | 000000e3 000000ff 000000ff 000000e3 | 00000049 000000e3 000000e3 00000049
D(3, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 3, 1); c.globalAlpha = 0.5; c.fillStyle = 'black'; c.fillRect(1, 0, 1, 1) })
=> ffffffff 7f7f7fff ffffffff
JSON.stringify((c => { var o = {}; for (var k of ['fillStyle', 'strokeStyle', 'lineWidth', 'globalAlpha', 'lineCap', 'lineJoin', 'miterLimit', 'globalCompositeOperation', 'textAlign', 'textBaseline', 'shadowColor', 'shadowBlur', 'shadowOffsetX', 'shadowOffsetY', 'lineDashOffset', 'imageSmoothingEnabled', 'imageSmoothingQuality', 'font', 'antialias', 'patternQuality', 'quality', 'textDrawingMode', 'direction', 'lang', 'pixelFormat', 'currentTransform']) { try { var v = c[k]; o[k] = v === undefined ? 'UNDEF' : v } catch (e) { o[k] = T(e) } } return o })(C(4, 3)))
=> {"fillStyle":"rgba(0,0,0,1.00)","strokeStyle":"rgba(0,0,0,1.00)","lineWidth":1,"globalAlpha":1,"lineCap":"butt","lineJoin":"miter","miterLimit":10,"globalCompositeOperation":"source-over","textAlign":"start","textBaseline":"alphabetic","shadowColor":"rgba(0,0,0,0.00)","shadowBlur":0,"shadowOffsetX":0,"shadowOffsetY":0,"lineDashOffset":0,"imageSmoothingEnabled":true,"imageSmoothingQuality":"medium","font":"10px sans-serif","antialias":"default","patternQuality":"good","quality":"good","textDrawingMode":"path","direction":"inherit","lang":"","pixelFormat":"RGBA32","currentTransform":{"a":1,"b":0,"c":0,"d":1,"e":0,"f":0}}
(c => [c.width, c.height, c.type, c.stride])(createCanvas(4, 3))
=> [4,3,"image",16]
(c => [c.width, c.height, c.type, c.stride])(createCanvas(300, 3))
=> [300,3,"image",1200]
(c => [c.width, c.height])(new Canvas())
=> THROW TypeError: Canvas constructor is not supported, use createCanvas(width, height)
(c => [c.width, c.height])(new Canvas(5, 6))
=> THROW TypeError: Canvas constructor is not supported, use createCanvas(width, height)
(c => [c.width, c.height])(createCanvas())
=> [300,150]
(c => [c.width, c.height])(createCanvas(0, 0))
=> [300,150]
(c => [c.width, c.height])(createCanvas(-1, 2))
=> [300,2]
(c => [c.width, c.height])(createCanvas(2.7, 2.2))
=> [2,2]
(c => [c.width, c.height])(createCanvas('3', '4'))
=> [3,4]
(c => [c.width, c.height])(createCanvas('a', 4))
=> [300,4]
(c => [c.width, c.height, c.type])(createCanvas(4, 4, 'svg'))
=> [4,4,"image"]
createCanvas(2, 2).getContext('webgl')
=> null
createCanvas(2, 2).getContext()
=> null
(c => c.getContext('2d') === c.getContext('2d'))(createCanvas(2, 2))
=> true
(c => c.getContext('2d').canvas === c)(createCanvas(2, 2))
=> true
(c => { var x = c.getContext('2d'); x.fillRect(0, 0, 2, 2); c.width = 3; return [c.width, P(x), x.fillStyle] })(createCanvas(2, 2))
=> [3,"00000000 00000000 00000000 | 00000000 00000000 00000000","rgba(0,0,0,1.00)"]
K(C(1, 1).getImageData(0, 0, 1, 1)) + ' ' + Object.prototype.toString.call(C(1, 1).getImageData(0, 0, 1, 1).data)
=> width:number height:number data:object [object Uint8ClampedArray]
(d => [d.width, d.height, d.data.length])(C(4, 4).getImageData(-1, -1, 2, 2))
=> [2,2,16]
D(2, 2, c => c.fillRect(0, 0, 2, 2)) + ' ' + P(C(2, 2, c => c.fillRect(0, 0, 2, 2)), -1, -1, 4, 4)
=> 000000ff 000000ff | 000000ff 000000ff 00000000 00000000 00000000 00000000 | 00000000 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000
C(4, 4).getImageData(0, 0, 0, 2).width
=> THROW IndexSizeError: The source width is 0 [1]
C(4, 4).getImageData().width
=> THROW IndexSizeError: The source width is 0 [1]
P(C(3, 3, c => c.fillRect(0, 0, 3, 3)), 2, 2, -2, -2)
=> 
C(2, 2).createImageData(2, 3).data.length
=> 24
C(2, 2).createImageData(new ImageData(3, 1)).width
=> 3
(d => [d.width, d.height, d.data.length])(new ImageData(new Uint8ClampedArray(16), 2))
=> [2,2,16]
new ImageData(new Uint8ClampedArray(15), 2)
=> {"data":{"0":0,"1":0,"2":0,"3":0,"4":0,"5":0,"6":0,"7":0,"8":0,"9":0,"10":0,"11":0,"12":0,"13":0,"14":0},"width":2,"height":1}
new ImageData()
=> {"data":{"0":0,"1":0,"2":0,"3":0},"width":1,"height":1}
createImageData(2, 2).data.length
=> 16
createImageData(new Uint8ClampedArray(16), 2, 2).height
=> 2
D(3, 2, c => { var d = c.createImageData(2, 2); d.data.set([255, 0, 0, 255, 200, 100, 50, 77, 0, 255, 0, 1, 9, 9, 9, 0]); c.putImageData(d, 1, 0) })
=> 00000000 ff0000ff c763324d | 00000000 00ff0001 00000000
D(2, 2, c => { c.fillRect(0, 0, 2, 2); c.putImageData(c.createImageData(1, 1), 0, 0) })
=> 00000000 000000ff | 000000ff 000000ff
D(3, 3, c => { c.fillRect(0, 0, 3, 3); c.putImageData(c.createImageData(3, 3), 0, 0, 1, 1, 1, 1) })
=> 000000ff 000000ff 000000ff | 000000ff 00000000 000000ff | 000000ff 000000ff 000000ff
C(2, 2).putImageData({ width: 1, height: 1, data: [1, 2, 3, 4] }, 0, 0)
=> undefined
D(3, 3, c => { c.rect(0.5, 0.5, 1.5, 1.5); c.fill() })
=> 0000003f 0000007f 00000000 | 0000007f 000000ff 00000000 | 00000000 00000000 00000000
D(3, 3, c => { c.rect(0.25, 0.25, 1.5, 1.5); c.fill() })
=> 0000008f 0000008f 00000000 | 0000008f 0000008f 00000000 | 00000000 00000000 00000000
D(3, 3, c => c.fillRect(0.25, 0.25, 1.5, 1.5))
=> 0000008f 0000008f 00000000 | 0000008f 0000008f 00000000 | 00000000 00000000 00000000
D(3, 2, c => { c.fillStyle = '#c86432'; c.rect(0.5, 0.5, 2, 1); c.fill() })
=> c661313f c762307f c661313f | c661313f c762307f c661313f
D(4, 2, c => { c.moveTo(0, 0); c.lineTo(4, 0); c.lineTo(0, 2); c.fill() })
=> 000000ff 000000ff 000000c0 00000040 | 000000c0 00000040 00000000 00000000
D(4, 4, c => { c.moveTo(0.3, 0.2); c.lineTo(3.7, 1.1); c.lineTo(1.4, 3.6); c.fill() })
=> 00000064 0000007b 00000037 00000003 | 00000047 000000ff 000000fd 00000051 | 00000005 000000ee 00000069 00000000 | 00000000 00000039 00000000 00000000
D(4, 4, c => { c.moveTo(0, 0); c.lineTo(4, 0); c.lineTo(4, 4); c.fill() })
=> 00000080 000000ff 000000ff 000000ff | 00000000 00000080 000000ff 000000ff | 00000000 00000000 00000080 000000ff | 00000000 00000000 00000000 00000080
D(8, 8, c => { c.lineWidth = 2; c.strokeRect(2, 2, 4, 4) })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 00000000 00000000 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 00000000 00000000 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 8, c => { c.lineWidth = 2; c.rect(2, 2, 4, 4); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 00000000 00000000 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 00000000 00000000 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 6, c => { c.lineWidth = 3; c.moveTo(1, 3); c.lineTo(7, 3); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 0000007f 0000007f 0000007f 0000007f 0000007f 0000007f 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 0000007f 0000007f 0000007f 0000007f 0000007f 0000007f 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 6, c => { c.lineWidth = 2; c.lineCap = 'square'; c.moveTo(2, 3); c.lineTo(6, 3); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 6, c => { c.lineWidth = 4; c.lineCap = 'round'; c.moveTo(3, 3); c.lineTo(5, 3); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000049 000000e3 000000ff 000000ff 000000e3 00000049 00000000 | 00000000 000000e3 000000ff 000000ff 000000ff 000000ff 000000e3 00000000 | 00000000 000000e3 000000ff 000000ff 000000ff 000000ff 000000e3 00000000 | 00000000 00000049 000000e3 000000ff 000000ff 000000e3 00000049 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 8, c => { c.lineWidth = 2; c.moveTo(1, 1); c.lineTo(6, 1); c.lineTo(6, 7); c.stroke() })
=> 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 8, c => { c.lineWidth = 2; c.lineJoin = 'bevel'; c.moveTo(1, 2); c.lineTo(6, 2); c.lineTo(6, 7); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 00000080 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 8, c => { c.lineWidth = 2; c.lineJoin = 'round'; c.moveTo(1, 2); c.lineTo(6, 2); c.lineTo(6, 7); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000c3 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 3, c => { c.setLineDash([2, 1]); c.moveTo(0, 1.5); c.lineTo(8, 1.5); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 000000ff 000000ff 00000000 000000ff 000000ff 00000000 000000ff 000000ff | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 3, c => { c.setLineDash([2, 1]); c.lineDashOffset = 1; c.moveTo(0, 1.5); c.lineTo(8, 1.5); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 000000ff 00000000 000000ff 000000ff 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(4, 4, c => { c.antialias = 'none'; c.arc(2, 2, 2, 0, Math.PI * 2); c.fill() })
=> 000000ff 000000ff 000000ff 000000ff | 000000ff 000000ff 000000ff 000000ff | 000000ff 000000ff 000000ff 000000ff | 000000ff 000000ff 000000ff 000000ff
D(3, 3, c => { c.antialias = 'none'; c.fillRect(0.5, 0.5, 1.4, 1.6) })
=> 000000ff 000000ff 00000000 | 000000ff 000000ff 00000000 | 000000ff 000000ff 00000000
D(5, 5, c => { c.rect(0, 0, 5, 5); c.rect(1, 1, 3, 3); c.fill('evenodd') })
=> 000000ff 000000ff 000000ff 000000ff 000000ff | 000000ff 00000000 00000000 00000000 000000ff | 000000ff 00000000 00000000 00000000 000000ff | 000000ff 00000000 00000000 00000000 000000ff | 000000ff 000000ff 000000ff 000000ff 000000ff
D(5, 5, c => { c.rect(0, 0, 5, 5); c.rect(1, 1, 3, 3); c.fill() })
=> 000000ff 000000ff 000000ff 000000ff 000000ff | 000000ff 000000ff 000000ff 000000ff 000000ff | 000000ff 000000ff 000000ff 000000ff 000000ff | 000000ff 000000ff 000000ff 000000ff 000000ff | 000000ff 000000ff 000000ff 000000ff 000000ff
D(4, 4, c => { c.quadraticCurveTo(4, 0, 4, 4); c.fill() })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.moveTo(0, 0); c.quadraticCurveTo(4, 0, 4, 4); c.fill() })
=> 00000077 000000cc 0000005b 00000000 | 00000000 00000080 000000ff 0000005b | 00000000 00000000 00000080 000000cc | 00000000 00000000 00000000 00000077
D(4, 4, c => { c.moveTo(0, 0); c.bezierCurveTo(4, 0, 0, 4, 4, 4); c.lineTo(0, 4); c.fill() })
=> 000000f4 00000089 00000000 00000000 | 000000ff 000000f7 00000000 00000000 | 000000ff 000000ff 00000008 00000000 | 000000ff 000000ff 00000076 0000000b
D(6, 6, c => { c.ellipse(3, 3, 3, 1.5, Math.PI / 4, 0, Math.PI * 2); c.fill() })
=> 00000005 0000004d 00000021 00000000 00000000 00000000 | 0000004d 000000ff 000000fc 00000083 00000001 00000000 | 00000021 000000fc 000000ff 000000ff 00000083 00000000 | 00000000 00000083 000000ff 000000ff 000000fc 00000021 | 00000000 00000001 00000083 000000fc 000000ff 0000004d | 00000000 00000000 00000000 00000021 0000004d 00000005
D(6, 6, c => { c.moveTo(0, 0); c.arcTo(6, 0, 6, 6, 4); c.lineTo(6, 6); c.fill() })
=> 00000080 000000ff 000000f2 000000ae 00000026 00000000 | 00000000 00000080 000000ff 000000ff 000000ef 00000026 | 00000000 00000000 00000080 000000ff 000000ff 000000ae | 00000000 00000000 00000000 00000080 000000ff 000000f2 | 00000000 00000000 00000000 00000000 00000080 000000ff | 00000000 00000000 00000000 00000000 00000000 00000080
D(6, 6, c => { c.roundRect(0, 0, 6, 6, 2); c.fill() })
=> 00000049 000000e3 000000ff 000000ff 000000e3 00000049 | 000000e3 000000ff 000000ff 000000ff 000000ff 000000e3 | 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff | 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff | 000000e3 000000ff 000000ff 000000ff 000000ff 000000e3 | 00000049 000000e3 000000ff 000000ff 000000e3 00000049
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'red'; c.fillRect(0, 0, 1, 1) })
=> ff0000ff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'green'; c.fillRect(0, 0, 1, 1) })
=> 008000ff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'blue'; c.fillRect(0, 0, 1, 1) })
=> 0000ffff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'gray'; c.fillRect(0, 0, 1, 1) })
=> 808080ff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'orange'; c.fillRect(0, 0, 1, 1) })
=> ffa500ff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'yellow'; c.fillRect(0, 0, 1, 1) })
=> ffff00ff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'cyan'; c.fillRect(0, 0, 1, 1) })
=> 00ffffff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'magenta'; c.fillRect(0, 0, 1, 1) })
=> ff00ffff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'purple'; c.fillRect(0, 0, 1, 1) })
=> 800080ff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'brown'; c.fillRect(0, 0, 1, 1) })
=> a52a2aff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'transparent'; c.fillRect(0, 0, 1, 1) })
=> 00000000
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'RED'; c.fillRect(0, 0, 1, 1) })
=> ff0000ff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'nonsense'; c.fillRect(0, 0, 1, 1) })
=> 010203ff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'clear'; c.fillRect(0, 0, 1, 1) })
=> 010203ff
D(1, 1, c => { c.fillStyle = '#010203'; c.fillStyle = 'pink'; c.fillRect(0, 0, 1, 1) })
=> ffc0cbff
(c => { c.fillStyle = '#010203'; c.fillStyle = '#f00'; return c.fillStyle })(C(1, 1))
=> rgba(255,0,0,1.00)
(c => { c.fillStyle = '#010203'; c.fillStyle = '#ff000080'; return c.fillStyle })(C(1, 1))
=> rgba(255,0,0,0.50)
(c => { c.fillStyle = '#010203'; c.fillStyle = '#f008'; return c.fillStyle })(C(1, 1))
=> rgba(255,0,0,0.53)
(c => { c.fillStyle = '#010203'; c.fillStyle = 'rgb(300,-1,3)'; return c.fillStyle })(C(1, 1))
=> rgba(255,0,3,1.00)
(c => { c.fillStyle = '#010203'; c.fillStyle = 'rgba(1,2,3,.5)'; return c.fillStyle })(C(1, 1))
=> rgba(1,2,3,0.50)
(c => { c.fillStyle = '#010203'; c.fillStyle = 'rgb(1 2 3)'; return c.fillStyle })(C(1, 1))
=> rgba(1,2,3,1.00)
(c => { c.fillStyle = '#010203'; c.fillStyle = 'ff0000'; return c.fillStyle })(C(1, 1))
=> rgba(1,2,3,1.00)
(c => { c.fillStyle = '#010203'; c.fillStyle = '#FF00ff'; return c.fillStyle })(C(1, 1))
=> rgba(255,0,255,1.00)
(c => { c.fillStyle = '#010203'; c.fillStyle = ''; return c.fillStyle })(C(1, 1))
=> rgba(1,2,3,1.00)
(c => { c.fillStyle = '#010203'; c.fillStyle = 0xff0000; return c.fillStyle })(C(1, 1))
=> rgba(1,2,3,1.00)
(c => { c.fillStyle = '#010203'; c.fillStyle = null; return c.fillStyle })(C(1, 1))
=> rgba(1,2,3,1.00)
(c => { c.fillStyle = '#010203'; c.fillStyle = undefined; return c.fillStyle })(C(1, 1))
=> rgba(1,2,3,1.00)
(c => { c.lineWidth = 0; return c.lineWidth })(C(1, 1))
=> 1
(c => { c.lineWidth = -1; return c.lineWidth })(C(1, 1))
=> 1
(c => { c.lineWidth = 2.5; return c.lineWidth })(C(1, 1))
=> 2.5
(c => { c.lineWidth = NaN; return c.lineWidth })(C(1, 1))
=> 1
(c => { c.globalAlpha = 2; return c.globalAlpha })(C(1, 1))
=> 1
(c => { c.globalAlpha = -1; return c.globalAlpha })(C(1, 1))
=> 0
(c => { c.globalAlpha = 0.3; return c.globalAlpha })(C(1, 1))
=> 0.3
(c => { c.lineCap = 'round'; return c.lineCap })(C(1, 1))
=> round
(c => { c.lineCap = 'x'; return c.lineCap })(C(1, 1))
=> butt
(c => { c.lineJoin = 'bevel'; return c.lineJoin })(C(1, 1))
=> bevel
(c => { c.lineJoin = 'x'; return c.lineJoin })(C(1, 1))
=> miter
(c => { c.miterLimit = 0; return c.miterLimit })(C(1, 1))
=> 10
(c => { c.miterLimit = -1; return c.miterLimit })(C(1, 1))
=> 10
(c => { c.textAlign = 'center'; return c.textAlign })(C(1, 1))
=> center
(c => { c.textAlign = 'x'; return c.textAlign })(C(1, 1))
=> start
(c => { c.textBaseline = 'top'; return c.textBaseline })(C(1, 1))
=> top
(c => { c.textBaseline = 'x'; return c.textBaseline })(C(1, 1))
=> alphabetic
(c => { c.textBaseline = 'ideographic'; return c.textBaseline })(C(1, 1))
=> ideographic
(c => { c.globalCompositeOperation = 'copy'; return c.globalCompositeOperation })(C(1, 1))
=> copy
(c => { c.globalCompositeOperation = 'x'; return c.globalCompositeOperation })(C(1, 1))
=> source-over
(c => { c.globalCompositeOperation = 'multiply'; return c.globalCompositeOperation })(C(1, 1))
=> multiply
(c => { c.globalCompositeOperation = 'lighter'; return c.globalCompositeOperation })(C(1, 1))
=> lighter
(c => { c.globalCompositeOperation = 'xor'; return c.globalCompositeOperation })(C(1, 1))
=> xor
(c => { c.globalCompositeOperation = 'clear'; return c.globalCompositeOperation })(C(1, 1))
=> source-over
(c => { c.globalCompositeOperation = 'saturation'; return c.globalCompositeOperation })(C(1, 1))
=> saturation
(c => { c.shadowBlur = 3; return c.shadowBlur })(C(1, 1))
=> 3
(c => { c.shadowBlur = -1; return c.shadowBlur })(C(1, 1))
=> 0
(c => { c.shadowBlur = 2.5; return c.shadowBlur })(C(1, 1))
=> 2.5
(c => { c.shadowColor = 'red'; return c.shadowColor })(C(1, 1))
=> rgba(255,0,0,1.00)
(c => { c.shadowColor = 'x'; return c.shadowColor })(C(1, 1))
=> rgba(0,0,0,0.00)
(c => { c.imageSmoothingEnabled = false; return c.imageSmoothingEnabled })(C(1, 1))
=> false
(c => { c.imageSmoothingEnabled = 0; return c.imageSmoothingEnabled })(C(1, 1))
=> false
(c => { c.imageSmoothingQuality = 'low'; return c.imageSmoothingQuality })(C(1, 1))
=> low
(c => { c.imageSmoothingQuality = 'x'; return c.imageSmoothingQuality })(C(1, 1))
=> medium
(c => { c.antialias = 'none'; return c.antialias })(C(1, 1))
=> none
(c => { c.antialias = 'x'; return c.antialias })(C(1, 1))
=> x
(c => { c.antialias = 'gray'; return c.antialias })(C(1, 1))
=> gray
(c => { c.antialias = 'subpixel'; return c.antialias })(C(1, 1))
=> subpixel
(c => { c.quality = 'fast'; return c.quality })(C(1, 1))
=> fast
(c => { c.quality = 'x'; return c.quality })(C(1, 1))
=> x
(c => { c.quality = 'best'; return c.quality })(C(1, 1))
=> best
(c => { c.quality = 'nearest'; return c.quality })(C(1, 1))
=> nearest
(c => { c.patternQuality = 'fast'; return c.patternQuality })(C(1, 1))
=> fast
(c => { c.patternQuality = 'x'; return c.patternQuality })(C(1, 1))
=> x
(c => { c.textDrawingMode = 'glyph'; return c.textDrawingMode })(C(1, 1))
=> glyph
(c => { c.textDrawingMode = 'x'; return c.textDrawingMode })(C(1, 1))
=> x
(c => { c.direction = 'rtl'; return c.direction })(C(1, 1))
=> rtl
(c => { c.direction = 'x'; return c.direction })(C(1, 1))
=> x
(c => { c.lang = 'en'; return c.lang })(C(1, 1))
=> en
(c => { c.pixelFormat = 'A8'; return c.pixelFormat })(C(1, 1))
=> A8
(c => { c.font = '20px Arial'; return c.font })(C(1, 1))
=> 20px Arial
(c => { c.font = 'bold 12px serif'; return c.font })(C(1, 1))
=> bold 12px serif
(c => { c.font = 'x'; return c.font })(C(1, 1))
=> x
(c => { c.font = 'italic 700 14pt "Times New Roman", serif'; return c.font })(C(1, 1))
=> italic 700 14pt "Times New Roman", serif
(c => { c.setLineDash([1, 2, 3]); var a = c.getLineDash(); c.setLineDash([5, -1]); var b = c.getLineDash(); c.setLineDash([]); return [a, b, c.getLineDash()] })(C(1, 1))
=> THROW RangeError: Failed to execute 'setLineDash': The provided float value is negative.
C(1, 1).setLineDash(5)
=> THROW TypeError: Failed to execute 'setLineDash': 1 argument required.
C(1, 1).fillRect()
=> undefined
C(1, 1).fillRect(0, 0, 1)
=> undefined
C(1, 1).fillRect('a', 0, 1, 1)
=> undefined
D(2, 1, c => c.fillRect('1', 0, 1, 1))
=> 00000000 000000ff
D(3, 3, c => c.fillRect(2, 2, -1, -1))
=> 00000000 00000000 00000000 | 00000000 000000ff 00000000 | 00000000 00000000 00000000
C(1, 1).arc(0, 0, -1, 0, 1)
=> undefined
C(1, 1).arc(0, 0)
=> undefined
C(1, 1).moveTo()
=> undefined
C(1, 1).moveTo(NaN, 0)
=> undefined
C(1, 1).drawImage()
=> THROW TypeError: Invalid arguments
C(1, 1).drawImage(5, 0, 0)
=> THROW TypeMismatchError: Image or Canvas expected [17]
C(1, 1).drawImage(createCanvas(1, 1))
=> THROW TypeError: Invalid arguments
C(1, 1).getImageData('a')
=> THROW IndexSizeError: The source width is 0 [1]
C(1, 1).createPattern()
=> THROW TypeError: Image or Canvas required
C(1, 1).createPattern(5, 'repeat')
=> THROW TypeError: Image or Canvas required
C(1, 1).createLinearGradient()
=> {}
C(1, 1).createLinearGradient(0, 0, 1)
=> {}
C(1, 1).createRadialGradient(0, 0, -1, 0, 0, 1)
=> THROW RangeError: Radius must be non-negative
C(1, 1).createLinearGradient(0, 0, 1, 0).addColorStop(2, 'red')
=> undefined
C(1, 1).createLinearGradient(0, 0, 1, 0).addColorStop(0, 'nonsense')
=> THROW TypeError: parse color failed
C(1, 1).createLinearGradient(0, 0, 1, 0).addColorStop()
=> THROW TypeError: offset required
new CanvasRenderingContext2D()
=> THROW TypeError: Illegal constructor
new CanvasGradient()
=> THROW TypeError: Illegal constructor
new CanvasPattern()
=> THROW TypeError: Illegal constructor
new Path2D()
=> {}
C(1, 1).restore()
=> undefined
(c => [c.save(), c.restore(), c.beginPath(), c.moveTo(0, 0), c.fill(), c.stroke(), c.clip(), c.scale(1, 1), c.setTransform(1, 0, 0, 1, 0, 0), c.fillRect(0, 0, 1, 1)].map(String))(C(1, 1))
=> ["undefined","undefined","undefined","undefined","undefined","undefined","undefined","undefined","undefined","undefined"]
(c => { c.scale(0, 0); c.fillRect(0, 0, 1, 1); return P(c) })(C(1, 1))
=> 00000000
(c => { c.rect(0, 0, 2, 2); return [c.isPointInPath(1, 1), c.isPointInPath(3, 3), c.isPointInPath(2, 2), c.isPointInPath(0, 0), c.isPointInStroke(0, 0), c.isPointInStroke(1, 1)] })(C(4, 4))
=> [true,false,true,true,true,false]
(c => { var o = c.getPixelColor(0, 0); return typeof o + ' ' + S(o) })(C(2, 2, c => { c.fillStyle = '#102030'; c.fillRect(0, 0, 2, 2) }))
=> number 4279246896
C(2, 2).getPixelColor()
=> 0
C(2, 2).getPixelColor(5, 5)
=> 0
C(2, 2).getPixelColor(1, 1)
=> 0
(c => { var r = c.setPixelColor(1, 0, 0xff0000); return S(r) + ' ' + P(c) })(C(2, 2))
=> undefined 00000000 00000000 | 00000000 00000000
(c => { var r = c.setPixelColor(1, 0, 0x80ff0000); return S(r) + ' ' + P(c) })(C(2, 2))
=> undefined 00000000 ff000080 | 00000000 00000000
C(2, 2).setPixelColor()
=> undefined
(c => { var r = c.replaceColor(0x102030, 0xff0000); return S(r) + ' ' + P(c) })(C(2, 2, c => { c.fillStyle = '#102030'; c.fillRect(0, 0, 1, 2) }))
=> {} ff0000ff 00000000 | ff0000ff 00000000
(c => { var r = c.replaceColor(0x102030, 0xff0000, 100); return S(r) + ' ' + P(c) })(C(2, 2, c => { c.fillStyle = '#122030'; c.fillRect(0, 0, 1, 2) }))
=> {} 122030ff 00000000 | 122030ff 00000000
C(2, 2).replaceColor()
=> {}
(c => { var r = c.binarize('ffffff-101010'); return S(r) + ' ' + (r instanceof CanvasRenderingContext2D) + ' ' + (r === c) + ' ' + P(c) })(C(2, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1) }))
=> {} false false ffffffff 000000ff
(c => { var r = c.binarize([[0xffffff, 0x101010]]); return S(r) + ' ' + (r === c) + ' ' + P(c) })(C(2, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1) }))
=> {} false ffffffff 000000ff
C(2, 1).binarize()
=> {}
(c => S(c.toMatrix()))(C(3, 2, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1) }))
=> {}
(c => S(c.findColor([[0, 0, 0xffffff]])))(C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }))
=> {}
(c => S(c.findColor([[0, 0, 0xffffff]], 90)))(C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }))
=> {}
(c => S(c.findColor([[0, 0, 0xff1234]], 90)))(C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4) }))
=> {}
C(2, 2).findColor()
=> {}
(c => S(c.find_color([[0, 0, 0xffffff]], 90)))(C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }))
=> {}
(c => S(c.matchColors([[2, 1, 0xffffff], [0, 0, 0]], 90)))(C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }))
=> {}
(c => S(c.is_color(2, 1, 0xffffff, 90)))(C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }))
=> {}
(c => S(c.is_colors([[2, 1, 0xffffff], [0, 0, 0]], 90)))(C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }))
=> {}
C(2, 2).matchColors()
=> {}
S(C(3, 2).size())
=> [3,2]
(c => { var r = c.copy(); return (r === c) + ' ' + (r && r.constructor.name) + ' ' + (r.getImageData ? P(r) : S(r)) })(C(2, 2, c => c.fillRect(0, 0, 1, 1)))
=> false Promise {}
(c => { var r = c.crop(1, 0, 2, 1); return (r === c) + ' ' + (r && r.constructor.name) + ' ' + (r.getImageData ? P(r) : S(r)) + ' / ' + P(c) })(C(3, 3, c => c.fillRect(1, 1, 1, 1)))
=> false Promise {} / 00000000 00000000 00000000 | 00000000 000000ff 00000000 | 00000000 00000000 00000000
C(3, 3).crop()
=> {}
(c => { var r = c.turn_left(); return (r === c) + ' ' + S(r) + ' ' + c.canvas.width + ' ' + P(c) })(C(3, 2, c => c.fillRect(0, 0, 1, 1)))
=> false {} 2 00000000 00000000 | 00000000 00000000 | 000000ff 00000000
(c => { var r = c.turn_right(); return (r === c) + ' ' + c.canvas.width + ' ' + P(c) })(C(3, 2, c => c.fillRect(0, 0, 1, 1)))
=> false 2 00000000 000000ff | 00000000 00000000 | 00000000 00000000
(c => { var r = c.turn_upsidedown(); return (r === c) + ' ' + P(c) })(C(3, 2, c => c.fillRect(0, 0, 1, 1)))
=> false 00000000 00000000 00000000 | 00000000 00000000 000000ff
(c => { var r = c.resize(4, 4); return (r === c) + ' ' + (r && r.constructor.name) + ' ' + c.canvas.width + ' ' + P(c) })(C(2, 2, c => c.fillRect(0, 0, 1, 1)))
=> false Promise 2 000000ff 00000000 | 00000000 00000000
(c => { var r = c.resize_copy(4, 4); return (r === c) + ' ' + (r && r.constructor.name) + ' ' + c.canvas.width + ' ' + P(r) })(C(2, 2, c => c.fillRect(0, 0, 1, 1)))
=> THROW TypeError: undefined is not an object (evaluating 'c.canvas.width')
C(2, 2).find_image()
=> {}
C(2, 2).ocr_text()
=> {}
(p => String(p) + ' ' + (p && p.constructor && p.constructor.name))(C(2, 2).appleOCR())
=> [object Promise] Promise
(c => S(c.qrDecode()))(C(8, 8))
=> {}
(c => S(c.scanCode()))(C(8, 8))
=> {}
C(2, 2).cv_resize()
=> {}
(c => { var r = c.cv_resize(1, 1); return (r === c) + ' ' + (r && r.constructor.name) + ' ' + P(c) })(C(2, 2, c => c.fillRect(0, 0, 1, 1)))
=> false Promise 000000ff 00000000 | 00000000 00000000
(c => { var r = c.cv_binarize(128); return (r === c) + ' ' + (r && r.constructor.name) + ' ' + P(c) })(C(2, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1) }))
=> false Promise ffffffff 00000000
(c => { var b = c.toBuffer('raw'); return b.toString('hex') })(C(2, 1, c => { c.fillStyle = 'rgba(200,100,50,0.5)'; c.fillRect(0, 0, 1, 1) }).canvas)
=> 1932648000000000
(p => String(p))(createCanvas(2, 2).toBuffer((e, b) => { globalThis.zz = [e, b && b.length] }))
=> undefined
(c => { var r = c.dispose(); return S(r) + S([c.width, c.height]) })(createCanvas(2, 1))
=> undefined[0,0]
~ loadImage('/nonexistent.png')
=> THROW Error: Failed to load image: /nonexistent.png
~ loadImage(5)
=> THROW Error: Invalid image source
(i => { var o = []; i.onerror = e => o.push(String(e)); i.src = Buffer.from('zz'); return [i.width, i.complete, o] })(new Image())
=> [0,false,[]]
~ image.load_data(Buffer.from('zz'))
=> THROW Error: Failed to load image
registerFont()
=> THROW TypeError: Invalid font path
S(deregisterAllFonts())
=> undefined
D(2, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 1, 1) })
=> c76432b3 755185d1
D(2, 1, c => { c.fillStyle = 'rgb(200,100,50)'; c.fillRect(0, 0, 2, 1); c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 1, 1) })
=> c86432ff 845476ff
D(2, 1, c => { c.fillStyle = 'rgba(201,103,57,0.61)'; c.fillRect(0, 0, 2, 1); c.fillStyle = 'rgba(31,67,223,0.43)'; c.fillRect(1, 0, 1, 1) })
=> c967399c 6a5294c6
D(2, 1, c => { c.fillStyle = 'rgb(200,100,50)'; c.fillRect(0, 0, 2, 1); c.fillStyle = '#1e3cdc'; c.fillRect(0.5, 0, 1, 1) })
=> 735086ff 735086ff
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'copy'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 1e3cdc66 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'source-in'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 203cdc48 00000000
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'source-out'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 2142de1f 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'source-atop'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 835375b3 00000000
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'destination-over'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 ae5e4ad1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'destination-in'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 c6633248 00000000
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'destination-out'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 c663326c 00000000
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'destination-atop'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 94586466 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'xor'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 a25b5789 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'lighter'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 985e7bff 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'multiply'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 734348d1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'screen'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 b16a86d1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'overlay'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 a04c57d1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'darken'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 75514ad1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'lighten'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 ae5e85d1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'color-dodge'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 b868b6d1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'color-burn'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 20003fd1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'hard-light'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 7a4c7ed1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'soft-light'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 a35354d1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'difference'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 a54974d1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'exclusion'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 a86278d1 1e3cdc66
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'color'; c.fillStyle = 'rgba(30,60,220,0.4)'; c.fillRect(1, 0, 2, 1) })
=> c76432b3 89628fd2 1e3cdc66
D(2, 1, c => { c.fillStyle = 'rgb(200,100,50)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'multiply'; c.fillStyle = 'rgb(30,60,220)'; c.fillRect(1, 0, 1, 1) })
=> c86432ff 17172bff
D(2, 1, c => { c.fillStyle = 'rgb(200,100,50)'; c.fillRect(0, 0, 2, 1); c.globalCompositeOperation = 'copy'; c.fillStyle = 'rgb(30,60,220)'; c.fillRect(1.5, 0, 0.5, 1) })
=> c86432ff 735086ff
D(8, 1, c => { var g = c.createLinearGradient(0, 0, 8, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 8, 1) })
=> 0a0a0aff 2e2e2eff 525252ff 767676ff 898989ff adadadff d2d2d2ff f6f6f6ff
D(8, 1, c => { var g = c.createLinearGradient(2, 0, 6, 0); g.addColorStop(0, 'red'); g.addColorStop(1, 'blue'); c.fillStyle = g; c.fillRect(0, 0, 8, 1) })
=> ff0000ff ff0000ff e3001bff 9b0064ff 64009bff 1c00e4ff 0000ffff 0000ffff
D(8, 1, c => { var g = c.createLinearGradient(0, 0, 8, 0); g.addColorStop(0, 'red'); g.addColorStop(1, 'rgba(0,0,255,0)'); c.fillStyle = g; c.fillRect(0, 0, 8, 1) })
=> f70009f6 d1002ed2 ac0051ad 88007789 77008876 5400ae52 2c00d32e 1a00e60a
D(4, 4, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 1, 1, 1) }).canvas, 'repeat'); c.fillRect(0, 0, 4, 4) })
=> 00000000 0000ffff 00000000 0000ffff | ff0000ff 00000000 ff0000ff 00000000 | 00000000 0000ffff 00000000 0000ffff | ff0000ff 00000000 ff0000ff 00000000
D(4, 4, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 1, 1, 1) }).canvas, 'no-repeat'); c.fillRect(0, 0, 4, 4) })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 0000ffff 00000000 00000000 | ff0000ff 00000000 00000000 00000000
D(4, 4, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 1, 1, 1) }).canvas, 'repeat-x'); c.fillRect(0, 0, 4, 4) })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 0000ffff 00000000 0000ffff | ff0000ff 00000000 ff0000ff 00000000
D(3, 2, c => c.drawImage(C(2, 2, p => { p.fillStyle = '#c86432'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'rgba(0,0,255,0.5)'; p.fillRect(1, 1, 1, 1) }).canvas, 1, 0))
=> 00000000 c86432ff 00000000 | 00000000 00000000 0000ff80
D(4, 4, c => c.drawImage(C(2, 2, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 2, 2); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1) }).canvas, 0, 0, 4, 4))
=> 000000ff 202020ff dfdfdfff ffffffff | 202020ff 3b3b3bff e3e3e3ff ffffffff | dfdfdfff e3e3e3ff fbfbfbff ffffffff | ffffffff ffffffff ffffffff ffffffff
D(4, 4, c => { c.imageSmoothingEnabled = false; c.drawImage(C(2, 2, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 2, 2); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1) }).canvas, 0, 0, 4, 4) })
=> 000000ff 000000ff ffffffff ffffffff | 000000ff 000000ff ffffffff ffffffff | ffffffff ffffffff ffffffff ffffffff | ffffffff ffffffff ffffffff ffffffff
D(8, 1, c => c.drawImage(C(2, 1, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 2, 1); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1) }).canvas, 0, 0, 8, 1))
=> 000000ff 000000ff 101010ff 404040ff bfbfbfff efefefff ffffffff ffffffff
D(2, 2, c => c.drawImage(C(4, 4, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 4, 4); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1); p.fillRect(3, 0, 1, 4) }).canvas, 0, 0, 2, 2))
=> c0c0c0ff 808080ff | ffffffff 808080ff
D(4, 4, c => c.drawImage(C(4, 4, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 2, 2); p.fillStyle = 'blue'; p.fillRect(2, 2, 2, 2) }).canvas, 1, 1, 2, 2, 0, 0, 2, 2))
=> ff0000ff 00000000 00000000 00000000 | 00000000 0000ffff 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => c.drawImage(C(2, 2, p => p.fillRect(0, 0, 2, 2)).canvas, 0.5, 0.5))
=> 0000003f 0000007f 0000003f 00000000 | 0000007f 000000ff 0000007f 00000000 | 0000003f 0000007f 0000003f 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.translate(4, 0); c.rotate(Math.PI / 2); c.drawImage(C(3, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(2, 1, 1, 1) }).canvas, 0, 0) })
=> 00000000 00000000 00000000 ff0000ff | 00000000 00000000 00000000 00000000 | 00000000 00000000 0000ffff 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.globalAlpha = 0.5; c.drawImage(C(2, 2, p => { p.fillStyle = '#c86432'; p.fillRect(0, 0, 2, 2) }).canvas, 0, 0) })
=> c9663480 c9663480 00000000 00000000 | c9663480 c9663480 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000
D(2, 2, c => c.drawImage(C(2, 2, p => p.fillRect(0, 0, 1, 1)), 0, 0))
=> 000000ff 00000000 | 00000000 00000000
D(4, 4, c => { c.beginPath(); c.rect(1, 1, 2, 2); c.clip(); c.fillRect(0, 0, 4, 4) })
=> 00000000 00000000 00000000 00000000 | 00000000 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.beginPath(); c.rect(0.5, 0.5, 2, 2); c.clip(); c.fillRect(0, 0, 4, 4) })
=> 0000003f 0000007f 0000003f 00000000 | 0000007f 000000ff 0000007f 00000000 | 0000003f 0000007f 0000003f 00000000 | 00000000 00000000 00000000 00000000
D(6, 6, c => { c.shadowColor = 'red'; c.shadowOffsetX = 2; c.shadowOffsetY = 1; c.fillRect(1, 1, 2, 2) })
=> 00000000 00000000 00000000 ff0000ff ff0000ff 00000000 | 00000000 000000ff 000000ff ff0000ff ff0000ff 00000000 | 00000000 000000ff 000000ff 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000
D(9, 9, c => { c.scale(2, 2); c.shadowColor = 'black'; c.shadowOffsetX = 2; c.fillRect(0, 0, 1, 1) })
=> 000000ff 000000ff 000000ff 000000ff 00000000 00000000 00000000 00000000 00000000 | 000000ff 000000ff 000000ff 000000ff 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(3, 3, c => { c.translate(1, 1); c.fillRect(0, 0, 1, 1); c.setTransform(1, 0, 0, 1, 0, 0); c.fillRect(0, 0, 1, 1) })
=> 000000ff 00000000 00000000 | 00000000 000000ff 00000000 | 00000000 00000000 00000000
D(4, 4, c => { c.translate(2, 0); c.rotate(Math.PI / 4); c.fillRect(0, 0, 2, 2) })
=> 00000000 00000080 00000080 00000000 | 0000002b 000000fc 000000fc 0000002b | 00000000 00000057 00000057 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { var p = new Path2D(); p.rect(1, 1, 2, 2); c.fill(p) })
=> 00000000 00000000 00000000 00000000 | 00000000 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { var p = new Path2D(); p.rect(0, 0, 1, 1); var q = new Path2D(p); q.rect(2, 2, 1, 1); c.fill(q) })
=> 000000ff 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 000000ff 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { var p = new Path2D(); p.rect(0, 0, 1, 1); var q = new Path2D(); q.addPath(p, { a: 1, b: 0, c: 0, d: 1, e: 2, f: 1 }); c.fill(q) })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 000000ff 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { var p = new Path2D(); p.rect(1, 1, 2, 2); c.clip(p); c.fillRect(0, 0, 4, 4) })
=> 00000000 00000000 00000000 00000000 | 00000000 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.beginPath(); c.rect(1, 1, 2, 2); c.scale(2, 2); c.fill() })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 000000ff 000000ff | 00000000 00000000 000000ff 000000ff
D(8, 8, c => { c.scale(2, 1); c.beginPath(); c.moveTo(2, 0); c.lineTo(2, 8); c.stroke() })
=> 00000000 00000000 00000000 000000ff 000000ff 00000000 00000000 00000000 | 00000000 00000000 00000000 000000ff 000000ff 00000000 00000000 00000000 | 00000000 00000000 00000000 000000ff 000000ff 00000000 00000000 00000000 | 00000000 00000000 00000000 000000ff 000000ff 00000000 00000000 00000000 | 00000000 00000000 00000000 000000ff 000000ff 00000000 00000000 00000000 | 00000000 00000000 00000000 000000ff 000000ff 00000000 00000000 00000000 | 00000000 00000000 00000000 000000ff 000000ff 00000000 00000000 00000000 | 00000000 00000000 00000000 000000ff 000000ff 00000000 00000000 00000000
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.7)'; c.fillRect(0, 0, 3, 1); c.fillStyle = 'rgba(0,0,0,0)'; c.fillRect(0, 0, 1, 1); c.clearRect(1.5, 0, 1, 1) })
=> c76432b3 c966335a c966335a
D(6, 6, c => { c.arc(3, 3, 2.5, 0, Math.PI * 2); c.fill() })
=> 00000000 0000000f 0000006c 0000006c 0000000f 00000000 | 0000000f 000000dd 000000ff 000000ff 000000dd 0000000f | 0000006c 000000ff 000000ff 000000ff 000000ff 0000006c | 0000006c 000000ff 000000ff 000000ff 000000ff 0000006c | 0000000f 000000dd 000000ff 000000ff 000000dd 0000000f | 00000000 0000000f 0000006c 0000006c 0000000f 00000000
D(4, 4, c => { c.arc(0, 0, 2.8, 0, Math.PI / 2); c.lineTo(0, 0); c.fill() })
=> 000000ff 000000ff 000000ba 00000000 | 000000ff 000000ff 0000004d 00000000 | 000000ba 0000004d 00000000 00000000 | 00000000 00000000 00000000 00000000
D(3, 3, c => { c.arc(1.5, 1.5, 1, 0, Math.PI * 2); c.fill() })
=> 00000012 00000071 00000012 | 00000071 000000ff 00000071 | 00000012 00000071 00000012
D(8, 8, c => { c.arc(0, 0, 7, 0, Math.PI / 2); c.lineTo(0, 0); c.fill() })
=> 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 000000f3 00000000 | 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 000000cf 00000000 | 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000082 00000000 | 000000ff 000000ff 000000ff 000000ff 000000ff 000000f1 00000015 00000000 | 000000ff 000000ff 000000ff 000000ff 000000fe 00000053 00000000 00000000 | 000000ff 000000ff 000000ff 000000f1 00000053 00000000 00000000 00000000 | 000000f3 000000cf 00000082 00000015 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(16, 1, c => { c.arc(0, 0, 14, 0, Math.PI / 2); c.lineTo(0, 0); c.fill() })
=> 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 000000f9 00000000 00000000
D(4, 4, c => { c.fillStyle = 'rgb(200,100,50)'; c.moveTo(0.3, 0.2); c.lineTo(3.7, 1.1); c.lineTo(1.4, 3.6); c.fill() })
=> c7633064 c764327b c7612e37 aa550003 | c6612f47 c86432ff c86431fd c6622f51 | 99330005 c76431ee c7643169 00000000 | 00000000 c5623139 00000000 00000000
D(4, 4, c => { c.fillStyle = 'rgba(200,100,50,0.6)'; c.moveTo(0.3, 0.2); c.lineTo(3.7, 1.1); c.lineTo(1.4, 3.6); c.fill() })
=> cc66333c c864344a c9643621 ff808002 | ca65352b c8643299 c9653298 cb683431 | ffaa5503 c864328f ca65353f 00000000 | 00000000 c5663323 00000000 00000000
D(4, 4, c => { c.fillStyle = 'rgb(90,180,240)'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'rgb(200,100,50)'; c.moveTo(0.3, 0.2); c.lineTo(3.7, 1.1); c.lineTo(1.4, 3.6); c.fill() })
=> 8594a5ff 8f8d94ff 71a2c7ff 5bb3edff | 789dbbff c86432ff c76433ff 7c9ab3ff | 5cb2ecff c0693eff 8793a1ff 5ab4f0ff | 5ab4f0ff 72a2c5ff 5ab4f0ff 5ab4f0ff
D(6, 4, c => { c.moveTo(1, 1.25); c.lineTo(5, 1.25); c.stroke() })
=> 00000000 0000003f 0000003f 0000003f 0000003f 00000000 | 00000000 000000bf 000000bf 000000bf 000000bf 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000
D(6, 4, c => { c.moveTo(1.25, 1.5); c.lineTo(4.5, 1.5); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 000000bf 000000ff 000000ff 0000007f 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000
D(6, 4, c => { c.lineWidth = 0.5; c.moveTo(1, 1.5); c.lineTo(5, 1.5); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 0000007f 0000007f 0000007f 0000007f 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000
D(6, 4, c => { c.lineWidth = 1.5; c.moveTo(1, 1.5); c.lineTo(5, 1.5); c.stroke() })
=> 00000000 0000003f 0000003f 0000003f 0000003f 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 0000003f 0000003f 0000003f 0000003f 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000
D(6, 4, c => { c.lineWidth = 2; c.moveTo(0, 0); c.lineTo(6, 3); c.stroke() })
=> 000000ff 000000ff 000000da 0000005e 00000003 00000000 | 0000005e 000000da 000000ff 000000ff 000000da 0000005e | 00000000 00000003 0000005e 000000da 000000ff 000000ff | 00000000 00000000 00000000 00000003 0000005e 0000009e
D(3, 1, c => { c.fillStyle = 'rgba(200,100,50,0.6)'; c.fillRect(0.3, 0, 2.2, 1) })
=> c864326b c8643299 c763324d
D(4, 4, c => { c.fillStyle = 'rgb(90,180,240)'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'rgba(200,100,50,0.6)'; c.moveTo(0.3, 0.2); c.lineTo(3.7, 1.1); c.lineTo(1.4, 3.6); c.fill() })
=> 74a1c3ff 799cb9ff 68a9d7ff 5bb3efff | 6ca6d0ff 9c847eff 9c847eff 6fa5cbff | 5bb3eeff 978785ff 75a0c1ff 5ab4f0ff | 5ab4f0ff 68a9d6ff 5ab4f0ff 5ab4f0ff
D(4, 4, c => { c.fillStyle = 'rgba(90,180,240,0.7)'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'rgba(200,100,50,0.6)'; c.moveTo(0.3, 0.2); c.lineTo(3.7, 1.1); c.lineTo(1.4, 3.6); c.fill() })
=> 7d9cb6c4 8196aac9 6da5d0bc 5bb3eeb3 | 73a2c6bf a57d6ee0 a57d6ee0 76a0c0c1 | 5db3eeb3 a08075dd 7e9ab4c5 5ab3efb3 | 5ab3efb3 6da5ccbd 5ab3efb3 5ab3efb3
D(4, 4, c => { c.fillStyle = 'rgba(90,180,240,0.7)'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'rgb(200,100,50)'; c.moveTo(0.3, 0.2); c.lineTo(3.7, 1.1); c.lineTo(1.4, 3.6); c.fill() })
=> 8e8d94d0 998684d7 789dbac3 5bb2ecb3 | 8196acc8 c86432ff c76432fe 8593a3cb | 5cb1eab4 c3673af9 918c91d2 5ab3efb3 | 5ab3efb3 7a9db8c3 5ab3efb3 5ab3efb3
D(4, 5, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 1, 1, 1) }).canvas, 'no-repeat'); c.fillRect(0, 0, 4, 5) })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 0000ffff 00000000 00000000 | ff0000ff 00000000 00000000 00000000
D(4, 4, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 1, 1, 1) }).canvas, 'no-repeat'); c.translate(1, -1); c.fillRect(-1, 1, 4, 4) })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 0000ffff 00000000 00000000 | ff0000ff 00000000 00000000 00000000
D(4, 4, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 1, 1, 1) }).canvas, 'no-repeat'); c.scale(2, 2); c.fillRect(0, 0, 4, 4) })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 0000ffff 00000000 00000000 | ff0000ff 00000000 00000000 00000000
D(4, 4, c => { var q = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 1, 1, 1) }).canvas, 'no-repeat'); q.setTransform({ a: 1, b: 0, c: 0, d: 1, e: 1, f: 1 }); c.fillStyle = q; c.fillRect(0, 0, 4, 4) })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 0000ffff 00000000 | 00000000 ff0000ff 00000000 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 1, 1, 1) }).canvas, 'repeat-y'); c.fillRect(0, 0, 4, 4) })
=> 00000000 0000ffff 00000000 00000000 | ff0000ff 00000000 00000000 00000000 | 00000000 0000ffff 00000000 00000000 | ff0000ff 00000000 00000000 00000000
D(8, 1, c => { var g = c.createLinearGradient(0, 0, 4, 0); g.addColorStop(0, 'red'); g.addColorStop(1, 'blue'); c.translate(2, 0); c.fillStyle = g; c.fillRect(-2, 0, 8, 1) })
=> ff0000ff ff0000ff e3001bff 9b0064ff 64009bff 1c00e4ff 0000ffff 0000ffff
D(2, 1, c => { c.fillStyle = c.createLinearGradient(0, 0, 2, 0); c.fillRect(0, 0, 2, 1) })
=> 00000000 00000000
D(2, 1, c => { var g = c.createLinearGradient(0, 0, 2, 0); g.addColorStop(0, 'red'); c.fillStyle = g; c.fillRect(0, 0, 2, 1) })
=> ff0000ff ff0000ff
D(6, 6, c => { var g = c.createLinearGradient(0, 0, 6, 0); g.addColorStop(0, 'red'); g.addColorStop(1, 'blue'); c.strokeStyle = g; c.lineWidth = 2; c.strokeRect(1, 1, 4, 4) })
=> e4001cff bf0040ff 9a0064ff 64009bff 4000bfff 1c00e4ff | e4001bff bf0040ff 9b0064ff 65009bff 4000c0ff 1b00e3ff | e3001bff c00040ff 00000000 00000000 3f00bfff 1c00e4ff | e4001bff bf0040ff 00000000 00000000 4000bfff 1b00e3ff | e4001bff bf003fff 9b0064ff 64009bff 3f00bfff 1b00e4ff | e3001bff c00040ff 9a0064ff 64009bff 4000c0ff 1b00e3ff
D(4, 4, c => { c.globalCompositeOperation = 'copy'; c.fillStyle = 'red'; c.fillRect(0, 0, 1, 1); c.fillStyle = 'blue'; c.fillRect(1, 1, 2, 2) })
=> ff0000ff 00000000 00000000 00000000 | 00000000 0000ffff 0000ffff 00000000 | 00000000 0000ffff 0000ffff 00000000 | 00000000 00000000 00000000 00000000
D(4, 1, c => { c.fillRect(0, 0, 4, 1); c.globalCompositeOperation = 'source-in'; c.drawImage(C(2, 1, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1) }).canvas, 1, 0) })
=> 000000ff ff0000ff 00000000 000000ff
D(4, 4, c => { c.imageSmoothingQuality = 'high'; c.drawImage(C(2, 2, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 2, 2); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1) }).canvas, 0, 0, 4, 4) })
=> 000000ff 202020ff dfdfdfff ffffffff | 202020ff 3b3b3bff e3e3e3ff ffffffff | dfdfdfff e3e3e3ff fbfbfbff ffffffff | ffffffff ffffffff ffffffff ffffffff
D(4, 4, c => { c.imageSmoothingQuality = 'low'; c.drawImage(C(2, 2, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 2, 2); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1) }).canvas, 0, 0, 4, 4) })
=> 000000ff 202020ff dfdfdfff ffffffff | 202020ff 3b3b3bff e3e3e3ff ffffffff | dfdfdfff e3e3e3ff fbfbfbff ffffffff | ffffffff ffffffff ffffffff ffffffff
D(12, 1, c => c.drawImage(C(3, 1, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 3, 1); p.fillStyle = 'black'; p.fillRect(1, 0, 1, 1) }).canvas, 0, 0, 12, 1))
=> ffffffff ffffffff efefefff bfbfbfff 404040ff 101010ff 101010ff 404040ff bfbfbfff efefefff ffffffff ffffffff
D(3, 1, c => c.drawImage(C(2, 1, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 2, 1); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1) }).canvas, 0, 0, 3, 1))
=> 000000ff 808080ff ffffffff
D(3, 1, c => c.drawImage(C(7, 1, p => { for (var i = 0; i < 7; i++) { p.fillStyle = 'rgb(' + i * 40 + ',0,0)'; p.fillRect(i, 0, 1, 1) } }).canvas, 0, 0, 3, 1))
=> 1d0000ff 780000ff d30000ff
D(5, 1, c => c.drawImage(C(6, 1, p => { for (var i = 0; i < 6; i++) { p.fillStyle = 'rgb(' + (i % 2) * 200 + ',0,0)'; p.fillRect(i, 0, 1, 1) } }).canvas, 0, 0, 5, 1))
=> 210000ff 850000ff 640000ff 430000ff a70000ff
D(3, 3, c => c.drawImage(createCanvas(1, 1), 0, 0, 0, 0))
=> 00000000 00000000 00000000 | 00000000 00000000 00000000 | 00000000 00000000 00000000
D(3, 1, c => { c.scale(-1, 1); c.drawImage(C(2, 1, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 0, 1, 1) }).canvas, -3, 0) })
=> 00000000 0000ffff ff0000ff
D(4, 1, c => { var d = c.createImageData(1, 1); d.data.set([255, 0, 0, 255]); c.drawImage(d, 1, 0) })
=> THROW TypeMismatchError: Image or Canvas expected [17]
(c => { var g = c.createLinearGradient(0, 0, 64, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 64, 1); var d = c.getImageData(0, 0, 64, 1).data, o = []; for (var i = 0; i < 64; i++) o.push(d[i * 4]); return o.join(' ') })(C(64, 1))
=> 2 5 11 15 18 22 25 32 34 38 41 48 51 53 57 61 67 71 73 77 80 87 90 94 96 103 106 110 113 116 123 126 130 133 139 142 145 149 152 159 162 165 168 175 178 181 185 188 195 198 201 204 208 214 218 221 224 231 233 237 241 243 250 254
(c => { var g = c.createLinearGradient(0, 0, 256, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 256, 1); var d = c.getImageData(0, 0, 256, 1).data, o = []; for (var i = 0; i < 256; i++) o.push(d[i * 4]); return o.join(' ') })(C(256, 1))
=> 1 2 2 3 4 5 6 8 8 10 11 12 13 13 15 16 17 18 18 19 20 22 22 24 24 25 26 28 29 29 31 32 33 34 34 36 36 38 38 40 40 41 42 43 44 44 47 48 49 50 50 52 52 54 54 56 56 57 58 59 60 60 62 63 65 66 66 68 68 70 70 72 72 73 74 75 76 77 78 79 80 81 82 84 84 86 87 88 88 89 90 91 92 93 94 95 96 97 97 99 100 102 103 104 104 105 106 107 108 109 110 111 112 113 113 115 116 117 118 120 120 122 122 123 124 125 126 127 128 129 129 131 132 133 134 135 135 138 138 139 141 141 142 143 144 145 145 147 148 149 150 151 152 153 153 155 157 157 158 159 161 161 162 163 164 165 166 167 168 169 169 171 172 172 174 176 177 177 178 179 180 181 182 183 184 185 185 187 188 188 189 191 193 193 194 195 196 197 198 199 200 201 201 203 204 204 205 207 208 208 210 211 212 213 214 215 216 217 217 219 220 220 222 223 224 225 225 226 227 229 230 231 232 233 233 235 236 236 238 239 240 241 241 242 243 244 245 247 248 249 249 251 252 252 254 255
(c => { var g = c.createLinearGradient(0, 0, 16, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 16, 1); var d = c.getImageData(0, 0, 16, 1).data, o = []; for (var i = 0; i < 16; i++) o.push(d[i * 4]); return o.join(' ') })(C(16, 1))
=> 5 21 38 55 72 90 106 124 132 149 165 183 200 216 234 251
(c => { var g = c.createLinearGradient(0, 0, 32, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 32, 1); var d = c.getImageData(0, 0, 32, 1).data, o = []; for (var i = 0; i < 32; i++) o.push(d[i * 4]); return o.join(' ') })(C(32, 1))
=> 3 14 19 31 36 42 53 59 69 75 86 92 97 108 114 125 131 142 146 158 163 169 180 186 197 203 213 219 225 235 241 253
(c => { c.drawImage(C(2, 1, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 2, 1); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1) }).canvas, 0, 0, 32, 1); var d = c.getImageData(0, 0, 32, 1).data, o = []; for (var i = 0; i < 32; i++) o.push(d[i * 4]); return o.join(' ') })(C(32, 1))
=> 0 0 0 0 0 0 0 0 0 16 16 32 32 64 64 128 128 191 191 223 223 239 239 255 255 255 255 255 255 255 255 255
(c => { c.drawImage(C(2, 1, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 2, 1); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1) }).canvas, 0, 0, 5, 1); var d = c.getImageData(0, 0, 5, 1).data, o = []; for (var i = 0; i < 5; i++) o.push(d[i * 4]); return o.join(' ') })(C(5, 1))
=> 0 16 128 239 255
(c => { c.drawImage(C(2, 1, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 2, 1); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1) }).canvas, 0, 0, 6, 1); var d = c.getImageData(0, 0, 6, 1).data, o = []; for (var i = 0; i < 6; i++) o.push(d[i * 4]); return o.join(' ') })(C(6, 1))
=> 0 0 64 191 255 255
(c => { c.imageSmoothingQuality = 'low'; c.drawImage(C(2, 1, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 2, 1); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1) }).canvas, 0, 0, 16, 1); var d = c.getImageData(0, 0, 16, 1).data, o = []; for (var i = 0; i < 16; i++) o.push(d[i * 4]); return o.join(' ') })(C(16, 1))
=> 0 0 0 0 16 32 64 128 191 223 239 255 255 255 255 255
(c => { c.imageSmoothingQuality = 'high'; c.drawImage(C(2, 1, p => { p.fillStyle = 'white'; p.fillRect(0, 0, 2, 1); p.fillStyle = 'black'; p.fillRect(0, 0, 1, 1) }).canvas, 0, 0, 16, 1); var d = c.getImageData(0, 0, 16, 1).data, o = []; for (var i = 0; i < 16; i++) o.push(d[i * 4]); return o.join(' ') })(C(16, 1))
=> 0 0 0 0 16 32 64 128 191 223 239 255 255 255 255 255
~ C(2, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1) }).toMatrix()
=> null
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).findColor([[0, 0, 0xffffff]])
=> [2,1]
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).findColor([[0, 0, 0xffffff]], 90)
=> [2,1]
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).findColor([[0, 0, 0xff1234]], 90)
=> null
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).findColor([[0, 0, 0xffffff], [1, 0, 0]], 90, 0, 0, 3, 3)
=> [2,1]
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).findColor([[0, 0, 0xffffff]], { similarity: 90, left: 0, top: 0, right: 3, bottom: 3 })
=> [2,1]
~ C(2, 2).findColor()
=> null
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).find_color([[0, 0, 0xffffff]], 90)
=> [2,1]
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).matchColors([[2, 1, 0xffffff], [0, 0, 0]], 90)
=> true
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).matchColors([[2, 1, 0xff0000], [0, 0, 0]], 90)
=> false
~ C(2, 2).matchColors()
=> false
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).is_color(2, 1, 0xffffff, 90)
=> false
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).is_color(1, 1, 0xffffff, 90)
=> false
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).is_colors([[2, 1, 0xffffff], [0, 0, 0]], 90)
=> true
~ C(2, 2, c => c.fillRect(0, 0, 1, 1)).copy().then(r => [r.constructor.name, P(r)])
=> ["_CanvasRenderingContext2D","000000ff 00000000 | 00000000 00000000"]
~ (c => c.copy().then(r => [r === c]))(C(2, 2))
=> [false]
~ (c => c.crop(1, 0, 2, 1).then(r => [r === c, P(r), P(c)]))(C(3, 3, c => c.fillRect(1, 1, 1, 1)))
=> [false,"00000000 00000000 | 000000ff 00000000","00000000 00000000 00000000 | 00000000 000000ff 00000000 | 00000000 00000000 00000000"]
~ C(3, 3).crop().then(r => P(r))
=> 00000000 00000000 00000000 | 00000000 00000000 00000000 | 00000000 00000000 00000000
~ (c => c.turn_left().then(r => [r === c, S(r)]))(C(3, 2))
=> [true,"{\"fillStyle\":\"rgba(0,0,0,1.00)\",\"strokeStyle\":\"rgba(0,0,0,1.00)\",\"lineWidth\":1,\"globalAlpha\":1,\"lineCap\":\"butt\",\"lineJoin\":\"miter\",\"miterLimit\":10,\"globalCompositeOperation\":\"source-over\",\"textAlign\":\"start\",\"textBaseline\":\"alphabetic\",\"shadowColor\":\"rgba(0,0,0,0.00)\",\"shadowBlur\":0,\"shadowOffsetX\":0,\"shadowOffsetY\":0,\"lineDashOffset\":0,\"imageSmoothingEnabled\":true,\"imageSmoothingQuality\":\"medium\",\"font\":\"10px sans-serif\",\"canvas\":{\"width\":2,\"height\":3,\"type\":\"image\",\"stride\":8}}"]
~ (c => c.turn_right().then(r => [r === c, S(r)]))(C(3, 2))
=> [true,"{\"fillStyle\":\"rgba(0,0,0,1.00)\",\"strokeStyle\":\"rgba(0,0,0,1.00)\",\"lineWidth\":1,\"globalAlpha\":1,\"lineCap\":\"butt\",\"lineJoin\":\"miter\",\"miterLimit\":10,\"globalCompositeOperation\":\"source-over\",\"textAlign\":\"start\",\"textBaseline\":\"alphabetic\",\"shadowColor\":\"rgba(0,0,0,0.00)\",\"shadowBlur\":0,\"shadowOffsetX\":0,\"shadowOffsetY\":0,\"lineDashOffset\":0,\"imageSmoothingEnabled\":true,\"imageSmoothingQuality\":\"medium\",\"font\":\"10px sans-serif\",\"canvas\":{\"width\":2,\"height\":3,\"type\":\"image\",\"stride\":8}}"]
~ (c => c.turn_upsidedown().then(r => [r === c, P(c)]))(C(3, 2, c => c.fillRect(0, 0, 1, 1)))
=> [true,"00000000 00000000 00000000 | 00000000 00000000 000000ff"]
~ (c => c.replaceColor(0x102030, 0xff0000, 90).then(r => [S(r), r === c, P(c)]))(C(2, 1, c => { c.fillStyle = '#122030'; c.fillRect(0, 0, 1, 1) }))
=> ["undefined",false,"122030ff 00000000"]
~ (c => c.binarize('ffffff-101010').then(r => [r === c, S(r), P(c)]))(C(2, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1) }))
=> [false,"undefined","ffffffff 000000ff"]
~ (c => c.binarize().then(() => P(c)))(C(2, 1, c => { c.fillStyle = 'rgb(200,200,200)'; c.fillRect(0, 0, 1, 1); c.fillStyle = 'rgb(60,60,60)'; c.fillRect(1, 0, 1, 1) }))
=> c8c8c8ff 3c3c3cff
~ (c => c.binarize().then(r => [r === c, S(r), P(c)]))(C(2, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1) }))
=> [false,"undefined","ffffffff 00000000"]
~ (c => c.resize(4, 4).then(r => [r === c, S(r), c.canvas.width, P(c)]))(C(2, 2, c => c.fillRect(0, 0, 1, 1)))
=> [true,"{\"fillStyle\":\"rgba(0,0,0,1.00)\",\"strokeStyle\":\"rgba(0,0,0,1.00)\",\"lineWidth\":1,\"globalAlpha\":1,\"lineCap\":\"butt\",\"lineJoin\":\"miter\",\"miterLimit\":10,\"globalCompositeOperation\":\"source-over\",\"textAlign\":\"start\",\"textBaseline\":\"alphabetic\",\"shadowColor\":\"rgba(0,0,0,0.00)\",\"shadowBlur\":0,\"shadowOffsetX\":0,\"shadowOffsetY\":0,\"lineDashOffset\":0,\"imageSmoothingEnabled\":true,\"imageSmoothingQuality\":\"medium\",\"font\":\"10px sans-serif\",\"canvas\":{\"width\":4,\"height\":4,\"type\":\"image\",\"stride\":16}}",4,"000000ff 000000df 00000020 00000000 | 000000df 000000c3 0000001b 00000000 | 00000020 0000001b 00000003 00000000 | 00000000 00000000 00000000 00000000"]
~ (c => c.resize_copy(4, 4).then(r => [r === c, c.canvas.width, P(r)]))(C(2, 2, c => c.fillRect(0, 0, 1, 1)))
=> [false,2,"000000ff 000000df 00000020 00000000 | 000000df 000000c3 0000001b 00000000 | 00000020 0000001b 00000003 00000000 | 00000000 00000000 00000000 00000000"]
~ C(8, 8).qrDecode()
=> null
~ (c => c.cv_resize(1, 1).then(r => [r === c, S(r), c.canvas.width, P(c)]))(C(2, 2, c => c.fillRect(0, 0, 1, 1)))
=> [true,"{\"fillStyle\":\"rgba(0,0,0,1.00)\",\"strokeStyle\":\"rgba(0,0,0,1.00)\",\"lineWidth\":1,\"globalAlpha\":1,\"lineCap\":\"butt\",\"lineJoin\":\"miter\",\"miterLimit\":10,\"globalCompositeOperation\":\"source-over\",\"textAlign\":\"start\",\"textBaseline\":\"alphabetic\",\"shadowColor\":\"rgba(0,0,0,0.00)\",\"shadowBlur\":0,\"shadowOffsetX\":0,\"shadowOffsetY\":0,\"lineDashOffset\":0,\"imageSmoothingEnabled\":true,\"imageSmoothingQuality\":\"medium\",\"font\":\"10px sans-serif\",\"canvas\":{\"width\":1,\"height\":1,\"type\":\"image\",\"stride\":4}}",1,"00000040"]
~ (c => c.cv_resize_copy(1, 1).then(r => [r === c, c.canvas.width, P(r)]))(C(2, 2, c => c.fillRect(0, 0, 1, 1)))
=> THROW TypeError: undefined is not an object (evaluating 'c.canvas.width')
~ (c => c.cv_binarize(128).then(r => [r === c, S(r), P(c)]))(C(2, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1) }))
=> [true,"{\"fillStyle\":\"rgba(255,255,255,1.00)\",\"strokeStyle\":\"rgba(0,0,0,1.00)\",\"lineWidth\":1,\"globalAlpha\":1,\"lineCap\":\"butt\",\"lineJoin\":\"miter\",\"miterLimit\":10,\"globalCompositeOperation\":\"source-over\",\"textAlign\":\"start\",\"textBaseline\":\"alphabetic\",\"shadowColor\":\"rgba(0,0,0,0.00)\",\"shadowBlur\":0,\"shadowOffsetX\":0,\"shadowOffsetY\":0,\"lineDashOffset\":0,\"imageSmoothingEnabled\":true,\"imageSmoothingQuality\":\"medium\",\"font\":\"10px sans-serif\",\"canvas\":{\"width\":2,\"height\":1,\"type\":\"image\",\"stride\":8}}","ffffffff 000000ff"]
~ C(2, 2).find_image()
=> THROW Error: ':find_image' need template image
~ (c => c.find_image(C(1, 1, d => { d.fillStyle = 'white'; d.fillRect(0, 0, 1, 1) })))(C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }))
=> [2,1]
~ (c => c.find_image(C(2, 2, d => { d.fillStyle = 'black'; d.fillRect(0, 0, 2, 2); d.fillStyle = 'white'; d.fillRect(0, 0, 1, 1) }), 95))(C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }))
=> [2,1]
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).compare_image()
=> null
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).dmOCR()
=> null
~ C(4, 4, c => { c.fillStyle = 'black'; c.fillRect(0, 0, 4, 4); c.fillStyle = 'white'; c.fillRect(2, 1, 1, 1) }).dmFindStr()
=> null
(c => { c.setPixelColor(1, 0, 0xffff0000); return P(c) })(C(2, 2))
=> 00000000 ff0000ff | 00000000 00000000
(c => { c.setPixelColor(5, 0, 0xffff0000); return P(c) })(C(2, 2))
=> 00000000 00000000 | 00000000 00000000
(c => [c.getPixelColor(0, 0), c.getPixelColor(1, 0)])(C(2, 1, c => { c.fillStyle = 'rgba(200,100,50,0.5)'; c.fillRect(0, 0, 1, 1) }))
=> [2154050073,0]
D(4, 4, c => { c.shadowColor = 'red'; c.shadowOffsetY = -1; c.scale(2, 2); c.fillRect(0, 0.5, 1, 0.5) })
=> 00000000 00000000 00000000 00000000 | 000000ff 000000ff 00000000 00000000 | ff0000ff ff0000ff 00000000 00000000 | 00000000 00000000 00000000 00000000
(c => { c.moveTo(1, 1); c.lineTo(3, 1); c.translate(1, 1); return [c.isPointInStroke(1, 1), c.isPointInStroke(2, 2), c.isPointInStroke(4, 2)] })(C(6, 6))
=> [true,false,false]
D(6, 6, c => { c.save(); c.translate(1, 1); c.beginPath(); c.moveTo(0, 0); c.restore(); c.lineTo(4, 0); c.lineTo(4, 4); c.fill() })
=> 00000080 000000ff 000000ff 000000ff 00000000 00000000 | 00000000 00000080 000000ff 000000ff 00000000 00000000 | 00000000 00000000 00000080 000000ff 00000000 00000000 | 00000000 00000000 00000000 00000080 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000
~ C(2, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1) }).toMatrix('ffffff-101010')
=> 8$ffffff-101010$0.0.1$1.2
~ C(2, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1); c.fillStyle = 'black'; c.fillRect(1, 0, 1, 1) }).toMatrix()
=> null
~ (c => c.binarize('ffffff-101010').then(r => c.toMatrix()))(C(2, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1); c.fillStyle = 'black'; c.fillRect(1, 0, 1, 1) }))
=> null
~ C(12, 8, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 12, 8); c.fillStyle = 'black'; c.fillRect(2, 1, 3, 5) }).toMatrix()
=> null
~ (c => c.replaceColor(0x102030, 0xff0000, 95).then(r => P(c)))(C(2, 1, c => { c.fillStyle = '#112030'; c.fillRect(0, 0, 1, 1) }))
=> 112030ff 00000000
~ (c => c.replaceColor(0x102030, 0xff0000, 50).then(r => P(c)))(C(2, 1, c => { c.fillStyle = '#122030'; c.fillRect(0, 0, 1, 1) }))
=> 122030ff 00000000
~ (c => c.replaceColor([[0x102030, 0xff0000]]).then(r => P(c)))(C(2, 1, c => { c.fillStyle = '#102030'; c.fillRect(0, 0, 1, 1) }))
=> 102030ff 00000000
~ (c => { c.fillStyle = 'red'; c.lineWidth = 3; return c.turn_left().then(() => [c.fillStyle, c.lineWidth]) })(C(3, 2))
=> ["rgba(255,0,0,1.00)",3]
~ (c => { c.fillStyle = 'red'; c.lineWidth = 3; return c.resize(5, 5).then(() => [c.fillStyle, c.lineWidth]) })(C(3, 2))
=> ["rgba(0,0,0,1.00)",1]
(c => { var x = c.getContext('2d'); x.fillStyle = 'red'; x.lineWidth = 3; x.scale(2, 2); c.width = 3; return [x.fillStyle, x.lineWidth, JSON.stringify(x.getTransform()), x === c.getContext('2d')] })(createCanvas(2, 2))
=> ["rgba(0,0,0,1.00)",1,"{\"a\":1,\"b\":0,\"c\":0,\"d\":1,\"e\":0,\"f\":0}",true]
(c => { var x = c.getContext('2d'); x.fillRect(0, 0, 2, 2); c.width = 2; return P(x) })(createCanvas(2, 2))
=> 00000000 00000000 | 00000000 00000000
~ C(3, 3).cv_resize_copy(1, 1).then(r => r.constructor.name)
=> Canvas
~ C(2, 1, c => { c.fillStyle = 'rgb(130,130,130)'; c.fillRect(0, 0, 1, 1); c.fillStyle = 'rgb(120,120,120)'; c.fillRect(1, 0, 1, 1) }).cv_binarize_copy(128).then(r => r && r.constructor && [r.constructor.name, P(r)])
=> THROW TypeError: undefined is not an object (evaluating 'c.canvas.width')
(c => { c.beginPath(); c.moveTo(0, 0); return [c.arc(1, 1, 1, 0, 1)] })(C(1, 1))
=> [null]
D(6, 3, c => { c.lineWidth = 2; c.moveTo(2, 1); c.lineTo(2, 1); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 8, c => { c.lineWidth = 2; c.miterLimit = 1; c.moveTo(1, 2); c.lineTo(6, 2); c.lineTo(6, 7); c.stroke() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 00000080 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(6, 6, c => { c.setTransform(1, 0.5, 0, 1, 0, 0); c.fillRect(1, 1, 3, 3) })
=> 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000040 00000000 00000000 00000000 00000000 | 00000000 000000ff 000000c0 00000040 00000000 00000000 | 00000000 000000ff 000000ff 000000ff 00000000 00000000 | 00000000 000000c0 000000ff 000000ff 00000000 00000000 | 00000000 00000000 00000040 000000c0 00000000 00000000
D(6, 6, c => { c.lineWidth = 2; c.scale(2, 0.5); c.strokeRect(1, 4, 1, 4) })
=> 00000000 00000000 00000000 00000000 00000000 00000000 | 00000080 00000080 00000080 00000080 00000080 00000080 | 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff | 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff | 00000080 00000080 00000080 00000080 00000080 00000080 | 00000000 00000000 00000000 00000000 00000000 00000000
(c => { var r = c.canvas.rotate90(); return S(r) + ' ' + c.canvas.width + ' ' + P(c) })(C(3, 2, c => c.fillRect(0, 0, 1, 1)))
=> true 3 000000ff 00000000 00000000 | 00000000 00000000 00000000
registerFont('/nonexistent.ttf', { family: 'x' })
=> THROW TypeError: Invalid font path
deregisterAllFonts()
=> undefined
(c => { c.fillText(); return 'ok' })(C(2, 2))
=> ok
(c => { c.fillText('H'); return 'ok' })(C(2, 2))
=> ok
~ (i => new Promise(z => { i.onload = () => z(['load']); i.onerror = e => z(['error', String(e), i.complete, i.width]); i.src = Buffer.from('zz') }))(new Image())
=> ["error","Error: Failed to load image",false,0]
(i => { C(2, 2).drawImage(i, 0, 0); return 'ok' })(new Image())
=> THROW TypeMismatchError: Image or Canvas expected [17]
C(2, 2).createPattern()
=> THROW TypeError: Image or Canvas required
C(2, 2).createPattern(createCanvas(1, 1), 'nonsense')
=> {}
C(2, 2).drawImage()
=> THROW TypeError: Invalid arguments
(c => { c.rect(0, 0, 2, 2); c.translate(2, 2); return [c.isPointInPath(1, 1), c.isPointInPath(3, 3)] })(C(6, 6))
=> [true,false]
(c => { c.translate(2, 2); c.rect(0, 0, 2, 2); return [c.isPointInPath(1, 1), c.isPointInPath(3, 3)] })(C(6, 6))
=> [true,false]
(c => { c.scale(2, 2); c.lineWidth = 1; c.moveTo(1, 1); c.lineTo(3, 1); return [c.isPointInStroke(2, 1.4), c.isPointInStroke(2, 1.6), c.isPointInStroke(4, 2.8)] })(C(8, 8))
=> [true,false,false]
(c => { var p = new Path2D(); p.rect(0, 0, 2, 2); return [c.isPointInPath(p, 1, 1), c.isPointInPath(p, 3, 3), c.isPointInStroke(p, 0, 0)] })(C(4, 4))
=> [true,false,true]
(c => { c.rect(0, 0, 4, 4); c.rect(1, 1, 2, 2); return [c.isPointInPath(2, 2), c.isPointInPath(2, 2, 'evenodd'), c.isPointInPath(1, 1, 'evenodd')] })(C(4, 4))
=> [true,false,true]
D(4, 4, c => { c.setTransform(1, 0, 0, 1, 1, 1); c.fillRect(0, 0, 1, 1) })
=> 00000000 00000000 00000000 00000000 | 00000000 000000ff 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.translate(1, 1); c.setTransform(1, 0, 0, 1, 1, 0); c.fillRect(0, 0, 1, 1) })
=> 00000000 000000ff 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.translate(1, 1); c.transform(1, 0, 0, 1, 1, 0); c.fillRect(0, 0, 1, 1) })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 000000ff 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.currentTransform = { a: 1, b: 0, c: 0, d: 1, e: 1, f: 1 }; c.fillRect(0, 0, 1, 1) })
=> 00000000 00000000 00000000 00000000 | 00000000 000000ff 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000
D(4, 1, c => { var g = c.createLinearGradient(0, 0, 4, 0); g.addColorStop(-1, 'red'); g.addColorStop(2, 'blue'); c.fillStyle = g; c.fillRect(0, 0, 4, 1) })
=> e4001cff 9b0064ff 64009aff 1b00e4ff
D(4, 1, c => { var g = c.createLinearGradient(0, 0, 4, 0); g.addColorStop(1, 'red'); g.addColorStop(0, 'blue'); c.fillStyle = g; c.fillRect(0, 0, 4, 1) })
=> 1c00e4ff 64009bff 9a0064ff e4001bff
D(4, 4, c => { c.save(); c.beginPath(); c.rect(1, 1, 2, 2); c.clip(); c.fillStyle = 'red'; c.fillRect(0, 0, 4, 4); c.restore(); c.fillRect(0, 0, 1, 1) })
=> 000000ff 00000000 00000000 00000000 | 00000000 ff0000ff ff0000ff 00000000 | 00000000 ff0000ff ff0000ff 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.beginPath(); c.rect(0.5, 0.5, 2, 2); c.clip(); c.fillStyle = 'red'; c.fillRect(0, 0, 4, 4) })
=> ff00003f ff00007f ff00003f 00000000 | ff00007f ff0000ff ff00007f 00000000 | ff00003f ff00007f ff00003f 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.beginPath(); c.rect(0, 0, 3, 3); c.clip(); c.beginPath(); c.rect(2, 2, 2, 2); c.clip(); c.fillStyle = 'red'; c.fillRect(0, 0, 4, 4) })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 ff0000ff 00000000 | 00000000 00000000 00000000 00000000
D(4, 4, c => { c.beginPath(); c.rect(0, 0, 4, 4); c.rect(1, 1, 2, 2); c.clip('evenodd'); c.fillRect(0, 0, 4, 4) })
=> 000000ff 000000ff 000000ff 000000ff | 000000ff 00000000 00000000 000000ff | 000000ff 00000000 00000000 000000ff | 000000ff 000000ff 000000ff 000000ff
D(8, 8, c => { c.roundRect(1, 1, 6, 6, 2); c.fill() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000049 000000e3 000000ff 000000ff 000000e3 00000049 00000000 | 00000000 000000e3 000000ff 000000ff 000000ff 000000ff 000000e3 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 000000ff 000000ff 000000ff 000000ff 000000ff 000000ff 00000000 | 00000000 000000e3 000000ff 000000ff 000000ff 000000ff 000000e3 00000000 | 00000000 00000049 000000e3 000000ff 000000ff 000000e3 00000049 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 8, c => { c.moveTo(1, 1); c.arcTo(7, 1, 7, 7, 3); c.lineTo(7, 7); c.fill() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000080 000000ff 000000ff 000000ee 00000090 00000006 00000000 | 00000000 00000000 00000080 000000ff 000000ff 000000ff 00000090 00000000 | 00000000 00000000 00000000 00000080 000000ff 000000ff 000000ee 00000000 | 00000000 00000000 00000000 00000000 00000080 000000ff 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 00000080 000000ff 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000080 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(8, 8, c => { c.ellipse(4, 4, 3, 2, Math.PI / 4, 0, Math.PI * 2); c.fill() })
=> 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000 | 00000000 00000006 0000006e 00000074 0000001d 00000000 00000000 00000000 | 00000000 0000006e 000000ff 000000ff 000000f3 0000004d 00000000 00000000 | 00000000 00000074 000000ff 000000ff 000000ff 000000f3 0000001d 00000000 | 00000000 0000001d 000000f3 000000ff 000000ff 000000ff 00000074 00000000 | 00000000 00000000 0000004d 000000f3 000000ff 000000ff 0000006e 00000000 | 00000000 00000000 00000000 0000001d 00000074 0000006e 00000006 00000000 | 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
D(3, 3, c => { c.fillRect(0, 0, 3, 3); c.putImageData({ width: 1, height: 1, data: new Uint8ClampedArray([1, 2, 3, 4]) }, 1, 1) })
=> 000000ff 000000ff 000000ff | 000000ff 00000004 000000ff | 000000ff 000000ff 000000ff
D(3, 1, c => { var d = c.createImageData(3, 1); d.data.set([10, 20, 30, 255, 10, 20, 30, 128, 200, 100, 50, 1]); c.putImageData(d, 0, 0) })
=> 0a141eff 0a141e80 ff000001
D(4, 4, c => { var d = c.createImageData(3, 3); d.data.fill(255); c.putImageData(d, 0, 0, 1, 1, 1, 2) })
=> 00000000 00000000 00000000 00000000 | 00000000 ffffffff 00000000 00000000 | 00000000 ffffffff 00000000 00000000 | 00000000 00000000 00000000 00000000
(c => { var d = c.getImageData(-1, -1, 3, 3); return [d.width, d.height, Array.from(d.data).join(',')] })(C(1, 1, c => c.fillRect(0, 0, 1, 1)))
=> [3,3,"0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,255,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0"]
D(5, 3, c => { c.drawImage(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 2, 2) }).canvas, 0.5, 0) })
=> ff00007f ff0000ff ff00007f 00000000 00000000 | ff00007f ff0000ff ff00007f 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000
D(6, 1, c => c.drawImage(C(4, 1, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 2, 1); p.fillStyle = 'blue'; p.fillRect(2, 0, 2, 1) }).canvas, 1, 0, 2, 1, 0, 0, 6, 1))
=> ff0000ff ff0000ff bf0040ff 4000bfff 0000ffff 0000ffff
D(4, 1, c => c.drawImage(C(2, 1, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 2, 1) }).canvas, -1, 0, 4, 1, 0, 0, 4, 1))
=> 00000000 ff0000ff ff0000ff 00000000
D(3, 3, c => { c.drawImage(c.canvas, 1, 1); c.fillRect(0, 0, 1, 1); c.drawImage(c.canvas, 1, 1) })
=> 000000ff 00000000 00000000 | 00000000 000000ff 00000000 | 00000000 00000000 00000000
(c => { c.canvas.rotate90(); c.fillStyle = 'red'; c.fillRect(1, 0, 1, 1); return P(c) })(C(3, 2, c => c.fillRect(0, 0, 1, 1)))
=> 000000ff ff0000ff 00000000 | 00000000 00000000 00000000
(c => { c.fillRect(0, 0, 1, 1); c.canvas.rotate90(1); return P(c) })(C(2, 2))
=> 00000000 00000000 | 000000ff 00000000
~ loadCanvas(5)
=> THROW Error: Invalid image source
~ loadCanvas('/nonexistent.png')
=> THROW Error: Failed to load image
(c => { c.font = '100px nosuchfont'; return c.font })(C(1, 1))
=> 100px nosuchfont
(c => { c.canvas.rotate90(1); return c.canvas.width + ' ' + P(c) })(C(3, 2, c => { c.fillRect(0, 0, 1, 1); c.fillStyle = 'red'; c.fillRect(1, 0, 1, 1) }))
=> 2 00000000 00000000 | ff0000ff 00000000 | 000000ff 00000000
(c => { c.canvas.rotate90(2); return c.canvas.width + ' ' + P(c) })(C(3, 2, c => { c.fillRect(0, 0, 1, 1); c.fillStyle = 'red'; c.fillRect(1, 0, 1, 1) }))
=> 3 00000000 00000000 00000000 | 00000000 ff0000ff 000000ff
(c => { c.canvas.rotate90(3); return c.canvas.width + ' ' + P(c) })(C(3, 2, c => { c.fillRect(0, 0, 1, 1); c.fillStyle = 'red'; c.fillRect(1, 0, 1, 1) }))
=> 2 00000000 000000ff | 00000000 ff0000ff | 00000000 00000000
(c => { c.canvas.rotate90(-1); return c.canvas.width + ' ' + P(c) })(C(3, 2, c => { c.fillRect(0, 0, 1, 1); c.fillStyle = 'red'; c.fillRect(1, 0, 1, 1) }))
=> 2 00000000 000000ff | 00000000 ff0000ff | 00000000 00000000
(c => { c.canvas.rotate90(1); return [c.fillStyle, c.canvas.getContext('2d') === c] })(C(3, 2, c => { c.fillStyle = 'red' }))
=> ["rgba(255,0,0,1.00)",true]
(b => [b.length, b.toString('hex')])(C(2, 1, c => { c.fillStyle = 'rgba(200,100,50,0.5)'; c.fillRect(0, 0, 1, 1) }).canvas.toBuffer('raw'))
=> [8,"1932648000000000"]
D(6, 1, c => { c.scale(3, 1); c.fillStyle = c.createPattern(C(2, 1, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1) }).canvas, 'repeat'); c.fillRect(0, 0, 2, 1) })
=> ff0000ff 00000000 ff0000ff 00000000 ff0000ff 00000000
D(6, 1, c => { var q = c.createPattern(C(2, 1, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1) }).canvas, 'repeat'); q.setTransform({ a: 2, b: 0, c: 0, d: 1, e: 0, f: 0 }); c.fillStyle = q; c.fillRect(0, 0, 6, 1) })
=> ff0000ff ff0000df ff000020 00000000 ff0000ff ff0000df
D(4, 4, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1) }).canvas, 'nonsense'); c.fillRect(0, 0, 4, 4) })
=> 00000000 00000000 00000000 00000000 | ff0000ff 00000000 ff0000ff 00000000 | 00000000 00000000 00000000 00000000 | ff0000ff 00000000 ff0000ff 00000000
D(4, 4, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1) }).canvas); c.fillRect(0, 0, 4, 4) })
=> 00000000 00000000 00000000 00000000 | ff0000ff 00000000 ff0000ff 00000000 | 00000000 00000000 00000000 00000000 | ff0000ff 00000000 ff0000ff 00000000
[typeof screen.captureCanvas, screen.captureCanvas.length, typeof screen.captureCanvasSync, screen.captureCanvasSync.length]
=> ["function",0,"function",0]
(c => { var lo = [], hi = [], i, k, v; for (i = 0; i < 256; i++) { lo.push(0); hi.push(1) } for (var q = 1; q < 256; q += 2) { var g = c.createLinearGradient(0, 0, 16, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'rgb(' + q + ',' + (q - 1) + ',0)'); c.fillStyle = g; c.fillRect(0, 0, 16, 16); var d = c.getImageData(0, 0, 16, 16).data; for (i = 0; i < 256; i++) for (var h = 0; h < 2; h++) { k = Math.floor((i % 16 + 0.5) / 16 * 30); v = (q - h) * (k + 0.5) / 30; var f = v - Math.floor(v), o = d[i * 4 + h] - Math.floor(v); if (o === 0) lo[i] = Math.max(lo[i], f); else if (o === 1) hi[i] = Math.min(hi[i], f); else lo[i] = 9 } } return lo.map((l, i) => Math.round(l * 100) + '-' + Math.round(hi[i] * 100)).join(' ') })(C(16, 16))
=> 3-5 25-33 90-95 40-42 57-58 20-25 33-42 3-5 53-55 25-33 80-85 38-40 20-22 95-100 42-50 15-17 37-38 67-75 45-50 2-3 15-17 70-75 83-92 47-48 98-100 58-67 5-10 57-58 83-85 25-30 58-67 68-70 83-85 17-25 60-65 78-80 97-98 25-30 50-58 10-12 18-20 75-83 40-45 13-15 67-68 0-5 17-25 88-90 55-57 25-33 10-15 52-53 35-37 65-70 75-83 32-33 87-88 25-33 70-75 90-92 33-35 75-80 42-50 8-10 45-47 92-100 60-65 22-23 90-92 40-45 0-8 50-52 65-67 33-42 0-5 48-50 17-18 50-55 92-100 63-65 72-73 0-8 85-90 40-42 7-8 80-85 17-25 97-98 8-10 58-67 90-95 73-75 30-32 85-90 8-17 27-28 20-22 33-42 15-20 77-78 65-67 25-30 50-58 27-28 83-85 33-42 20-25 63-65 5-7 55-60 33-42 80-82 92-93 67-75 50-55 98-100 47-48 10-15 67-75 45-47 68-70 8-17 80-85 35-37 97-98 65-70 0-8 48-50 62-63 25-33 5-10 25-27 58-60 90-95 33-42 5-7 95-97 50-58 10-15 55-57 43-45 20-25 75-83 13-15 88-90 42-50 75-80 85-87 20-22 0-5 75-83 40-42 87-88 25-33 75-80 90-92 18-20 80-85 50-58 28-30 65-67 0-8 50-55 37-38 67-68 45-50 17-25 62-63 23-25 42-50 65-70 3-5 33-35 70-75 8-17 93-95 20-22 75-83 10-15 95-97 27-28 85-90 67-75 55-57 8-10 92-100 35-40 58-60 95-97 45-50 50-58 40-42 33-35 58-67 70-75 53-55 3-5 40-45 8-17 32-33 82-83 75-83 20-25 12-13 70-72 25-30 75-83 0-2 98-100 17-25 45-50 18-20 77-78 95-100 58-67 92-93 43-45 0-8 50-55 88-90 35-37 85-90 8-17 65-67 78-80 8-17 90-95 67-68 33-35 50-55 17-25 13-15 35-37 67-75 25-30 62-63 5-7 50-55 25-33 42-43 50-52 58-67 30-35 83-85 7-8 80-85 58-67 85-87 73-75 17-25 90-95 48-50 77-78 10-15 67-75 92-93
(c => { var g = c.createLinearGradient(0, 0, 12, 12); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 12, 12); var d = c.getImageData(0, 0, 12, 12).data, o = []; for (var i = 0; i < 12; i++) o.push(d[i * 13 * 4]); return o.join(' ') })(C(12, 12))
=> 13 30 55 72 97 114 140 157 182 200 225 242
(c => { var g = c.createLinearGradient(0, 0, 10, 10); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 12, 12); var d = c.getImageData(0, 0, 12, 12).data, o = []; for (var i = 0; i < 12; i++) o.push(d[i * 13 * 4]); return o.join(' ') })(C(12, 12))
=> 13 38 64 89 114 140 166 191 216 242 255 255
(c => { var g = c.createLinearGradient(0, 0, 4, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.scale(4, 1); c.fillRect(0, 0, 4, 1); var d = c.getImageData(0, 0, 16, 1).data, o = []; for (var i = 0; i < 16; i++) o.push(d[i * 4]); return o.join(' ') })(C(16, 1))
=> 5 21 38 55 72 90 106 124 132 149 165 183 200 216 234 251
(c => { var g = c.createLinearGradient(0, 0, 64, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 8, 1); var d = c.getImageData(0, 0, 8, 1).data, o = []; for (var i = 0; i < 8; i++) o.push(d[i * 4]); return o.join(' ') })(C(64, 1))
=> 2 5 11 15 18 22 25 32
(c => { var g = c.createLinearGradient(0, 0, 64, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 8, 1); var d = c.getImageData(0, 0, 8, 1).data, o = []; for (var i = 0; i < 8; i++) o.push(d[i * 4]); return o.join(' ') })(C(8, 1))
=> 2 5 11 15 18 22 25 32
(c => { var g = c.createLinearGradient(0, 0, 15, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 15, 1); var d = c.getImageData(0, 0, 15, 1).data, o = []; for (var i = 0; i < 15; i++) o.push(d[i * 4]); return o.join(' ') })(C(15, 1))
=> 5 21 38 55 72 90 106 124 140 157 174 191 209 225 242
(c => { var g = c.createLinearGradient(0, 0, 100, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 100, 1); var d = c.getImageData(0, 0, 100, 1).data, o = []; for (var i = 0; i < 100; i++) o.push(d[i * 4]); return o.join(' ') })(C(100, 1))
=> 2 4 5 8 10 15 17 20 22 25 26 29 32 33 36 41 43 45 47 50 52 55 57 60 61 66 68 71 73 75 78 80 83 85 86 92 94 96 99 101 103 106 107 110 113 117 119 122 124 127 128 131 133 136 138 143 145 147 149 152 154 156 159 161 164 168 170 173 175 178 180 182 184 187 189 194 196 198 201 203 206 208 209 212 214 219 221 224 226 229 230 233 236 237 240 245 247 249 251 254
(c => { var g = c.createLinearGradient(0, 0, 32, 0); g.addColorStop(0, 'black'); g.addColorStop(0.3, 'white'); g.addColorStop(1, 'black'); c.fillStyle = g; c.fillRect(0, 0, 32, 1); var d = c.getImageData(0, 0, 32, 1).data, o = []; for (var i = 0; i < 32; i++) o.push(d[i * 4]); return o.join(' ') })(C(32, 1))
=> 10 46 64 102 120 139 176 194 231 250 241 234 226 209 202 186 179 163 154 139 131 123 107 99 83 75 59 52 44 27 20 4
(c => { var g = c.createLinearGradient(0, 0, 32, 0); g.addColorStop(0, 'black'); g.addColorStop(0.5, 'black'); g.addColorStop(0.5, 'white'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 32, 1); var d = c.getImageData(0, 0, 32, 1).data, o = []; for (var i = 0; i < 32; i++) o.push(d[i * 4]); return o.join(' ') })(C(32, 1))
=> 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255
(c => { var g = c.createRadialGradient(0, 0, 8, 0, 0, 32); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 40, 1); var d = c.getImageData(0, 0, 40, 1).data, o = []; for (var i = 0; i < 40; i++) o.push(d[i * 4]); return o.join(' ') })(C(40, 1))
=> 0 0 0 0 0 0 0 0 4 13 29 38 47 55 72 81 90 98 114 123 132 141 157 166 174 183 199 208 217 225 242 251 255 255 255 255 255 255 255 255
(c => { var g = c.createLinearGradient(0, 0, 600, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 600, 1); var d = c.getImageData(0, 0, 600, 1).data, o = []; for (var i = 0; i < 100; i++) o.push(d[i * 4]); return o.join(' ') })(C(600, 1))
=> 1 1 1 2 2 3 3 4 4 4 4 5 6 5 6 7 7 8 7 8 9 9 10 10 10 11 11 12 12 12 13 14 14 14 14 15 15 16 16 17 17 18 18 18 19 19 20 20 21 21 21 22 22 23 23 24 24 25 25 26 26 26 27 27 28 28 28 29 29 30 30 31 31 32 31 32 33 33 33 34 35 35 35 36 36 37 37 38 38 38 38 39 40 39 40 41 41 42 41 42
(c => { var g = c.createLinearGradient(0, 0, 40, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 40, 21); var o = []; [0, 3, 15, 16, 20].forEach(y => { var d = c.getImageData(0, y, 40, 1).data, r = []; for (var i = 0; i < 40; i++) r.push(d[i * 4]); o.push(r.join(' ')) }); return o.join(' | ') })(C(40, 21))
=> 3 9 13 25 30 36 42 48 53 58 69 75 81 85 92 97 103 114 119 125 130 136 141 153 158 164 169 175 180 185 197 203 208 214 219 225 230 241 247 253 | 3 8 14 25 31 36 41 47 52 58 69 74 81 86 92 97 103 114 120 125 130 136 141 153 158 164 169 174 180 185 197 203 208 214 219 224 230 241 246 252 | 3 8 14 25 31 36 41 47 52 59 69 75 80 86 91 97 103 114 119 124 131 136 141 152 158 164 169 175 180 186 197 202 208 213 219 224 230 241 247 252 | 3 9 13 25 30 36 42 48 53 58 69 75 81 85 92 97 103 114 119 125 130 136 141 153 158 164 169 175 180 185 197 203 208 214 219 225 230 241 247 253 | 3 8 14 25 30 36 42 47 53 58 70 75 81 86 91 97 103 113 119 125 130 136 142 152 158 164 170 175 180 186 196 202 208 213 219 225 230 241 247 252
(c => { var g = c.createLinearGradient(5, 0, 45, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(5, 3, 40, 2); var d = c.getImageData(5, 3, 40, 1).data, r = []; for (var i = 0; i < 40; i++) r.push(d[i * 4]); return r.join(' ') })(C(50, 21))
=> 3 9 13 25 30 36 42 48 53 58 69 75 81 85 92 97 103 114 119 125 130 136 141 153 158 164 169 175 180 185 197 203 208 214 219 225 230 241 247 253
(c => { var g = c.createLinearGradient(0, 0, 40, 0); g.addColorStop(0, 'rgba(255,255,255,0)'); g.addColorStop(1, 'rgba(255,255,255,1)'); c.fillStyle = g; c.fillRect(0, 0, 40, 1); var d = c.getImageData(0, 0, 40, 1).data, r = []; for (var i = 0; i < 40; i++) r.push(d[i * 4 + 3]); return r.join(' ') })(C(40, 1))
=> 3 9 13 25 30 36 42 48 53 58 69 75 81 85 92 97 103 114 119 125 130 136 141 153 158 164 169 175 180 185 197 203 208 214 219 225 230 241 247 253
(c => { var g = c.createLinearGradient(0, 0, 40, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.globalAlpha = 0.5; c.fillRect(0, 0, 40, 1); var d = c.getImageData(0, 0, 40, 1).data, r = []; for (var i = 0; i < 40; i++) r.push(d[i * 4], d[i * 4 + 3]); return r.join(' ') })(C(40, 1))
=> 4 128 8 128 12 127 26 128 30 127 36 128 42 128 48 128 52 127 58 128 68 127 76 128 80 128 84 127 92 128 98 128 104 128 114 128 118 127 124 128 131 127 135 128 141 128 153 128 159 127 163 128 169 127 173 128 179 128 185 127 195 128 203 128 207 128 213 128 219 127 223 128 231 127 241 128 245 128 253 128
(c => S(c.type) + S(c.stride) + S(c.width) + K(c))(createCanvas(40, 30, 'pdf'))
=> pdf040width:gs height:gs type:g stride:g __xxt_native_canvas:object- getContext()1 dispose()0 toBuffer()0 toBufferPromise()0 toDataURL()3 toDataURLPromise()0
createCanvas(40, 30, 'svg').type
=> image
createCanvas(40, 30, 'PDF').type
=> pdf
createCanvas(40, 30, 'nonsense').type
=> image
createCanvas(40, 30, 5).type
=> image
(c => S(c.getContext('2d').addPage(60, 50)) + S([c.width, c.height]))(createCanvas(40, 30, 'pdf'))
=> undefined[60,50]
createCanvas(4, 3).getContext('2d').addPage()
=> undefined
createCanvas(4, 3).getContext('2d').beginTag('a')
=> undefined
createCanvas(4, 3).getContext('2d').endTag('a')
=> undefined
createCanvas(40, 30, 'pdf').getContext('2d').beginTag()
=> undefined
createCanvas(40, 30, 'pdf').getContext('2d').endTag()
=> undefined
S(createCanvas(40, 30, 'pdf').getContext('2d').beginTag('Link', "uri='http://example.com/'"))
=> undefined
D2 = (x => { x.fillRect(5, 6, 1, 1); return P(x, 4, 5, 3, 3) })(createCanvas(40, 30, 'pdf').getContext('2d'))
=> THROW NotSupportedError: The operation is not supported [9]
(x => { x.fillRect(0, 0, 4, 4); return D(6, 6, c => c.drawImage(x.canvas, 1, 1)) })(createCanvas(4, 4, 'pdf').getContext('2d'))
=> THROW TypeMismatchError: Image or Canvas expected [17]
(x => S(x.getImageData(0, 0, 1, 1)))(createCanvas(4, 4, 'pdf').getContext('2d'))
=> THROW NotSupportedError: The operation is not supported [9]
(x => S(x.putImageData(x.createImageData(1, 1), 0, 0)))(createCanvas(4, 4, 'pdf').getContext('2d'))
=> THROW NotSupportedError: The operation is not supported [9]
(x => S(x.getPixelColor(0, 0)))(createCanvas(4, 4, 'pdf').getContext('2d'))
=> 0
(x => S(x.setPixelColor(0, 0, 0xff112233)))(createCanvas(4, 4, 'pdf').getContext('2d'))
=> undefined
~ createCanvas(4, 4, 'pdf').getContext('2d').copy()
=> {"fillStyle":"rgba(0,0,0,1.00)","strokeStyle":"rgba(0,0,0,1.00)","lineWidth":1,"globalAlpha":1,"lineCap":"butt","lineJoin":"miter","miterLimit":10,"globalCompositeOperation":"source-over","textAlign":"start","textBaseline":"alphabetic","shadowColor":"rgba(0,0,0,0.00)","shadowBlur":0,"shadowOffsetX":0,"shadowOffsetY":0,"lineDashOffset":0,"imageSmoothingEnabled":true,"imageSmoothingQuality":"medium","font":"10px sans-serif","canvas":{"width":4,"height":4,"type":"image","stride":16}}
S(createCanvas(4, 4, 'pdf').getContext('2d').size())
=> [4,4]
(c => S(c.rotate90(1)) + c.width + ' ' + c.height + B(c.toBuffer()))(createCanvas(40, 30, 'pdf'))
=> THROW TypeError: c.rotate90 is not a function. (In 'c.rotate90(1)', 'c.rotate90' is undefined)
~ createCanvas(4, 4, 'pdf').toBufferPromise('application/pdf', { title: 'x' }).then(b => b.toString('latin1').indexOf('/Title') > 0)
=> false
(x => { x.fillStyle = 'red'; x.translate(5, 5); x.lineWidth = 4; x.font = '20px Courier'; x.addPage(); return S([x.fillStyle, x.lineWidth, x.getTransform().e, x.font]) })(createCanvas(40, 30, 'pdf').getContext('2d'))
=> ["rgba(0,0,0,1.00)",1,0,"10px sans-serif"]
(x => { x.fillStyle = 'red'; x.save(); x.fillStyle = 'blue'; x.addPage(); x.restore(); return S([x.fillStyle, x.lineWidth, x.getTransform().e, x.font]) })(createCanvas(40, 30, 'pdf').getContext('2d'))
=> ["rgba(0,0,0,1.00)",1,0,"10px sans-serif"]
(c => K(c) + ' ## ' + (c.getContext('2d'), K(c)))(createCanvas(4, 4))
=> width:gs height:gs type:g stride:g __xxt_native_canvas:object- getContext()1 dispose()0 toBuffer()0 toBufferPromise()0 toDataURL()3 toDataURLPromise()0 ## width:gs height:gs type:g stride:g __xxt_native_canvas:object- getContext()1 dispose()0 toBuffer()0 toBufferPromise()0 toDataURL()3 toDataURLPromise()0 rotate90()0
(c => [c.toDataURL.length, c.getContext.length, Object.keys(c).join(' '), JSON.stringify(c)])(createCanvas(4, 4))
=> [3,1,"width height type stride getContext dispose toBuffer toBufferPromise toDataURL toDataURLPromise","{\"width\":4,\"height\":4,\"type\":\"image\",\"stride\":16}"]
Object.keys(new Image()).join(' ') + ' ' + JSON.stringify(new Image())
=> width height naturalWidth naturalHeight complete _originalSource onload onerror {"width":0,"height":0,"naturalWidth":0,"naturalHeight":0,"complete":false,"onload":null,"onerror":null}
~ (i => new Promise(z => { i.onerror = () => z(K(i)); i.src = Buffer.from('zz') }))(new Image())
=> width:number height:number naturalWidth:number naturalHeight:number complete:boolean _originalSource:object onload:object onerror()0
(i => { i.src = '/nonexistent.png'; return K(i) })(new Image())
=> width:number height:number naturalWidth:number naturalHeight:number complete:boolean _originalSource:string onload:object onerror:object
(i => { i.src = '/nonexistent.png'; return S(i.src) + S(i._originalSource) })(new Image())
=> /nonexistent.png/nonexistent.png
String(loadCanvas)
=> function () {\n    [native code]\n}
(c => { c.dispose(); return S(c.dispose()) + S([c.type, c.stride]) + S(c.getContext('2d')) })(createCanvas(4, 4))
=> undefined["image",0]{"fillStyle":"rgba(0,0,0,1.00)","strokeStyle":"rgba(0,0,0,1.00)","lineWidth":1,"globalAlpha":1,"lineCap":"butt","lineJoin":"miter","miterLimit":10,"globalCompositeOperation":"source-over","textAlign":"start","textBaseline":"alphabetic","shadowColor":"rgba(0,0,0,0.00)","shadowBlur":0,"shadowOffsetX":0,"shadowOffsetY":0,"lineDashOffset":0,"imageSmoothingEnabled":true,"imageSmoothingQuality":"medium","font":"10px sans-serif","canvas":{"width":0,"height":0,"type":"image","stride":0}}
(c => { c.dispose(); return c.toBuffer() })(createCanvas(4, 4))
=> null
(c => { c.dispose(); return c.toDataURL() })(createCanvas(4, 4))
=> data:,
(c => { c.dispose(); return c.toBuffer('raw').length })(createCanvas(4, 4))
=> THROW TypeError: null is not an object (evaluating 'c.toBuffer('raw').length')
(c => { c.dispose(); c.width = 5; return S([c.width, c.height]) })(createCanvas(4, 4))
=> [5,150]
(c => { var x = c.getContext('2d'); c.dispose(); c.width = 5; c.height = 2; x.fillRect(0, 0, 1, 1); return S([c.width, c.height]) + P(x) })(createCanvas(4, 4))
=> [5,2]000000ff 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 00000000
(c => { c.dispose(); return D(2, 2, x => x.drawImage(c, 0, 0)) })(createCanvas(4, 4))
=> THROW TypeMismatchError: Image or Canvas expected [17]
(c => { c.dispose(); return D(2, 2, x => { x.fillStyle = x.createPattern(c, 'repeat'); x.fillRect(0, 0, 1, 1) }) })(createCanvas(4, 4))
=> 000000ff 00000000 | 00000000 00000000
~ (c => { var x = c.getContext('2d'); c.dispose(); return x.copy() })(createCanvas(4, 4))
=> {"fillStyle":"rgba(0,0,0,1.00)","strokeStyle":"rgba(0,0,0,1.00)","lineWidth":1,"globalAlpha":1,"lineCap":"butt","lineJoin":"miter","miterLimit":10,"globalCompositeOperation":"source-over","textAlign":"start","textBaseline":"alphabetic","shadowColor":"rgba(0,0,0,0.00)","shadowBlur":0,"shadowOffsetX":0,"shadowOffsetY":0,"lineDashOffset":0,"imageSmoothingEnabled":true,"imageSmoothingQuality":"medium","font":"10px sans-serif","canvas":{"width":300,"height":150,"type":"image","stride":1200}}
(c => { c.dispose(); return c.toBuffer() })(createCanvas(4, 4, 'pdf'))
=> null
~ (c => { c.dispose(); return c.toBufferPromise() })(createCanvas(4, 4))
=> THROW Error: Failed to encode image
createCanvas(4, 4).toBuffer('raw').toString('hex')
=> 00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
C(2, 1, c => { c.fillStyle = 'rgba(255,0,0,0.5)'; c.fillRect(0, 0, 1, 1) }).canvas.toBuffer('raw').toString('hex')
=> 0000808000000000
[undefined, null, 5, {}, 'image/webp', 'IMAGE/JPEG', 'image/jpg', 'jpeg', 'image/bmp', 'RAW', ''].map(t => { try { return S(t) + ' ' + createCanvas(4, 4).toBuffer(t).slice(0, 4).toString('hex') } catch (e) { return S(t) + T(e) } }).join('; ')
=> undefined 89504e47; null 89504e47; 5 89504e47; {} 89504e47; image/webp 89504e47; IMAGE/JPEG 89504e47; image/jpg ffd8ffe0; jpeg 89504e47; image/bmp 89504e47; RAW 89504e47;  89504e47
~ new Promise(y => { var o = []; createCanvas(4, 4).toBuffer((e, b) => { o.push('cb', S(e), b.slice(0, 4).toString('hex')); y(o) }); o.push('sync') })
=> ["sync","cb","null","89504e47"]
~ new Promise(y => { var o = []; createCanvas(4, 4).toBuffer((e, b) => { o.push('cb', S(e), b.slice(0, 4).toString('hex')); y(o) }, 'image/jpeg', { quality: 0.5 }); o.push('sync') })
=> ["sync","cb","null","ffd8ffe0"]
~ createCanvas(4, 4).toBufferPromise('image/jpeg').then(u => u.slice(0, 4).toString('hex'))
=> ffd8ffe0
(p => String(p) + typeof p)((c => { c.dispose(); return C(1, 1).createPattern(c, 'repeat') })(createCanvas(4, 4)))
=> nullobject
registerFont(5, { family: 'Zed' })
=> THROW TypeError: Invalid font path
[deregisterAllFonts(), deregisterAllFonts.length]
=> [null,0]
(c => { c.font = '12px Helvetica'; c.fillText(5, 1, 10); c.strokeText(5, 1, 10); c.fillText(null, 1, 10); var d = c.getImageData(0, 0, 14, 14).data, n = 0; for (var i = 3; i < d.length; i += 4) if (d[i]) n++; return n })(C(14, 14))
=> 0
registerFont(5)
=> THROW TypeError: Invalid options
registerFont('/etc/hosts')
=> THROW TypeError: Invalid options
typeof createCanvas(4, 4, 'pdf').toDataURL(() => 0)
=> undefined
(c => [c.measureText(5).width, c.measureText(null).width, c.measureText().width])(C(1, 1))
=> [0,0,0]
(c => { var x = c.getContext('2d'); c.dispose(); return S([x.getPixelColor(0, 0), x.isPointInPath(0, 0)]) + S(x.canvas === c) + S(x.size()) })(createCanvas(4, 4))
=> [0,false]true[0,0]
~ (c => { c.dispose(); return c.toDataURLPromise() })(createCanvas(4, 4))
=> THROW Error: Failed to encode image
~ (c => { c.dispose(); return c.toDataURLPromise('image/jpeg') })(createCanvas(4, 4, 'pdf'))
=> null
(c => { c.height = 50; return S([c.width, c.height, c.type]) })(createCanvas(40, 30, 'pdf'))
=> [40,50,"pdf"]
~ (c => { c.dispose(); return new Promise(y => c.toBuffer((e, b) => y([String(e), S(b)]))) })(createCanvas(4, 4))
=> ["Error: Failed to encode image","undefined"]
]===]
local list = {} for q, a in observed:gmatch('([^\n]+)\n=> ([^\n]*)') do list[#list + 1] = {q, a} end
eq(#list, 532, 'number of observed answers')
local c, wrong = js.context(), {}
local function ev(code) local v, e = c:eval(code, 'canvas.js') if not v then return 'ERR ' .. tostring(e) end return tostring(v:to_string()) end
ev(pre .. '\nglobalThis.R = {}; 0')
for i, p in ipairs(list) do
  local later, code = p[1]:sub(1, 2) == '~ ', p[1]:gsub('^~ ', '')
  if later then ev(('R[%d] = "PENDING"; (async () => { try { R[%d] = S(await (%s\n)) } catch (x) { R[%d] = T(x) } })(); 0'):format(i, i, code, i))
  else p.got = ev(('try { S((%s\n)) } catch (x) { T(x) }'):format(code)) end
end
for _ = 1, 100 do if ev 'Object.values(R).every(v => v !== "PENDING")' == 'true' then break end sys.msleep(20) end
for i, p in ipairs(list) do
  p.got = (p.got or ev(('String(R[%d])'):format(i))):gsub('\n', '\\n')
  if p.got ~= p[2] then wrong[#wrong + 1] = p[1] .. '\n  got      ' .. p.got .. '\n  expected ' .. p[2] end
end
eq(table.concat(wrong, '\n'), '', #wrong .. ' answers differ from the original')

-- The rest is this app's own: names, and what the original does not have or was not asked.
do -- every member of the original's context and canvas: the same kind, length and enumerability (there: own properties; here: of the prototype)
  local names = {ctx = [[addPage()0 antialias:gs appleOCR()0 apple_ocr()0- arc()0 arcTo()0 beginPath()0 beginTag()0 bezierCurveTo()0 binarize()0 canvas:object clearRect()0 clip()0 closePath()0 compare_image()0- copy()0- createImageData()0 createLinearGradient()0 createPattern()0 createRadialGradient()0 crop()4- currentTransform:gs cv_binarization()0 cv_binarization_copy()0 cv_binarize()0 cv_binarize_copy()0 cv_binaryzation()0 cv_binaryzation_copy()0 cv_compare_image()0 cv_detect_templates()0 cv_find_image()0 cv_find_image_old()0 cv_find_polygon()0 cv_find_shapes()0 cv_resize()0 cv_resize_copy()0 cv_to_shapes()0 detect_templates()0- direction:gs dmFindStr()0 dmOCR()0 drawImage()0 drawImagePromise()0 ellipse()0 endTag()0 fill()0 fillRect()0 fillStyle:gs fillText()0 findColor()0 find_color()0- find_image()6- find_polygon()0- find_shapes()0- font:gs getImageData()0 getLineDash()0 getPixelColor()0 getTransform()0 globalAlpha:gs globalCompositeOperation:gs imageSmoothingEnabled:gs imageSmoothingQuality:gs isPointInPath()0 isPointInStroke()0 is_color()0- is_colors()0- jpeg_data()1- lang:gs lineCap:gs lineDashOffset:gs lineJoin:gs lineTo()0 lineWidth:gs matchColors()0 measureText()0 miterLimit:gs moveTo()0 ocr_text()2- paddleOCR()0 paddleOCRInit()0 paddleOcr()0 paddleOcrInit()0 paddle_ocr()0 paddle_ocr_init()0 patternQuality:gs pixelFormat:gs png_data()0- putImageData()0 qrDecode()0 quadraticCurveTo()0 quality:gs rect()0 replaceColor()0 resetTransform()0 resize()2- resize_copy()2- restore()0 rotate()0 roundRect()5 save()0 save_to_jpeg_file()2- save_to_png_file()1- scale()0 scanCode()0 setLineDash()0 setPixelColor()0 setTransform()0 shadowBlur:gs shadowColor:gs shadowOffsetX:gs shadowOffsetY:gs size()0- stroke()0 strokeRect()0 strokeStyle:gs strokeText()0 tessOCR()0 tessOcr()0 tess_ocr()0 textAlign:gs textBaseline:gs textDrawingMode:gs toMatrix()0 to_shapes()0- transform()0 translate()0 turn_left()0- turn_right()0- turn_upondown()0- turn_upsidedown()0-]], canvas = [[width:gs height:gs type:g stride:g getContext()1 dispose()0 toBuffer()0 toBufferPromise()0 toDataURL()3 toDataURLPromise()0 createPNGStream()1 createJPEGStream()1 createPDFStream()1]]}
  ev [[globalThis.find = (o, n) => { while (o) { var d = Object.getOwnPropertyDescriptor(o, n); if (d) return (d.get || d.set ? ':' + (d.get ? 'g' : '') + (d.set ? 's' : '') : typeof d.value === 'function' ? '()' + d.value.length : ':' + typeof d.value) + (d.enumerable ? '' : '-'); o = Object.getPrototypeOf(o) } return ' missing' }; 0]]
  local bad = {}
  for which, l in pairs(names) do for w in l:gmatch '%S+' do local n = w:match '^[%w_]+' local g = ev(("'%s' + find(%s, '%s')"):format(n, which == 'ctx' and 'C(1, 1)' or 'createCanvas(1, 1)', n)) if g ~= w then bad[#bad + 1] = g .. ' instead of ' .. w end end end
  eq(table.concat(bad, ', '), '', 'members')
end
local function own(code, want) local got = ev(('try { S((%s\n)) } catch (x) { T(x) }'):format(code)) eq(got, want, code) end
local function later(code, want)
  ev(('R.x = "PENDING"; (async () => { try { R.x = S(await (%s\n)) } catch (x) { R.x = T(x) } })(); 0'):format(code)) local got
  for _ = 1, 100 do got = ev 'R.x' if got ~= 'PENDING' then break end sys.msleep(10) end eq(got, want, code)
end
-- colours the original does not know
own([[D(3, 1, c => { c.fillStyle = 'lime'; c.fillRect(0, 0, 1, 1); c.fillStyle = 'hsl(240, 100%, 50%)'; c.fillRect(1, 0, 1, 1); c.fillStyle = 'rgb(10% 20% 30% / 50%)'; c.fillRect(2, 0, 1, 1) })]], '00ff00ff 0000ffff 1a344e80')
-- SVG path data (there: draws nothing)
own([[D(4, 2, c => c.fill(new Path2D('M0 0h2v1H0zm3 0 l1 0 0 2 -1 0z')))]], '000000ff 000000ff 00000000 000000ff | 00000000 00000000 00000000 000000ff')
own([[(p => D(4, 1, c => { var q = new Path2D(); q.addPath(p, { a: 1, b: 0, c: 0, d: 1, e: 2, f: 0 }); c.fill(q) }))((p => (p.rect(0, 0, 1, 1), p))(new Path2D()))]], '00000000 00000000 000000ff 00000000')
-- getTransform: the matrix that was set (there: other signs)
own([[(c => { c.translate(1, 2); c.scale(2, 3); var m = c.getTransform(); c.resetTransform(); c.setTransform(m); return c.getTransform() })(C(1, 1))]], '{"a":2,"b":0,"c":0,"d":3,"e":1,"f":2}')
own([[(c => { c.beginPath(); c.rect(0, 0, 1, 2); c.clip(); c.save(); c.beginPath(); c.rect(0, 0, 2, 1); c.clip(); c.fillStyle = 'red'; c.fillRect(0, 0, 2, 2); c.restore(); c.fillStyle = 'blue'; c.fillRect(0, 1, 2, 1); return P(c) })(C(2, 2))]], 'ff0000ff 00000000 | 0000ffff 00000000')
own([[registerFont('/nonexistent.ttf', { family: 'x' })]], 'THROW TypeError: Invalid font path')
own([[C(2, 2).addPage()]], 'undefined')
if ev 'typeof process === "object" && process.platform' == 'ios' then c:release() return end
-- From here on the Core Text, Core Graphics and ImageIO of tests/jspdf_cg.h: a PDF is the list of the calls. The calls stand for what the original's documents hold (docs/ORIGINAL-20261225.md, "Canvas trong context").
ev [[
globalThis.PDF = (f, o, w, h) => { var c = createCanvas(w || 40, h || 30, 'pdf'), x = c.getContext('2d'); f && f(x); return c.toBuffer('application/pdf', o).toString('latin1') }
globalThis.OPS = (...a) => PDF(...a).split('trailer')[0].replace(/\s+/g, ' ').replace(/^%PDF [0-9]+ [0-9]+ /, '').trim()
globalThis.INFO = (...a) => (PDF(...a).split('%%EOF\n')[1] || '').replace(/\s+/g, ' ').replace(/D:20\d{12}Z/, 'NOW').replace(/ xref.*/, '')
0]]
own([[OPS()]], 'page 40 30 q 1 0 0 -1 0 30 cm Q end')
own([[OPS(x => { x.fillStyle = 'red'; x.fillRect(5, 6, 10, 12) })]], 'page 40 30 q 1 0 0 -1 0 30 cm 1 0 0 1 sc q 1 0 0 1 0 0 cm 5 6 m 15 6 l 15 18 l 5 18 l h f Q Q end')
own([[OPS(x => { x.translate(5, 5); x.save(); x.fillStyle = 'red'; x.addPage(20.5); x.fillRect(1, 1, 2, 2); x.addPage(0, -4) })]], 'page 40 30 q 1 0 0 -1 0 30 cm q Q Q end page 20 30 q 1 0 0 -1 0 30 cm 0 0 0 1 sc q 1 0 0 1 0 0 cm 1 1 m 3 1 l 3 3 l 1 3 l h f Q Q end page 20 30 q 1 0 0 -1 0 30 cm Q end')
own([[OPS(x => { x.beginPath(); x.moveTo(1, 2); x.quadraticCurveTo(10, 11, 12, 13); x.bezierCurveTo(1, 2, 3, 4, 5, 6); x.closePath(); x.fill('evenodd') })]], 'page 40 30 q 1 0 0 -1 0 30 cm 0 0 0 1 sc q 1 0 0 1 0 0 cm 1 2 m 10 11 12 13 v 1 2 3 4 5 6 c h f* Q Q end')
own([[OPS(x => { x.lineWidth = 3; x.lineCap = 'round'; x.lineJoin = 'bevel'; x.setLineDash([4, 2]); x.lineDashOffset = 1; x.strokeStyle = 'blue'; x.scale(2, 2); x.beginPath(); x.moveTo(1, 2); x.lineTo(20, 20); x.stroke() })]], 'page 40 30 q 1 0 0 -1 0 30 cm 0 0 1 1 SC 3 w 1 J 2 j 10 M [ 2: 4 2 ] 1 d q 2 0 0 2 0 0 cm 1 2 m 20 20 l S Q Q end')
own([[OPS(x => { x.save(); x.beginPath(); x.rect(2, 2, 10, 10); x.clip(); x.restore(); x.globalAlpha = 0.5; x.globalCompositeOperation = 'multiply'; x.fillRect(7, 7, 2, 2) })]], 'page 40 30 q 1 0 0 -1 0 30 cm q 2 2 m 12 2 l 12 12 l 2 12 l h W n Q 0 0 0 1 sc 0.5 alpha 1 blend q 1 0 0 1 0 0 cm 7 7 m 9 7 l 9 9 l 7 9 l h f Q Q end')
own([[OPS(x => { x.beginPath(); x.rect(2, 2, 10, 10); x.clip(); x.fillRect(7, 7, 2, 2) })]], 'page 40 30 q 1 0 0 -1 0 30 cm 2 2 m 12 2 l 12 12 l 2 12 l h W n 0 0 0 1 sc q 1 0 0 1 0 0 cm 7 7 m 9 7 l 9 9 l 7 9 l h f Q Q end')
own([[OPS(x => { var g = x.createLinearGradient(1, 2, 21, 22); g.addColorStop(0, 'red'); g.addColorStop(1, 'blue'); x.strokeStyle = g; x.strokeRect(3, 3, 20, 20) })]], 'page 40 30 q 1 0 0 -1 0 30 cm 1 w 0 J 0 j 10 M q 1 0 0 1 0 0 cm 3 3 m 23 3 l 23 23 l 3 23 l h outline W n 2 colours from 0: 1 0 0 1 to 1: 0 0 1 1 linear 1 2 21 22 3 Q Q end')
own([[OPS(x => { var g = x.createRadialGradient(10, 10, 2, 12, 12, 10); g.addColorStop(0, 'red'); g.addColorStop(1, 'blue'); x.fillStyle = g; x.fillRect(1, 1, 20, 20) })]], 'page 40 30 q 1 0 0 -1 0 30 cm q 1 0 0 1 0 0 cm 1 1 m 21 1 l 21 21 l 1 21 l h W n 2 colours from 0: 1 0 0 1 to 1: 0 0 1 1 radial 10 10 2 12 12 10 3 Q Q end')
own([[OPS(x => { x.shadowColor = 'red'; x.shadowBlur = 2; x.shadowOffsetX = 3; x.shadowOffsetY = 4; x.fillRect(5, 5, 6, 6) })]], 'page 40 30 q 1 0 0 -1 0 30 cm 0 0 0 1 sc shadow 3 4 blur 2 colour 1 0 0 1 q 1 0 0 1 0 0 cm 5 5 m 11 5 l 11 11 l 5 11 l h f Q Q end')
own([[OPS(x => { x.imageSmoothingEnabled = false; x.drawImage(C(4, 4, c => { c.fillStyle = 'red'; c.fillRect(0, 0, 4, 4) }).canvas, 1, 1, 2, 3, 5, 6, 10, 9) })]], 'page 40 30 q 1 0 0 -1 0 30 cm q 1 0 0 1 0 0 cm smooth 1 1 0 0 1 5 15 cm 1 0 0 -1 0 0 cm image 2 3 ff0000ff in 0 0 10 9 Q Q end')
own([[OPS(x => { x.fillStyle = x.createPattern(C(3, 2, c => { c.fillStyle = 'red'; c.fillRect(0, 0, 1, 2) }).canvas, 'repeat-y'); x.fillRect(1.2, 1, 10.5, 7) })]], 'page 40 30 q 1 0 0 -1 0 30 cm q 1 0 0 1 0 0 cm 1.2 1 m 11.7 1 l 11.7 8 l 1.2 8 l h 1 -0 -0 1 0 0 cm W n /Pattern cs tile 3 2 step 14.5 2 kind 2 matrix 1 0 0 1 0 0 { 1 0 0 1 0 2 cm 1 0 0 -1 0 0 cm image 3 2 ff0000ff in 0 0 3 2 } 1.2 1 10.5 7 re f Q Q end')
own([[OPS(x => { x.font = 'bold 12px Helvetica'; x.fillStyle = 'red'; x.textAlign = 'center'; x.fillText('Hi', 20, 15); x.font = 'italic 12px Courier'; x.strokeText('H', 3, 15) })]], 'page 40 30 q 1 0 0 -1 0 30 cm 1 0 0 1 sc 0 Tr q 1 0 0 1 0 0 cm 1 0 0 1 14 15 cm 1 0 0 -1 0 0 cm (Hi) Helvetica 12 bold Tj Q 0 0 0 1 SC 1 w 0 J 0 j 10 M 1 Tr q 1 0 0 1 0 0 cm 1 0 0 1 0 15 cm 1 0 0 -1 0 0 cm (H) Courier 12 italic Tj Q Q end')
own([[OPS(x => { x.beginPath(); x.rect(1, 1, 5, 5); x.addPage(); x.fill() })]], 'page 40 30 q 1 0 0 -1 0 30 cm Q end page 40 30 q 1 0 0 -1 0 30 cm Q end')
own([[INFO()]], '') own([[INFO(null, {})]], '7 0 obj << /CreationDate (NOW) >> endobj')
own([[INFO(null, { title: 'a(b)c\\d\n', author: 'Vi\u1ec7t', subject: 5, keywords: 'k', creator: '', creationDate: new Date(0), modDate: new Date(1e12), nonsense: 1 })]], ev [[INFO(null, { modDate: new Date(1e12), creationDate: new Date(0), creator: '', keywords: 'k', subject: '5', author: 'Vi\u1ec7t', title: 'a(b)c\\d\n' })]])
own([[INFO(null, { title: 'Ti', author: 'Vi\u1ec7t', creationDate: new Date(0) })]], '7 0 obj << /Title (Ti) /Author <5669E1BB8774> /CreationDate (D:19700101000000Z) >> endobj')
own([[(c => { var x = c.getContext('2d'); x.fillRect(1, 1, 3, 3); c.toBuffer(); x.fillRect(5, 5, 1, 1); return c.toBuffer().toString('latin1').split('trailer')[0].match(/ m$/mg).length + ' ' + c.toBuffer('image/jpeg').toString('latin1').slice(0, 4) + ' ' + c.toDataURL().slice(0, 27) })(createCanvas(4, 4, 'pdf'))]], '1 %PDF data:image/png;base64,JVBER')
later([=[createCanvas(4, 4, 'pdf').getContext('2d').findColor([[0, 0, 0]])]=], 'null')
later([[new Promise((y, n) => { var s = createCanvas(4, 4, 'pdf').createPDFStream({ title: 'Ti' }), l = []; s.on('data', d => l.push(d)); s.on('end', () => y([l.length, Buffer.concat(l).toString('latin1').indexOf('/Title (Ti)') > 0])); s.on('error', n) })]], '[1,true]')
later([[new Promise((y, n) => { var s = createCanvas(4, 4).createPDFStream(), l = []; s.on('data', d => l.push(d)); s.on('end', () => y([l.length, Buffer.concat(l).slice(1, 4).toString()])); s.on('error', n) })]], '[1,"PNG"]')
-- encoders: width, height, quality (-1: none), pixels
ev [[globalThis.Q = b => b.toString('latin1').slice(1).replace(/ [0-9a-f]{16,}$/, ''); 0]]
own([=[[undefined, null, 5, {}, 'image/webp', 'IMAGE/JPEG', 'application/pdf'].map(t => Q(createCanvas(4, 4).toBuffer(t))).join() + ' ' + Q(createCanvas(4, 4).toBuffer('image/jpg'))]=], 'PNG 4 4 -1,PNG 4 4 -1,PNG 4 4 -1,PNG 4 4 -1,PNG 4 4 -1,PNG 4 4 -1,PNG 4 4 -1 ' .. '\xc3\x98\xc3\xbf\xc3\xa0 4 4 0.92')
own([=[[undefined, 0, 0.1, 5, -1, '0.1', NaN, null].map(q => Q(createCanvas(4, 4).toBuffer('image/jpeg', { quality: q })).split(' ').pop()).join() + ' ' + [undefined, 0, 0.1, 5, -1, '0.1', null].map(q => Q(createCanvas(4, 4).toBuffer('image/jpeg', q)).split(' ').pop()).join()]=], '0.92,0,0.1,1,0,0.1,0,0.92 0.92,0,0.1,1,0,0.92,0.92')
own([=[['IMAGE/JPEG', 'image/jpg', 'raw'].map(t => createCanvas(4, 4).toDataURL(t).slice(0, 28)).join()]=], 'data:image/jpeg;base64,/9j/4,data:image/png;base64,iVBORy,data:image/png;base64,iVBORy')
own([[C(2, 1, c => { c.fillStyle = 'rgba(255, 0, 0, 0.5)'; c.fillRect(0, 0, 1, 1) }).canvas.toBuffer().toString('latin1').slice(1)]], 'PNG 2 1 -1 8000008000000000')
later([[loadImage(createCanvas(2, 1).toBuffer()).then(i => JSON.stringify(i) + ' ' + ['onload' in i, i.dataMode])]], '{"width":2,"height":1,"naturalWidth":2,"naturalHeight":1,"complete":true} false,1')
later([[(i => new Promise(z => { i.onload = () => z(K(i)); i.src = createCanvas(3, 1).toBuffer() }))(new Image())]], 'width:number height:number naturalWidth:number naturalHeight:number complete:boolean _originalSource:object onload()0 onerror:object __xxt_native_image:object- __xxt_native_imageJPEGData:undefined-')
later([[loadCanvas(createCanvas(3, 1).toDataURL()).then(i => [i.constructor.name, i.width, i.height, K(i)])]], '["Canvas",3,1,"width:gs height:gs type:g stride:g __xxt_native_canvas:object- getContext()0 dispose()0 toBuffer()0 toBufferPromise()0 toDataURL()0 toDataURLPromise()0"]')
-- text: letters are boxes here; the last plain colour paints them when the style is a gradient
own([[D(4, 4, c => { c.font = '4px x'; c.fillStyle = 'red'; c.fillStyle = c.createLinearGradient(0, 0, 9, 0); c.fillText('H', 1, 3) })]], '00000000 ff0000ff ff0000ff 00000000 | 00000000 ff0000ff ff0000ff 00000000 | 00000000 ff0000ff ff0000ff 00000000 | 00000000 00000000 00000000 00000000')
own([[D(4, 4, c => { c.font = '4px x'; c.globalAlpha = 0.5; c.beginPath(); c.rect(0, 0, 2, 9); c.clip(); c.fillText('HH', 0, 3) })]], '00000080 00000080 00000000 00000000 | 00000080 00000080 00000000 00000000 | 00000080 00000080 00000000 00000000 | 00000000 00000000 00000000 00000000')
own([[D(4, 4, c => { c.font = '4px x'; c.strokeStyle = 'blue'; c.translate(3, 0); c.rotate(Math.PI / 2); c.strokeText('H', 0, 3) })]], '0000ff80 0000ff80 0000ff80 00000000 | 0000ff80 0000ff80 0000ff80 00000000 | 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000')
own([==[D(4, 4, c => { c.font = '4px x'; c.shadowColor = 'red'; c.shadowOffsetX = 2; c.fillText('H', 0, 3) }).split(' | ')[0]]==], '000000ff 000000ff ff0000ff ff0000ff')
own([[(c => { c.font = '4px x'; c.fillText('', 0, 3); c.fillText(' ', 0, 3); c.fillText('H', NaN, 3); c.fillText('H', 1e9, 3); c.scale(0, 1); c.fillText('H', 0, 3); return P(c) })(C(2, 1))]], '00000000 00000000')
-- the engines of ocr_text
later([[C(8, 8).ocr_text({ engine: 'nonsense' })]], 'THROW Error: ocr_text unknown engine `nonsense`')
later([==[Promise.all([[], ['nope'], [{ lang: 'nope', engine: 'paddle' }], [5], [null]].map(a => C(8, 8).ocr_text(...a).catch(e => e.message.replace(/`.*\//, '')))).then(l => l.join('; '))]==], 'ocr_text paddle engine model not found ppocr_ch`; ocr_text paddle engine model not found nope`; ocr_text paddle engine model not found nope`; ocr_text paddle engine model not found ppocr_ch`; ocr_text paddle engine model not found ppocr_ch`')
later([[(async () => { var c = C(2, 1, c => c.fillRect(0, 0, 1, 1)), d = await c.copy(); d.clearRect(0, 0, 2, 1); return [P(c), P(d)] })()]], '["000000ff 00000000","00000000 00000000"]')
later([[(async () => { var i = new Image(), c = C(4, 1); i.src = createCanvas(3, 1); await new Promise(z => i.onload = z); c.drawImage(i, 0, 0); return [i.complete, i.width] })()]], '[true,3]')
-- many canvases: the pixels are given back
eq(ev [[for (var i = 0; i < 300; i++) { var k = createCanvas(256, 256); k.getContext('2d').fillRect(0, 0, 9, 9); k.dispose() } 'done']], 'done', 'many canvases')
-- wild numbers
own([[(c => { var n = [NaN, Infinity, -Infinity, 1e300, -1e300, 1e9, -1e9, 0]; n.forEach(a => n.forEach(b => { c.beginPath(); c.moveTo(a, b); c.lineTo(b, 1); c.arc(a, b, Math.abs(a), 0, b); c.bezierCurveTo(a, b, 1, 1, b, a); c.rect(a, 0, b, 3); c.lineWidth = Math.abs(a); c.setLineDash([3, 1]); c.fill(); c.stroke(); c.fillRect(a, b, b, a); c.shadowBlur = Math.abs(b); c.shadowColor = 'red'; c.strokeRect(a, b, 3, 3); c.shadowColor = 'transparent'; c.drawImage(c.canvas, a, b, b, a); c.getImageData(1, 1, 1, 1) })); return 'alive' })(C(4, 4))]], 'alive')
eq(ev [[(function () { var x = createCanvas(4, 4).getContext('2d'), t = Object.prototype.toString; return [t.call(new Path2D()), t.call(x.createLinearGradient(0, 0, 1, 1)), t.call(x.createPattern(createCanvas(2, 2), 'repeat'))].join() })()]], '[object Path2D],[object CanvasGradient],[object CanvasPattern]', 'tags')      -- asked 28 Dec 2026
c:release()
