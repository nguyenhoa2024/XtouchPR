-- `canvas` in jscore contexts. The first part: expression, then what the original (XXTouch 1.3.8-20261225) answered on 2026-12-26 on an iPhone; pixels are rrggbbaa, rows separated by |. "~" marks a promise.
-- What differs from the original is not in this list; it is in docs/ORIGINAL-20261225.md, "jscore". Text and PNG need iOS and are not tested here.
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
D(4, 4, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 1, 1, 1) }).canvas, 'repeat'); c.fillRect(0, 0, 4, 4) })
=> 00000000 0000ffff 00000000 0000ffff | ff0000ff 00000000 ff0000ff 00000000 | 00000000 0000ffff 00000000 0000ffff | ff0000ff 00000000 ff0000ff 00000000
D(4, 4, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 1, 1, 1) }).canvas, 'no-repeat'); c.fillRect(0, 0, 4, 4) })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 0000ffff 00000000 00000000 | ff0000ff 00000000 00000000 00000000
D(4, 4, c => { c.fillStyle = c.createPattern(C(2, 2, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'blue'; p.fillRect(1, 1, 1, 1) }).canvas, 'repeat-x'); c.fillRect(0, 0, 4, 4) })
=> 00000000 00000000 00000000 00000000 | 00000000 00000000 00000000 00000000 | 00000000 0000ffff 00000000 0000ffff | ff0000ff 00000000 ff0000ff 00000000
D(3, 2, c => c.drawImage(C(2, 2, p => { p.fillStyle = '#c86432'; p.fillRect(0, 0, 1, 1); p.fillStyle = 'rgba(0,0,255,0.5)'; p.fillRect(1, 1, 1, 1) }).canvas, 1, 0))
=> 00000000 c86432ff 00000000 | 00000000 00000000 0000ff80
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
D(2, 1, c => { c.fillStyle = c.createLinearGradient(0, 0, 2, 0); c.fillRect(0, 0, 2, 1) })
=> 00000000 00000000
D(2, 1, c => { var g = c.createLinearGradient(0, 0, 2, 0); g.addColorStop(0, 'red'); c.fillStyle = g; c.fillRect(0, 0, 2, 1) })
=> ff0000ff ff0000ff
D(4, 4, c => { c.globalCompositeOperation = 'copy'; c.fillStyle = 'red'; c.fillRect(0, 0, 1, 1); c.fillStyle = 'blue'; c.fillRect(1, 1, 2, 2) })
=> ff0000ff 00000000 00000000 00000000 | 00000000 0000ffff 0000ffff 00000000 | 00000000 0000ffff 0000ffff 00000000 | 00000000 00000000 00000000 00000000
D(4, 1, c => { c.fillRect(0, 0, 4, 1); c.globalCompositeOperation = 'source-in'; c.drawImage(C(2, 1, p => { p.fillStyle = 'red'; p.fillRect(0, 0, 1, 1) }).canvas, 1, 0) })
=> 000000ff ff0000ff 00000000 000000ff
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
~ (c => c.binarize().then(r => [r === c, S(r), P(c)]))(C(2, 1, c => { c.fillStyle = 'white'; c.fillRect(0, 0, 1, 1) }))
=> [false,"undefined","ffffffff 00000000"]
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
]===]
local list = {} for q, a in observed:gmatch('([^\n]+)\n=> ([^\n]*)') do list[#list + 1] = {q, a} end
eq(#list, 437, 'number of observed answers')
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
  local names = {ctx = [[fillStyle:gs strokeStyle:gs createLinearGradient()0 createRadialGradient()0 createPattern()0 lineWidth:gs globalAlpha:gs lineCap:gs lineJoin:gs miterLimit:gs globalCompositeOperation:gs textAlign:gs textBaseline:gs shadowColor:gs shadowBlur:gs shadowOffsetX:gs shadowOffsetY:gs lineDashOffset:gs imageSmoothingEnabled:gs imageSmoothingQuality:gs font:gs beginPath()0 closePath()0 moveTo()0 lineTo()0 rect()0 clip()0 arc()0 ellipse()0 arcTo()0 quadraticCurveTo()0 bezierCurveTo()0 fill()0 stroke()0 isPointInPath()0 isPointInStroke()0 fillRect()0 strokeRect()0 clearRect()0 drawImage()0 fillText()0 strokeText()0 setLineDash()0 getLineDash()0 measureText()0 save()0 restore()0 scale()0 rotate()0 translate()0 transform()0 setTransform()0 resetTransform()0 getTransform()0 createImageData()0 getImageData()0 putImageData()0 addPage()0 beginTag()0 getPixelColor()0 setPixelColor()0 replaceColor()0 binarize()0 toMatrix()0 qrDecode()0 scanCode()0 dmOCR()0 dmFindStr()0 findColor()0 matchColors()0 appleOCR()0 drawImagePromise()0 canvas:object]], canvas = [[width:gs height:gs type:g stride:g getContext()1 dispose()0 toBuffer()0 toBufferPromise()0 toDataURL()3 toDataURLPromise()0 createPNGStream()1 createJPEGStream()1 createPDFStream()1]]}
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
-- gradients: exact here, the original's are up to 7 of 255 away
own([[D(4, 1, c => { var g = c.createLinearGradient(0, 0, 4, 0); g.addColorStop(0, 'black'); g.addColorStop(1, 'white'); c.fillStyle = g; c.fillRect(0, 0, 4, 1) })]], '202020ff 606060ff 9f9f9fff dfdfdfff')
-- getTransform: the matrix that was set (there: other signs)
own([[(c => { c.translate(1, 2); c.scale(2, 3); var m = c.getTransform(); c.resetTransform(); c.setTransform(m); return c.getTransform() })(C(1, 1))]], '{"a":2,"b":0,"c":0,"d":3,"e":1,"f":2}')
own([[(c => { c.beginPath(); c.rect(0, 0, 1, 2); c.clip(); c.save(); c.beginPath(); c.rect(0, 0, 2, 1); c.clip(); c.fillStyle = 'red'; c.fillRect(0, 0, 2, 2); c.restore(); c.fillStyle = 'blue'; c.fillRect(0, 1, 2, 1); return P(c) })(C(2, 2))]], 'ff0000ff 00000000 | 0000ffff 00000000')
-- not done: a clear error
own([[createCanvas(2, 2, 'pdf')]], 'THROW Error: canvas: a PDF canvas is not implemented [ERR_METHOD_NOT_IMPLEMENTED]')
own([[createCanvas(2, 2).createPDFStream()]], 'THROW Error: canvas: createPDFStream is not implemented [ERR_METHOD_NOT_IMPLEMENTED]')
own([[C(2, 2).addPage()]], 'THROW Error: only PDF canvases support addPage')
own([[registerFont('/nonexistent.ttf')]], 'THROW TypeError: Invalid font path')
if ev 'typeof process === "object" && process.platform' ~= 'ios' and ev [[try { C(1, 1).measureText('H'); 1 } catch (e) { e.message }]] ~= '1' then
  own([[C(8, 8).fillText('H', 0, 8)]], 'THROW Error: canvas: text drawing on this system is not implemented [ERR_METHOD_NOT_IMPLEMENTED]')
end
own([[(c => { c.canvas.dispose(); c.fillRect(0, 0, 1, 1) })(C(2, 2))]], 'THROW Error: the canvas is gone')
later([[(async () => { var c = C(2, 1, c => c.fillRect(0, 0, 1, 1)), d = await c.copy(); d.clearRect(0, 0, 2, 1); return [P(c), P(d)] })()]], '["000000ff 00000000","00000000 00000000"]')
later([[(async () => { var i = new Image(), c = C(4, 1); i.src = createCanvas(3, 1); await new Promise(z => i.onload = z); c.drawImage(i, 0, 0); return [i.complete, i.width] })()]], '[true,3]')
-- many canvases: the pixels are given back
eq(ev [[for (var i = 0; i < 300; i++) { var k = createCanvas(256, 256); k.getContext('2d').fillRect(0, 0, 9, 9); k.dispose() } 'done']], 'done', 'many canvases')
-- wild numbers
own([[(c => { var n = [NaN, Infinity, -Infinity, 1e300, -1e300, 1e9, -1e9, 0]; n.forEach(a => n.forEach(b => { c.beginPath(); c.moveTo(a, b); c.lineTo(b, 1); c.arc(a, b, Math.abs(a), 0, b); c.bezierCurveTo(a, b, 1, 1, b, a); c.rect(a, 0, b, 3); c.lineWidth = Math.abs(a); c.setLineDash([3, 1]); c.fill(); c.stroke(); c.fillRect(a, b, b, a); c.shadowBlur = Math.abs(b); c.shadowColor = 'red'; c.strokeRect(a, b, 3, 3); c.shadowColor = 'transparent'; c.drawImage(c.canvas, a, b, b, a); c.getImageData(1, 1, 1, 1) })); return 'alive' })(C(4, 4))]], 'alive')
c:release()
