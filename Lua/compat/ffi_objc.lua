-- require 'objc': the Objective-C runtime through ffi. Called with (ffi, natives); `natives.object(value)` -> object and `natives.value(object)` -> value for strings, numbers, data, dates, lists and dictionaries.
-- The names are those of the original's module. How its functions take arguments is not documented; here they follow luapower/objc (https://luapower.com/objc, public domain), whose names they share:
--   objc.NSString:stringWithUTF8String('x')     a class is a field of the module; ':' in a selector is '_', the last one may be left out
--   obj:setObject_forKey(v, k)                  Lua strings, numbers, booleans and tables become objects where a method wants an object, a string becomes a selector where it wants one, a function a block
-- Results are not converted (objc.tolua does that) and nothing is retained or released for the script; autoreleasepool and objc_release are there for long loops.
local ffi, N = ...
local C, cast, new, istype = ffi.C, ffi.cast, ffi.new, ffi.istype
local int_to_pointer, pointer_to_int = int_to_pointer, pointer_to_int
local type, tostring, select, pcall, error, next, setmetatable, rawset, ipairs, unpack, concat = type, tostring, select, pcall, error, next, setmetatable, rawset, ipairs, table.unpack, table.concat

for _, d in ipairs {
  'typedef signed char BOOL;', 'typedef struct objc_class *Class;', 'typedef struct objc_object *id;', 'typedef struct objc_selector *SEL;', 'typedef struct objc_method *Method;', 'typedef struct objc_ivar *Ivar;',
  'typedef struct objc_property *objc_property_t;', 'typedef void (*IMP)(void);', 'struct objc_class { Class isa; };', 'struct objc_object { Class isa; };', 'struct objc_method { void *opaque; };', 'struct objc_ivar { void *opaque; };', 'struct objc_property { void *opaque; };',
  'typedef double CGFloat;', 'typedef long NSInteger;', 'typedef unsigned long NSUInteger;', 'struct CGPoint { double x, y; };', 'struct CGSize { double width, height; };', 'struct CGVector { double dx, dy; };',
  'struct CGRect { struct CGPoint origin; struct CGSize size; };', 'struct _NSRange { unsigned long location, length; };', 'struct UIEdgeInsets { double top, left, bottom, right; };', 'struct UIOffset { double horizontal, vertical; };',
  'struct CGAffineTransform { double a, b, c, d, tx, ty; };', 'struct NSDirectionalEdgeInsets { double top, leading, bottom, trailing; };',
  'typedef struct CGPoint CGPoint;', 'typedef struct CGSize CGSize;', 'typedef struct CGRect CGRect;', 'typedef struct CGVector CGVector;', 'typedef struct _NSRange NSRange;', 'typedef struct UIEdgeInsets UIEdgeInsets;', 'typedef struct CGAffineTransform CGAffineTransform;',
  'Class objc_getClass(const char *name);', 'Class *objc_copyClassList(unsigned int *count);', 'Class objc_allocateClassPair(Class super, const char *name, size_t extra);', 'void objc_registerClassPair(Class c);',
  'Class object_getClass(id o);', 'const char *class_getName(Class c);', 'Class class_getSuperclass(Class c);', 'BOOL class_isMetaClass(Class c);', 'Method class_getInstanceMethod(Class c, SEL s);', 'BOOL class_respondsToSelector(Class c, SEL s);',
  'Method *class_copyMethodList(Class c, unsigned int *count);', 'Ivar *class_copyIvarList(Class c, unsigned int *count);', 'Ivar class_getInstanceVariable(Class c, const char *name);', 'objc_property_t *class_copyPropertyList(Class c, unsigned int *count);',
  'objc_property_t class_getProperty(Class c, const char *name);', 'BOOL class_addMethod(Class c, SEL s, IMP f, const char *types);', 'IMP class_replaceMethod(Class c, SEL s, IMP f, const char *types);', 'SEL sel_registerName(const char *name);', 'const char *sel_getName(SEL s);',
  'SEL method_getName(Method m);', 'const char *method_getTypeEncoding(Method m);', 'IMP method_getImplementation(Method m);', 'const char *ivar_getName(Ivar v);', 'const char *ivar_getTypeEncoding(Ivar v);', 'long ivar_getOffset(Ivar v);',
  'const char *property_getName(objc_property_t p);', 'const char *property_getAttributes(objc_property_t p);', 'void objc_msgSend(void);', 'void free(void *p);' } do pcall(ffi.cdef, d) end      -- the script may have declared some already

local objc = {}
local id_t, class_t, sel_t, uint_t = ffi.typeof 'id', ffi.typeof 'Class', ffi.typeof 'SEL', ffi.typeof 'unsigned int[1]'
local function address(p) return ffi.tonumber(cast('intptr_t', p)) end
local function light(p) return int_to_pointer(address(p)) end
local function present(p) if p ~= nil and address(p) ~= 0 then return p end end                     -- NULL -> nil
local function text(p) p = present(p) return p and ffi.string(p) end
local function is(ct, v) return type(v) == 'userdata' and istype(ct, v) end
local function selector(s) if is(sel_t, s) then return s end if type(s) ~= 'string' then error('selector expected, got ' .. type(s), 3) end return C.sel_registerName(s) end
local function class_of(o) return C.object_getClass(cast(id_t, o)) end
local function to_class(v)                                                                           -- class name, Class or object
  if type(v) == 'string' then return present(C.objc_getClass(v)) or error('no class ' .. v, 3) end
  if is(class_t, v) then return v end
  if is(id_t, v) then local c = class_of(v) return C.class_isMetaClass(c) ~= 0 and cast(class_t, v) or c end
  error('class or object expected, got ' .. type(v), 3)
end
local function lister(copy)                                                                          -- iterator over a copied C list
  return function(c, wrap)
    local n = new(uint_t) local list, t, i = copy(c, n), {}, 0
    for k = 0, ffi.tonumber(n[0]) - 1 do t[k + 1] = list[k] end if present(list) then C.free(list) end
    return function() i = i + 1 return t[i] end
  end
end

-- ---------- type encodings ----------
local BASIC = { c = 'signed char', i = 'int', s = 'short', l = 'int', q = 'long long', C = 'unsigned char', I = 'unsigned int', S = 'unsigned short', L = 'unsigned int', Q = 'unsigned long long', f = 'float', d = 'double', B = 'bool', v = 'void',
  ['*'] = 'const char *', ['#'] = 'Class', [':'] = 'SEL', ['?'] = 'void' }
local structs = {}
local parse
local function struct(s, i, close)                                                                   -- at '{' or '(' -> C type, next position
  local kind, name, body = s:sub(i, i) == '{' and 'struct' or 'union', s:match('^([^=})]*)', i + 1) local j = i + 1 + #name
  local fields = {}
  if s:sub(j, j) == '=' then j = j + 1
    while s:sub(j, j) ~= close do
      local field if s:sub(j, j) == '"' then field, j = s:match('^"([^"]*)"()', j) end
      local t t, j = parse(s, j) fields[#fields + 1] = { t, field and field ~= '' and field:gsub('%W', '_') or 'f' .. (#fields + 1) }
      if j > #s + 1 then error('bad type encoding ' .. s) end
    end
  end
  local tag = name:match('^[%a_][%w_]*$') if tag and pcall(ffi.sizeof, kind .. ' ' .. tag) then return kind .. ' ' .. tag, j + 1 end
  local key = s:sub(i, j) if structs[key] then return structs[key], j + 1 end
  tag = tag or '_objc_anon_' .. tostring(#structs + 1)
  if #fields == 0 then pcall(ffi.cdef, kind .. ' ' .. tag .. ';') else local t = {} for k, f in ipairs(fields) do t[k] = f[1]:find('%%') and f[1]:gsub('%%', f[2], 1) or f[1] .. ' ' .. f[2] end ffi.cdef(('%s %s { %s; };'):format(kind, tag, concat(t, '; '))) end
  structs[#structs + 1] = key structs[key] = kind .. ' ' .. tag
  return structs[key], j + 1
end
function parse(s, i)                                                                                 -- -> C type ('%' marks the place of the name in arrays), next position, kind for conversions
  i = s:match('^[rnNoORVA]*()', i)
  local c = s:sub(i, i)
  if c == '@' then
    if s:sub(i + 1, i + 1) == '?' then return 'id', i + 2, 'block' end
    return 'id', s:match('^"[^"]*"()', i + 1) or i + 1, 'object'
  elseif c == '^' then
    local t, j = parse(s, i + 1) if t:find('%%') or t:find('^union') then t = 'void' end return t .. ' *', j, 'pointer'
  elseif c == '{' then return struct(s, i, '}') elseif c == '(' then return struct(s, i, ')')
  elseif c == '[' then local n, j = s:match('^(%d+)()', i + 1) local t t, j = parse(s, j) return t .. ' %[' .. n .. ']', j + 1
  elseif c == 'b' then local j = s:match('^%d+()', i + 1) return 'unsigned int', j
  elseif BASIC[c] then return BASIC[c], i + 1, c == ':' and 'selector' or c == '#' and 'class' or c == 'B' and 'bool' or nil end
  error(('type encoding %q: unknown type at %d'):format(s, i))
end
local signatures = {}
local function signature(encoding)                                                                   -- "v24@0:8@16" -> { ret = , args = { }, kinds = { } }
  local sig = signatures[encoding] if sig then return sig end
  local ret, i, kind = parse(encoding, 1) local args, kinds, n = {}, {}, 0
  i = encoding:match('^[%d+-]*()', i)
  while i <= #encoding do local t, j, k = parse(encoding, i) n = n + 1 args[n], kinds[n] = t:find('%%') and t:gsub(' %%.*', ' *') or t, k or false i = encoding:match('^[%d+-]*()', j) end
  sig = { ret = ret, retkind = kind, args = args, kinds = kinds, n = n } sig.pointer = ffi.typeof(('%s (*)(%s)'):format(ret, n > 0 and concat(args, ', ') or 'void'))
  signatures[encoding] = sig return sig
end

-- ---------- values ----------
local toobj, new_block
local function plain(t)                                                                              -- objects inside a table: as light userdata, which natives.object keeps
  local r = {} for k, v in next, t do r[k] = type(v) == 'table' and plain(v) or type(v) == 'userdata' and (is(id_t, v) or is(class_t, v)) and light(v) or v end return r
end
local function object_from(v)                                                                        -- Lua value -> object the script does not own
  if type(v) == 'userdata' and (is(id_t, v) or is(class_t, v)) then return cast(id_t, v) end
  local p = N.object(type(v) == 'table' and plain(v) or v) return p and cast(id_t, p) or nil
end
local function argument(v, kind)
  if kind == 'object' or kind == 'class' then
    if v == nil then return nil end
    if kind == 'class' and type(v) == 'string' then return to_class(v) end
    if type(v) == 'userdata' then return is(class_t, v) and kind == 'object' and cast(id_t, v) or v end
    if type(v) == 'function' then return new_block(v) end
    return object_from(v)
  elseif kind == 'block' then return type(v) == 'function' and new_block(v) or v
  elseif kind == 'selector' then return type(v) == 'string' and C.sel_registerName(v) or v
  elseif kind == 'bool' and v == nil then return false end
  return v
end
local function result(v, kind) if (kind == 'object' or kind == 'class' or kind == 'block' or kind == 'selector' or kind == 'pointer') and v ~= nil and address(v) == 0 then return nil end return v end

-- ---------- sending messages ----------
local methods = {}                                                                                   -- address of the class -> name -> method
local sent = cast('void *', C.objc_msgSend)
local function find(c, name, n)
  local lead, rest = name:match('^(_*)(.*)') rest = rest:gsub('_', ':')                              -- leading underscores belong to the name
  local sel = lead .. rest if select(2, rest:gsub(':', '')) < n then sel = sel .. ':' end
  local s = C.sel_registerName(sel) local m = present(C.class_getInstanceMethod(c, s))
  local e = m and text(C.method_getTypeEncoding(m)) if not e then e = '@@:' .. ('@'):rep(n) if not m and C.class_respondsToSelector(c, s) == 0 then return nil, sel end end
  local sig = signature(e) return { sel = s, sig = sig, call = cast(sig.pointer, sent), name = sel }
end
local function send(self, name, ...)
  local n, c = select('#', ...), class_of(self) local key = address(c) local t = methods[key] if not t then t = {} methods[key] = t end
  local at = name .. '/' .. n local m, why = t[at], nil
  if not m then m, why = find(c, name, n) if not m then error(('%s has no method %s'):format(text(C.class_getName(c)), why), 3) end t[at] = m end
  local sig = m.sig local want = sig.n - 2
  if n > want then error(('%s: %d arguments expected, got %d'):format(m.name, want, n), 3) end
  if want == 0 then return result(m.call(cast(id_t, self), m.sel), sig.retkind) end
  local a = { ... } for i = 1, want do a[i] = argument(a[i], sig.kinds[i + 2]) end
  return result(m.call(cast(id_t, self), m.sel, unpack(a, 1, want)), sig.retkind)
end
local callers = setmetatable({}, { __index = function(t, name) local f = function(self, ...) if not present(self) then return nil end return send(self, name, ...) end t[name] = f return f end })
local meta = { __index = function(_, name) if type(name) ~= 'string' then return nil end return callers[name] end, __tostring = function(o) o = cast(id_t, o) return present(o) and objc_description and objc_description(light(o)) or ('id: 0x%x'):format(address(o)) end }
pcall(ffi.metatype, 'struct objc_object', meta) pcall(ffi.metatype, 'struct objc_class', { __index = meta.__index, __tostring = function(c) return text(C.class_getName(cast(class_t, c))) or 'nil' end })
local function described(ct, fields) pcall(ffi.metatype, ct, { __index = fields, __tostring = function(m) return fields.name(m) end }) end
described('struct objc_method', { name = function(m) return text(C.sel_getName(C.method_getName(m))) end, selector = function(m) return C.method_getName(m) end, types = function(m) return text(C.method_getTypeEncoding(m)) end, imp = function(m) return C.method_getImplementation(m) end })
described('struct objc_ivar', { name = function(v) return text(C.ivar_getName(v)) end, types = function(v) return text(C.ivar_getTypeEncoding(v)) end, offset = function(v) return ffi.tonumber(C.ivar_getOffset(v)) end })
described('struct objc_property', { name = function(p) return text(C.property_getName(p)) end, attributes = function(p) return text(C.property_getAttributes(p)) end })

-- ---------- runtime ----------
objc.SEL = selector
objc.classof = C.object_getClass
function objc.classes() local n = new(uint_t) local list, i = C.objc_copyClassList(n), -1 local count = ffi.tonumber(n[0]) return function() i = i + 1 if i < count then return list[i] end if list then C.free(list) list = nil end end end
function objc.classname(c) return text(C.class_getName(to_class(c))) end objc.class_name = objc.classname
function objc.superclass(c) return present(C.class_getSuperclass(to_class(c))) end
function objc.metaclass(c) return class_of(to_class(c)) end
function objc.isa(o, what) local c, w = to_class(o), address(to_class(what)) while present(c) do if address(c) == w then return true end c = C.class_getSuperclass(c) end return false end
function objc.responds(o, sel) return C.class_respondsToSelector(is(class_t, o) and class_of(o) or to_class(o), selector(sel)) ~= 0 end
objc.methods = function(c) return lister(C.class_copyMethodList)(to_class(c)) end objc.ivars = function(c) return lister(C.class_copyIvarList)(to_class(c)) end objc.properties = function(c) return lister(C.class_copyPropertyList)(to_class(c)) end
function objc.method(c, sel) return present(C.class_getInstanceMethod(to_class(c), selector(sel))) end
function objc.ivar(c, name) return present(C.class_getInstanceVariable(to_class(c), name)) end
function objc.property(c, name) return present(C.class_getProperty(to_class(c), name)) end
function objc.methodimp(c, sel) local m = objc.method(c, sel) return m and cast(signature(text(C.method_getTypeEncoding(m))).pointer, C.method_getImplementation(m)) end      -- callable: imp(self, selector, ...)
local kept = {}                                                                                      -- callbacks the runtime points at
local function callback(f, sig, declaration, first)                                                  -- C function pointer that calls f; NULL objects arrive as nil, results become what the type wants
  local kinds, ret, void = sig.kinds, sig.retkind, sig.ret == 'void'
  local fn = cast(declaration, function(...)
    local a, n = { ... }, select('#', ...) - first for i = 1, n do a[i] = result(a[i + first], kinds[i + (sig.n - n)]) end
    local v = f(unpack(a, 1, n))
    if ret == 'object' then return v ~= nil and object_from(v) or nil elseif ret == 'bool' then return v and v ~= 0 or false elseif not void then return v == nil and 0 or v end
  end)
  kept[#kept + 1] = fn return fn
end
local function implementation(c, sel, f, types)
  if not types then local m = present(C.class_getInstanceMethod(c, sel)) types = m and text(C.method_getTypeEncoding(m)) or 'v@:' .. ('@'):rep(select(2, text(C.sel_getName(sel)):gsub(':', ''))) end
  if type(f) == 'function' then f = callback(f, signature(types), signature(types).pointer, 0) end
  return cast('IMP', f), types
end
function objc.addmethodimp(c, sel, f, types) c, sel = to_class(c), selector(sel) local imp, t = implementation(c, sel, f, types) methods = {} return C.class_addMethod(c, sel, imp, t) ~= 0 end
function objc.setmethodimp(c, sel, f, types) c, sel = to_class(c), selector(sel) local imp, t = implementation(c, sel, f, types) methods = {} local old = present(C.class_replaceMethod(c, sel, imp, t)) return old and cast(signature(t).pointer, old) end      -- -> the previous one
function objc.newclass(name, super, list)                                                            -- list: { ['selector:'] = function | { function, 'types' } }
  local c = present(C.objc_allocateClassPair(to_class(super or 'NSObject'), name, 0)) if not c then return nil, 'class ' .. tostring(name) .. ' exists already' end
  if type(list) == 'function' then list(c) else for sel, f in next, list or {} do if type(f) == 'table' then objc.addmethodimp(c, sel, f[1], f[2]) else objc.addmethodimp(c, sel, f) end end end
  C.objc_registerClassPair(c) return c
end

-- ---------- conversions ----------
function toobj(...) if select('#', ...) == 0 then return nil end return object_from((...)) end objc.toobj = toobj
function objc.tolua(...)
  local v = ... if not (type(v) == 'userdata' and (is(id_t, v) or is(class_t, v))) then return ... end
  if is(class_t, v) then return v end if not present(v) then return nil end
  local r = N.value(light(v)) if type(r) == 'userdata' then return v end return r
end
function objc.ipairs(a) local n, i = ffi.tonumber(send(a, 'count')), 0 return function() if i < n then i = i + 1 return i, (send(a, 'objectAtIndex', i - 1)) end end end
function objc.pairs(d) local e = send(d, 'keyEnumerator') return function() local k = send(e, 'nextObject') if k ~= nil then return k, (send(d, 'objectForKey', k)) end end end

-- ---------- blocks ----------
pcall(ffi.cdef, 'struct _objc_block_info { unsigned long reserved, size; };') pcall(ffi.cdef, 'struct _objc_block { void *isa; int flags, reserved; void *invoke; struct _objc_block_info *info; };') pcall(ffi.cdef, 'void *_NSConcreteGlobalBlock[32];')
local info
-- A block that calls f. types: encoding of the result and the arguments ("v@q"), a C declaration ("void (*)(id, long)") or nil: no result, up to four objects. It stays for the whole script.
function new_block(f, types)
  if type(f) ~= 'function' then error('function expected, got ' .. type(f), 2) end
  local fn
  if types and types:find('%(') then
    local r, a = types:match('^%s*(.-)%s*%(%s*[%*%^]?[^()]*%)%s*%((.*)%)%s*$') if not r then error('bad block type ' .. types, 2) end
    fn = cast(('%s (*)(void *%s)'):format(r, a:find('^%s*$') and '' or a:find('^%s*void%s*$') and '' or ', ' .. a), function(_, ...) return f(...) end) kept[#kept + 1] = fn
  else
    local sig = signature(types or 'v@@@@') local from = types and types:find('^[^@]*%d*@%?') and sig.kinds[1] == 'block' and 2 or 1      -- "v@?@": the first argument is the block itself
    fn = callback(f, sig, ('%s (*)(void *%s)'):format(sig.ret, sig.n >= from and ', ' .. concat(sig.args, ', ', from) or ''), 1)
  end
  if not info then info = new('struct _objc_block_info[1]') info[0].size = ffi.sizeof 'struct _objc_block' end
  local b = new('struct _objc_block[1]') b[0].isa = cast('void *', C._NSConcreteGlobalBlock) b[0].flags = 0x10000000 b[0].invoke = cast('void *', fn) b[0].info = info      -- a global block: copying and releasing leave it alone
  kept[#kept + 1] = b
  return cast(id_t, cast('void *', b))
end
objc.block, objc.newblock, objc.new_block = new_block, new_block, new_block

-- ---------- exceptions ----------
function objc.throw(e) if type(e) == 'userdata' then e = light(e) else e = tostring(e) end return objc_throw(e) end
objc.try = objc_try_only
objc.trycatch = objc_try_catch objc.try_catch = objc_try_catch

-- ---------- dispatch: the C functions (they take blocks), async and sync also with Lua functions ----------
local function i64(v) return cast('long long', v) end
objc.DISPATCH_QUEUE_PRIORITY_HIGH, objc.DISPATCH_QUEUE_PRIORITY_DEFAULT, objc.DISPATCH_QUEUE_PRIORITY_LOW, objc.DISPATCH_QUEUE_PRIORITY_BACKGROUND = i64(2), i64(0), i64(-2), i64(-32768)
local function dispatch()
  for _, d in ipairs { 'typedef void *dispatch_object_t;', 'typedef void (*dispatch_function_t)(void *);', 'typedef unsigned long long dispatch_time_t;', 'typedef struct dispatch_queue_s *dispatch_queue_t;', 'typedef struct dispatch_queue_attr_s *dispatch_queue_attr_t;',
    'typedef long dispatch_queue_priority_t;', 'typedef struct dispatch_source_s *dispatch_source_t;', 'typedef const struct dispatch_source_type_s *dispatch_source_type_t;', 'typedef unsigned long dispatch_source_mach_send_flags_t;', 'typedef unsigned long dispatch_source_proc_flags_t;',
    'typedef unsigned long dispatch_source_vnode_flags_t;', 'typedef struct dispatch_group_s *dispatch_group_t;', 'typedef struct dispatch_semaphore_s *dispatch_semaphore_t;', 'typedef long dispatch_once_t;', 'typedef struct dispatch_data_s *dispatch_data_t;', 'typedef int dispatch_fd_t;',
    'void dispatch_debug(void *o, const char *message, ...);', 'void dispatch_debugv(void *o, const char *message, void *ap);', 'void dispatch_retain(void *o);', 'void dispatch_release(void *o);', 'void *dispatch_get_context(void *o);', 'void dispatch_set_context(void *o, void *context);',
    'void dispatch_set_finalizer_f(void *o, dispatch_function_t f);', 'void dispatch_suspend(void *o);', 'void dispatch_resume(void *o);', 'dispatch_time_t dispatch_time(dispatch_time_t when, long long delta);', 'dispatch_time_t dispatch_walltime(const void *when, long long delta);',
    'void dispatch_async(dispatch_queue_t q, void *block);', 'void dispatch_sync(dispatch_queue_t q, void *block);', 'void dispatch_async_f(dispatch_queue_t q, void *context, dispatch_function_t f);', 'void dispatch_sync_f(dispatch_queue_t q, void *context, dispatch_function_t f);',
    'void dispatch_apply(size_t n, dispatch_queue_t q, void *block);', 'dispatch_queue_t dispatch_get_current_queue(void);', 'dispatch_queue_t dispatch_get_global_queue(long priority, unsigned long flags);', 'dispatch_queue_t dispatch_queue_create(const char *label, dispatch_queue_attr_t attr);',
    'const char *dispatch_queue_get_label(dispatch_queue_t q);', 'void dispatch_set_target_queue(void *o, dispatch_queue_t q);', 'void dispatch_main(void);', 'void dispatch_after(dispatch_time_t when, dispatch_queue_t q, void *block);', 'void dispatch_barrier_async(dispatch_queue_t q, void *block);',
    'void dispatch_barrier_sync(dispatch_queue_t q, void *block);', 'void dispatch_queue_set_specific(dispatch_queue_t q, const void *key, void *context, dispatch_function_t destructor);', 'void *dispatch_queue_get_specific(dispatch_queue_t q, const void *key);', 'void *dispatch_get_specific(const void *key);',
    'dispatch_source_t dispatch_source_create(dispatch_source_type_t type, unsigned long handle, unsigned long mask, dispatch_queue_t q);', 'void dispatch_source_set_event_handler(dispatch_source_t s, void *block);', 'void dispatch_source_set_cancel_handler(dispatch_source_t s, void *block);',
    'void dispatch_source_set_registration_handler(dispatch_source_t s, void *block);', 'void dispatch_source_cancel(dispatch_source_t s);', 'long dispatch_source_testcancel(dispatch_source_t s);', 'unsigned long dispatch_source_get_handle(dispatch_source_t s);', 'unsigned long dispatch_source_get_mask(dispatch_source_t s);',
    'unsigned long dispatch_source_get_data(dispatch_source_t s);', 'void dispatch_source_merge_data(dispatch_source_t s, unsigned long value);', 'void dispatch_source_set_timer(dispatch_source_t s, dispatch_time_t start, unsigned long long interval, unsigned long long leeway);',
    'dispatch_group_t dispatch_group_create(void);', 'void dispatch_group_async(dispatch_group_t g, dispatch_queue_t q, void *block);', 'long dispatch_group_wait(dispatch_group_t g, dispatch_time_t timeout);', 'void dispatch_group_notify(dispatch_group_t g, dispatch_queue_t q, void *block);',
    'void dispatch_group_enter(dispatch_group_t g);', 'void dispatch_group_leave(dispatch_group_t g);', 'dispatch_semaphore_t dispatch_semaphore_create(long value);', 'long dispatch_semaphore_wait(dispatch_semaphore_t s, dispatch_time_t timeout);', 'long dispatch_semaphore_signal(dispatch_semaphore_t s);',
    'void dispatch_once(dispatch_once_t *predicate, void *block);', 'struct dispatch_data_s { void *opaque; };', 'struct dispatch_data_s _dispatch_data_empty;', 'struct dispatch_queue_attr_s { void *opaque; };', 'struct dispatch_queue_attr_s _dispatch_queue_attr_concurrent;' } do pcall(ffi.cdef, d) end
  local d, null = {}, cast('void *', 0)
  for _, n in ipairs { 'object', 'function', 'time', 'queue', 'queue_attr', 'queue_priority', 'source', 'source_type', 'source_mach_send_flags', 'source_proc_flags', 'source_vnode_flags', 'group', 'semaphore', 'data', 'fd' } do d[n .. '_t'] = ffi.typeof('dispatch_' .. n .. '_t') end
  d.once_ = ffi.typeof 'dispatch_once_t'
  local function take(field, symbol) local ok, f = pcall(function() return C[symbol] end) if ok then d[field] = f end end
  for _, n in ipairs { 'debug', 'debugv', 'retain', 'release', 'set_context', 'suspend', 'resume', 'time', 'walltime', 'async_f', 'sync_f', 'apply', 'get_current_queue', 'get_global_queue', 'queue_create', 'set_target_queue', 'main', 'after', 'barrier_async', 'barrier_sync', 'queue_set_specific',
    'source_create', 'source_set_event_handler', 'source_set_cancel_handler', 'source_set_registration_handler', 'source_cancel', 'source_testcancel', 'source_get_handle', 'source_get_mask', 'source_get_data', 'source_merge_data', 'source_set_timer', 'group_create', 'group_async', 'group_wait',
    'group_notify', 'group_enter', 'group_leave', 'semaphore_create', 'semaphore_wait', 'semaphore_signal', 'once' } do take(n, 'dispatch_' .. n) end
  for _, n in ipairs { 'dispatch_get_context', 'dispatch_get_specific', 'dispatch_queue_get_label', 'dispatch_queue_get_specific' } do take(n, n) end take('set_finalizer', 'dispatch_set_finalizer_f') take('queue_attr_concurrent', '_dispatch_queue_attr_concurrent')
  local ok, empty = pcall(function() return cast(d.data_t, ffi.addressof(C._dispatch_data_empty)) end) if ok then d.emptyData = empty end
  d.DISPATCH_QUEUE_SERIAL, d.serialQueueAttr, d.defaultTargetQueue, d.defaultDataDestructor = null, null, null, null
  d.nsecPerSec, d.nsecPerMsec, d.nsecPerUsec, d.usecPerSec, d.timeNow, d.timeForever = 1000000000, 1000000, 1000, 1000000, 0, -1
  local function flag(v) return cast('unsigned long', v) end
  d.machSendDead, d.procExit, d.procFork, d.procExec, d.procSignal = flag(1), flag(0x80000000), flag(0x40000000), flag(0x20000000), flag(0x08000000)
  d.vNodeDelete, d.vNodeWrite, d.vNodeExtend, d.vNodeAttrib, d.vNodeLink, d.vNodeRename, d.vNodeRevoke = flag(1), flag(2), flag(4), flag(8), flag(16), flag(32), flag(64)
  for name, global in next, { DataAdd = 'DATA_ADD', DataOr = 'DATA_OR', DataReplace = 'DATA_REPLACE', MachRecv = 'MACH_RECV', MachSend = 'MACH_SEND', Proc = 'PROC', Read = 'READ', Signal = 'SIGNAL', Timer = 'TIMER', Vnode = 'VNODE', Write = 'WRITE' } do
    local p = _G['DISPATCH_SOURCE_TYPE_' .. global] if p then d['sourceType' .. name] = cast(d.source_type_t, p) end end
  if dispatch_get_main_queue then d.main_queue = cast(d.queue_t, dispatch_get_main_queue()) end
  local function either(lua, c) return function(q, f) if type(f) == 'function' then return lua(light(cast('void *', q)), f) end return c(q, f) end end
  if dispatch_async then d.async, d.sync = either(dispatch_async, C.dispatch_async), either(dispatch_sync, C.dispatch_sync) end
  return d
end

return setmetatable(objc, {
  __index = function(t, k)                                                                           -- a class, else a declared C function or variable
    if k == 'dispatch' then local d = dispatch() rawset(t, k, d) return d end if type(k) ~= 'string' then return nil end
    local c = present(C.objc_getClass(k)) if c then return c end
    local ok, v = pcall(function() return C[k] end) if ok then return v end
    return nil
  end,
  __newindex = function(t, k, v) rawset(t, k, v) end,
  __pairs = function(t) local _ = t.dispatch return next, t end,
})
