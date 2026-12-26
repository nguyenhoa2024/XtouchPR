// Registers require('canvas') and its globals (names, typeof and length as the original listed them on 2026-12-26). jscanvas.js is loaded at the first use.
var m = internal.modules;
m.names.push('canvas'); m.sourceOf['canvas'] = 'jscanvas'; m.pick['canvas'] = function (whole) { return whole.canvas; };
['createCanvas', 'createImageData', 'loadImage', 'Canvas', 'CanvasRenderingContext2D', 'CanvasGradient', 'CanvasPattern', 'Path2D', 'Image', 'ImageData', 'registerFont', 'deregisterAllFonts'].forEach(function (name) {
  m.lazy(name, function () { return internal.builtin('canvas')[name]; });
});
m.lazy('loadCanvas', function () { return internal.builtin('jscanvas').loadCanvas; });
