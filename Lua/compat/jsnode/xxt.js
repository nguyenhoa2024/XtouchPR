// The xxt modules of a jscore context: image, screen, touch, key, plist, sys, app, device, pasteboard (also require('xxt:<name>')), procDict, proc_*, alert/confirm/prompt. XtouchPR's own code.
// Member names, typeof and length are the ones the original listed on 2026-12-26 (docs/ORIGINAL-20261225.md, "jscore"). Every member is the function of the same name of the script's Lua module,
// called through host.more.lua (Lua/compat/ffi_jsmore.lua). Seen on the original with one call each (the rest follows the same rule per module and is NOT verified): sys, app, device, pasteboard
// answer at once; screen.size/orientation/init* at once, the other screen members, touch, key, image.load_*, proc_*, procDict and sys.msleep answer a Promise; plist.<x>Sync answers
// [value, null] or [null, message], plist.<x> a Promise of the value; app members answer null for a wrong argument; sys.ctlbyname answers a Buffer.
// An image object of the script is a canvas context (jscanvas.js), as in the original. Different from the original: its plist.dump writes a whole
// JavaScript number as <real>1</real>; here it is what the script's plist.dump writes for the Lua number (<integer>1</integer>). Arguments: numbers, strings, booleans, null, arrays, plain
// objects (Lua tables), Buffers and typed arrays (Lua strings), objects of the script handed out before. Answers: nothing -> undefined, one value -> that value, several -> an array of them.
// A Lua string that is not UTF-8 arrives as a Buffer; userdata and functions of the script (not an image) arrive as an object whose methods call the Lua methods of the same name.
var more = internal.host.more, Buffer = internal.require('buffer').Buffer, coded = internal.coded;
var ids = new WeakMap(), registry = typeof FinalizationRegistry === 'function' ? new FinalizationRegistry(function (id) { try { more.lua('$f', '', '[' + id + ']'); } catch (e) { /* the script is over */ } }) : null;
function pack(v, depth) {
  if (v === undefined || v === null) return null;
  var t = typeof v;
  if (t === 'number' || t === 'string' || t === 'boolean') return v;
  if (t === 'bigint') return Number(v);
  if (ids.has(v)) return { $h: ids.get(v) };
  if (t === 'function' || t === 'symbol') throw coded(TypeError, 'ERR_INVALID_ARG_TYPE', 'A ' + t + ' cannot be given to a function of the script');
  if (depth > 64) throw new RangeError('The value is nested too deeply (or contains itself)');
  if (ArrayBuffer.isView(v)) return { $b: Buffer.from(v.buffer, v.byteOffset, v.byteLength).toString('hex') };
  if (v instanceof ArrayBuffer) return { $b: Buffer.from(v).toString('hex') };
  if (Array.isArray(v)) return v.map(function (x) { return pack(x, depth + 1); });
  var out = {};
  Object.keys(v).forEach(function (k) { out[k] = pack(v[k], depth + 1); });
  return out;
}
function handle(id, type) {
  var methods = Object.create(null), own = { __handle: id, __type: type, toString: function () { return '[object ' + type + ']'; } }, proxy;
  own.__get = function (name) { return call('$g', String(name), [proxy]); };
  own.__release = function () { if (registry) registry.unregister(own); try { more.lua('$f', '', '[' + id + ']'); } catch (e) { /* the script is over */ } };
  var traps = {
    get: function (t, p) {
      if (typeof p === 'symbol') return p === Symbol.toStringTag ? type : undefined;
      if (p in own) return own[p];
      if (p === 'then' || p === 'toJSON' || p === 'constructor' || p === 'inspect') return undefined;
      return methods[p] || (methods[p] = function () { return call('$m', p, [proxy].concat(Array.prototype.slice.call(arguments))); });
    },
    has: function (t, p) { return p in own; }, ownKeys: function () { return []; }, set: function () { return false; }
  };
  if (type === 'function') traps.apply = function (t, self, args) { return call('$c', '', [proxy].concat(args)); };
  proxy = new Proxy(type === 'function' ? function () {} : {}, traps);
  ids.set(proxy, id);
  if (registry) registry.register(proxy, id, own);
  return proxy;
}
// jscanvas.js: an image object of the script is a canvas context here. hold: `owner` keeps the image number `id` until it is collected or drop(owner, id); name: another object that stands for the same image.
exports.hold = function (owner, id) { ids.set(owner, id); if (registry) registry.register(owner, id, owner); };
exports.name = function (o, id) { ids.set(o, id); };
exports.drop = function (owner, id) {
  if (!id) return;
  if (registry) registry.unregister(owner);
  if (ids.get(owner) === id) ids.delete(owner); else if (registry) registry.register(owner, ids.get(owner), owner);
  try { more.lua('$f', '', '[' + id + ']'); } catch (e) { /* the script is over */ }
};
function unpack(v) {
  if (v === null || typeof v !== 'object') return v;
  if (Array.isArray(v)) { for (var i = 0; i < v.length; i++) v[i] = unpack(v[i]); return v; }
  if (typeof v.$b === 'string') return Buffer.from(v.$b, 'hex');
  if (typeof v.$h === 'number') return (v.$t === 'image_object' && internal.builtin('jscanvas').fromId(v.$h)) || handle(v.$h, String(v.$t));
  Object.keys(v).forEach(function (k) { v[k] = unpack(v[k]); });
  return v;
}
function call(target, name, args, bare) {                                   // bare: an object of the script as its number
  var text, list = [];
  for (var i = 0; i < args.length; i++) list.push(pack(args[i], 0));
  try { text = more.lua(target, name, JSON.stringify(list)); } catch (e) { throw typeof e === 'string' ? new Error(e) : e; }
  if (bare) { var one = JSON.parse(text); return one.length === 1 && one[0] && typeof one[0].$h === 'number' ? one[0].$h : one; }
  var r = unpack(JSON.parse(text));
  return r.length === 0 ? undefined : r.length === 1 ? (r[0] === null ? undefined : r[0]) : r;
}
function snake(name) { return name.replace(/[A-Z]/g, function (c) { return '_' + c.toLowerCase(); }); }
function fn(name, length, run) { Object.defineProperty(run, 'name', { value: name }); Object.defineProperty(run, 'length', { value: length }); return run; }
function bound(target, luaName, name, length) { return fn(name, length, function () { return call(target, luaName, Array.prototype.slice.call(arguments)); }); }
// "name" or "name/length" ("name=luaName" when the Lua function has another name than the snake_case of `name`)
function make(target, list, into) {
  list.split(' ').forEach(function (item) {
    var m = /^([^\/=]+)(?:=([^\/]+))?(?:\/(\d+))?$/.exec(item);
    into[m[1]] = bound(target, m[2] || snake(m[1]), m[1], m[3] ? Number(m[3]) : 0);
  });
  return into;
}
function later(sync) { return fn(sync.name, sync.length, function () { var args = arguments, self = this; return new Promise(function (resolve) { resolve(sync.apply(self, args)); }); }); }
function allLater(o, names) { (names || Object.keys(o)).forEach(function (n) { if (typeof o[n] === 'function') o[n] = later(o[n]); }); return o; }

exports.image = {};
['load_file', 'load_data'].forEach(function (n) {
  exports.image[n] = fn(n, 1, function () {
    var args = Array.prototype.slice.call(arguments);
    return new Promise(function (resolve) { var r = call('image', n, args); if (Array.isArray(r)) r = r[0]; if (r === undefined || r === null) throw new Error('Failed to load image'); resolve(r); });
  });
});

var screen = make('screen', 'init/1 init_home_on_bottom init_home_on_right init_home_on_left init_home_on_top', {});
screen.ORIENTATION_HOME_ON_BOTTOM = 0; screen.ORIENTATION_HOME_ON_RIGHT = 1; screen.ORIENTATION_HOME_ON_LEFT = 2; screen.ORIENTATION_HOME_ON_TOP = 3;
make('screen', 'orientation keep unkeep image ocr_text/6 find_image/6 find_color is_colors is_color', screen);
['init', 'init_home_on_bottom', 'init_home_on_right', 'init_home_on_left', 'init_home_on_top', 'keep', 'unkeep'].forEach(function (n) {          // they answer nothing in JavaScript
  var run = screen[n]; screen[n] = fn(n, run.length, function () { run.apply(null, arguments); });
});
// What the newest original answers (29 Dec 2026). No list of points: false; an empty list or points that are no three numbers: true, there is nothing to compare; nothing found: null.
var isColors = screen.is_colors, findColor = screen.find_color, findImage = screen.find_image;
['is_colors', 'is_color'].forEach(function (n) {
  screen[n] = fn(n, 0, function (list, like) {
    if (!Array.isArray(list) || (like !== undefined && like !== null && typeof like !== 'number')) return false;
    var points = list.filter(function (p) { return Array.isArray(p) && p.length >= 3 && p.every(function (v) { return typeof v === 'number'; }); });
    return points.length ? isColors.apply(null, [points].concat(Array.prototype.slice.call(arguments, 1))) : true;
  });
});
screen.find_color = fn('find_color', 0, function (what) {
  if (typeof what !== 'number' && (typeof what !== 'object' || what === null || (Array.isArray(what) && !what.length))) return null;
  try { var r = findColor.apply(null, arguments); } catch (e) { if (/^bad argument/.test(e.message)) return null; throw e; }
  return Array.isArray(r) && r.length === 2 && r[0] === -1 && r[1] === -1 ? null : r;
});
screen.find_image = fn('find_image', 6, function (image) {
  if (image === undefined || image === null) throw new Error("screen.find_image ':find_image' need template image");
  if (typeof image !== 'string' && !ids.has(image) && !ArrayBuffer.isView(image)) throw new Error("screen.find_image ':find_image' invalid template image");
  return findImage.apply(null, arguments);
});
screen.captureCanvas = later(fn('captureCanvas', 0, function () { return screen.captureCanvasSync.apply(screen, arguments); }));
screen.captureCanvasSync = fn('captureCanvasSync', 0, function () {        // observed: left, top, right, bottom in any order, the last ones included, no number is 0; fewer than four is the whole screen
  var a = Array.prototype.slice.call(arguments, 0, 4).map(function (v) { return Math.min(Math.max(Math.trunc(Number(v)) || 0, 0), 0xffff); });
  var r = call('screen', 'image', a.length === 4 ? [Math.min(a[0], a[2]), Math.min(a[1], a[3]), Math.max(a[0], a[2]), Math.max(a[1], a[3])] : []); if (Array.isArray(r) && !r[0]) throw new Error(String(r[1]));
  if (!r || !r.canvas) throw new Error('Failed to capture the screen');
  delete r.canvas.rotate90; return r.canvas;
});
make('screen', 'size', screen);
Object.defineProperty(screen, 'orient', { get: function () { var v; try { v = call('screen', 'current_init_orien', []); } catch (e) { v = 0; } return typeof v === 'number' ? v : 0; }, enumerable: true, configurable: true });
allLater(screen, ['keep', 'image', 'ocr_text', 'find_image', 'find_color', 'is_colors', 'is_color']);
exports.screen = screen;

exports.touch = allLater(make('touch', 'down move up setMode/1 setAccuracy/1 sendMulti/1 tap/4', {}));
exports.key = allLater(make('key', 'down/2 up/2 press/2', {}));

var plist = {};
[['read', 'read'], ['write', 'write'], ['load', 'load'], ['dump', 'dump'], ['dataConvert', 'data_convert']].forEach(function (pair) {
  var n = pair[0], run = function (name, args) {                         // [value, null] or [null, message]; messages as observed on 2026-12-28
    if (n === 'dump' && (typeof args[0] !== 'object' || args[0] === null)) return [null, 'plist.' + name + ': root must be Array or Object'];
    try { var r = call('plist', pair[1], args); } catch (e) { return [null, 'plist.' + name + ': ' + e.message]; }
    if (Array.isArray(r) && r.length === 2 && (r[0] === null || r[0] === false) && typeof r[1] === 'string')
      return [null, 'plist.' + name + ': ' + (n === 'read' && /file not found/.test(r[1]) ? 'read file failed' : r[1].replace(/^plist\.\w+: /, ''))];
    if (r === undefined && n === 'load') return [null, 'plist.' + name + ': The data couldn\u2019t be read because it isn\u2019t in the correct format.'];
    if ((n === 'dataConvert' || n === 'dump') && Buffer.isBuffer(r)) r = r.buffer.slice(r.byteOffset, r.byteOffset + r.byteLength);
    if (r === false && n === 'write') return [false, 'plist.' + name + ': write file failed'];
    return [r === undefined ? null : r, null];
  };
  plist[n + 'Sync'] = fn(n + 'Sync', 0, function () { return run(n + 'Sync', Array.prototype.slice.call(arguments)); });
  plist[n] = fn(n, 0, function () { var args = Array.prototype.slice.call(arguments); return new Promise(function (resolve) { var r = run(n, args); if (r[1] !== null) throw new Error(r[1]); resolve(r[0]); }); });
});
plist = { readSync: plist.readSync, writeSync: plist.writeSync, loadSync: plist.loadSync, dumpSync: plist.dumpSync, dataConvertSync: plist.dataConvertSync, read: plist.read, write: plist.write, load: plist.load,
  dump: plist.dump, dataConvert: plist.dataConvert };
exports.plist = plist;

var sys = make('sys', 'log version xtversion cfversion mtime ctlbyname MGCopyAnswer=MGCopyAnswer mgcopyanswer toast msleep/1 port', {}), ctlbyname = sys.ctlbyname;
sys.ctlbyname = fn('ctlbyname', 0, function (name) { if (typeof name !== 'string') throw new Error('name must be a string'); var v = ctlbyname.apply(null, arguments); if (v === undefined || Array.isArray(v) && (v[0] === null || v[0] === undefined)) throw new Error('sysctlbyname failed'); return typeof v === 'string' ? Buffer.from(v, 'utf8') : v; });
sys.msleep = fn('msleep', 1, function (ms) { return new Promise(function (resolve) { internal.timers.setTimeout(function () { resolve(); }, Number(ms) || 0); }); });
['MGCopyAnswer', 'mgcopyanswer'].forEach(function (n) { var run = sys[n]; sys[n] = fn(n, run.length, function () { var v = run.apply(null, arguments); return v === undefined ? null : v; }); });
exports.sys = sys;

var NOTHING = { is_running: false, pid_for_bid: 0 };                          // the answer for an application that is not named by a text
var app = make('app', 'bundlePath bundle_path dataPath data_path groupInfo group_info pluginInfo plugin_info localizedName localized_name teamId team_id entitlements type idfv ' +
  'iconData=png_data_for_bid icon_data=png_data_for_bid launch run kill close isRunning is_running quit pidForBid pid_for_bid bidForPid bid_for_pid infoForPid info_for_pid stateForPid state_for_pid ' +
  'nowPlayingBid now_playing_bid usedMemory used_memory frontBid front_bid frontPid front_pid openUrl open_url bundles allProcs all_procs lsof setBadge set_badge popBanner pop_banner', {});
Object.keys(app).forEach(function (n) { var run = app[n], own = snake(n); app[n] = fn(n, 0, function (bid) {
  if (own in NOTHING && typeof bid !== 'string') return NOTHING[own];
  if (/^(data|bundle)_path$/.test(own) && typeof bid !== 'string') return null;
  try { var r = run.apply(null, arguments); } catch (e) { if (/^bad argument/.test(e.message)) return null; throw e; }
  if (Array.isArray(r) && r.length === 2 && (r[0] === null || r[0] === undefined)) r = null;                 // the script's nil, message is null here
  if (/^(localized|bundlePath|bundle_path|data|team|entitlements|icon|infoFor|info_for|bidFor|bid_for)/.test(n) && r === undefined) r = null;
  if (/^info/.test(n) && Array.isArray(r) && !r.length) r = null;
  if (/^(group|entitlements)/.test(n) && Array.isArray(r) && !r.length) r = {};
  return r; }); });
exports.app = app;

var device = make('device', 'resetIdle reset_idle lockScreen lock_screen unlockScreen unlock_screen isScreenLocked is_screen_locked frontOrientation=front_orien front_orien lockOrientation=lock_orien lock_orien ' +
  'unlockOrientation=unlock_orien unlock_orien isOrientationLocked=is_orien_locked is_orien_locked vibrate playSound play_sound stopSound stop_sound muteOn mute_on muteOff mute_off isMuteOn is_mute_on ' +
  'pressHome=home_tap press_home=home_tap homeTap home_tap doublePressHome=home_double_tap double_press_home=home_double_tap homeDoubleTap home_double_tap type name setName set_name serialNumber serial_number ' +
  'udid ecid chipid imei wifiMac wifi_mac bluetoothMac bluetooth_mac batteryLevel battery_level batteryState battery_state setBrightness set_brightness getBrightness=brightness brightness', {});
device.setAutoBrightnessEnabled = fn('setAutoBrightnessEnabled', 0, function (on) { return call('device', on ? 'auto_brightness_on' : 'auto_brightness_off', []); });
make('device', 'auto_brightness_on auto_brightness_off isAutoBrightnessEnabled=is_auto_brightness_on is_auto_brightness_on setVolume set_volume getVolume=volume volume wifiOn wifi_on wifiOff wifi_off isWifiOn is_wifi_on ' +
  'bluetoothOn bluetooth_on bluetoothOff bluetooth_off isBluetoothOn is_bluetooth_on dataOn data_on dataOff data_off isDataOn is_data_on airplaneModeOn airplane_mode_on airplaneModeOff airplane_mode_off ' +
  'isAirplaneModeOn=is_airplane_on is_airplane_mode_on=is_airplane_on vpnOn vpn_on vpnOff vpn_off vpnStatus vpn_status isVpnOn is_vpn_on startScanWifi start_scan_wifi listScannedWifi list_scanned_wifi ' +
  'wifiOperationInfo wifi_operation_info startJoinWifi start_join_wifi disconnectWifi disconnect_wifi forgetWifi forget_wifi wifiInfo wifi_info reduceMotionOn reduce_motion_on reduceMotionOff reduce_motion_off ' +
  'isReduceMotionOn is_reduce_motion_on reduceMotionSlideOn reduce_motion_slide_on reduceMotionSlideOff reduce_motion_slide_off isReduceMotionSlideOn is_reduce_motion_slide_on assistiveTouchOn assistive_touch_on ' +
  'assistiveTouchOff assistive_touch_off isAssistiveTouchOn is_assistive_touch_on setAutolockTime set_autolock_time changeResolution change_resolution resetResolution reset_resolution ifaddrs ' +
  'join_wifi/3 joinWifi/3 scan_wifi/1 scanWifi/1', device);
['isVpnOn', 'is_vpn_on', 'vpnStatus', 'vpn_status'].forEach(function (n) {        // the script's `on, text` is one object here
  device[n] = fn(n, 0, function () { var r = [].concat(call('device', 'is_vpn_on', [])); return { connected: r[0] === true, status: typeof r[1] === 'string' ? r[1] : '' }; });
});
exports.device = device;

exports.pasteboard = make('pasteboard', 'write writeItems write_items read types dump clear', {});

exports.procDict = allLater(make('_G', 'queuePushBack=proc_queue_push_back queuePush=proc_queue_push queuePushFront=proc_queue_push_front queuePopFront=proc_queue_pop_front queuePop=proc_queue_pop ' +
  'queuePopBack=proc_queue_pop_back queuePopValue=proc_queue_pop_value queueCountValue=proc_queue_count_value queueClear=proc_queue_clear queueRead=proc_queue_read put=proc_put get=proc_get run=proc_dict_run', {}));
exports.globals = allLater(make('_G', 'proc_put proc_get proc_queue_push proc_queue_push_back proc_queue_push_front proc_queue_pop proc_queue_pop_front proc_queue_pop_back proc_queue_pop_value proc_queue_count_value ' +
  'proc_queue_clear proc_queue_read proc_dict_run', {}));
// The dialogs of a browser on sys.alert and sys.input_box of the script: alert(text); confirm(text) -> true for OK; prompt(text, default) -> the text, null when cancelled.
function show(v) { return v === undefined ? '' : String(v); }
exports.globals.alert = fn('alert', 0, function (message) { call('sys', 'alert', [show(message)]); });
exports.globals.confirm = fn('confirm', 0, function (message) { var r = call('sys', 'alert', [show(message), 0, '', 'Cancel', 'OK']); return (Array.isArray(r) ? r[0] : r) === 1; });
exports.globals.prompt = fn('prompt', 0, function (message, value) {
  var r = call('sys', 'input_box', ['', show(message), '', show(value), 'Cancel', 'OK']);
  if (!Array.isArray(r)) return typeof r === 'string' ? r : null;
  return r[1] === 1 && typeof r[0] === 'string' ? r[0] : null;
});
exports.value = function (name) { try { return call('_G', name, []); } catch (e) { return undefined; } };          // a global of the script that is not a function (the path constants)
exports.call = call;
