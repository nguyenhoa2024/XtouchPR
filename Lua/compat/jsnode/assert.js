// require('assert'): the assertions of Node. The message of a failed comparison tells both values (Node prints a line-by-line difference instead).
var util = internal.require('util'), deepEqual = internal.deepEqual;
function AssertionError(options) {
  if (!(this instanceof AssertionError)) throw new TypeError("Class constructor AssertionError cannot be invoked without 'new'");
  if (options === null || typeof options !== 'object') throw internal.invalidType('options', 'of type object', options);
  var message = options.message !== undefined ? String(options.message) : show(options.actual) + ' ' + options.operator + ' ' + show(options.expected);
  var e = new Error(message);
  Object.setPrototypeOf(e, AssertionError.prototype);
  e.generatedMessage = options.message === undefined; e.code = 'ERR_ASSERTION'; e.actual = options.actual; e.expected = options.expected; e.operator = options.operator;
  return e;
}
AssertionError.prototype = Object.create(Error.prototype, { constructor: { value: AssertionError, writable: true, configurable: true }, name: { value: 'AssertionError', writable: true, configurable: true } });
function show(v) { var s = util.inspect(v, { depth: 3, breakLength: Infinity }); return s.length > 128 ? s.slice(0, 125) + '...' : s; }
function fail(actual, expected, message, operator, text) {
  if (message instanceof Error) throw message;
  var e = new AssertionError({ actual: actual, expected: expected, operator: operator, message: message });
  if (message === undefined && text) { e.message = text; e.generatedMessage = true; }
  throw e;
}
function assert(value, message) { if (!value) { if (arguments.length === 0) fail(value, true, 'No value argument passed to `assert.ok()`', 'ok'); fail(value, true, message, 'ok', 'The expression evaluated to a falsy value:\n\n' + show(value)); } }
assert.ok = function ok(value, message) { if (!value) { if (arguments.length === 0) fail(value, true, 'No value argument passed to `assert.ok()`', 'ok'); fail(value, true, message, 'ok', 'The expression evaluated to a falsy value:\n\n' + show(value)); } };
assert.fail = function (message) { if (message instanceof Error) throw message; var e = new AssertionError({ message: message === undefined ? 'Failed' : message, operator: 'fail' }); e.generatedMessage = false; throw e; };
assert.equal = function equal(a, b, message) { if (!(a == b || (a !== a && b !== b))) fail(a, b, message, '==', show(a) + ' == ' + show(b)); };      // eslint-disable-line eqeqeq
assert.notEqual = function notEqual(a, b, message) { if (a == b || (a !== a && b !== b)) fail(a, b, message, '!=', show(a) + ' != ' + show(b)); };      // eslint-disable-line eqeqeq
assert.strictEqual = function strictEqual(a, b, message) { if (!Object.is(a, b)) fail(a, b, message, '===', 'Expected values to be strictly equal:\n\n' + show(a) + ' !== ' + show(b) + '\n'); };
assert.notStrictEqual = function notStrictEqual(a, b, message) { if (Object.is(a, b)) fail(a, b, message, 'notStrictEqual', 'Expected "actual" to be strictly unequal to: ' + show(b)); };
assert.deepEqual = function deepEqual_(a, b, message) { if (!deepEqual(a, b, false)) fail(a, b, message, 'deepEqual', 'Expected values to be loosely deep-equal:\n\n' + show(a) + '\n\nshould loosely deep-equal\n\n' + show(b)); };
assert.notDeepEqual = function notDeepEqual(a, b, message) { if (deepEqual(a, b, false)) fail(a, b, message, 'notDeepEqual', 'Expected "actual" not to be loosely deep-equal to: ' + show(b)); };
assert.deepStrictEqual = function deepStrictEqual(a, b, message) { if (!deepEqual(a, b, true)) fail(a, b, message, 'deepStrictEqual', 'Expected values to be strictly deep-equal:\n' + show(a) + ' !== ' + show(b) + '\n'); };
assert.notDeepStrictEqual = function notDeepStrictEqual(a, b, message) { if (deepEqual(a, b, true)) fail(a, b, message, 'notDeepStrictEqual', 'Expected "actual" not to be strictly deep-equal to: ' + show(b)); };
assert.ifError = function ifError(err) { if (err !== null && err !== undefined) { var e = new AssertionError({ actual: err, expected: null, operator: 'ifError', message: 'ifError got unwanted exception: ' + (err && err.message !== undefined ? err.message : util.inspect(err)) }); e.generatedMessage = false; throw e; } };
function matches(actual, expected, message, name) {
  if (expected === undefined) return true;
  if (typeof expected === 'function') {
    if (expected.prototype !== undefined && actual instanceof expected) return true;
    if (Error.isPrototypeOf(expected)) {
      if (message !== undefined) fail(actual, expected, message, name);
      var got = actual instanceof Error ? '"' + (actual.constructor && actual.constructor.name || actual.name) + '"' : util.inspect(actual, { depth: -1 });
      fail(actual, expected, undefined, name, 'The error is expected to be an instance of "' + expected.name + '". Received ' + got + (actual instanceof Error ? '\n\nError message:\n\n' + actual.message : ''));
    }
    var r = expected.call({}, actual);
    if (r !== true) fail(actual, expected, message, name, 'The ' + (name === 'rejects' ? 'validation' : 'error validation') + ' function is expected to return "true". Received ' + util.inspect(r) + '\n\nCaught error:\n\n' + String(actual));
    return true;
  }
  if (expected instanceof RegExp) { if (expected.test(String(actual))) return true; fail(actual, expected, message, name, 'The input did not match the regular expression ' + util.inspect(expected) + '. Input:\n\n' + util.inspect(String(actual)) + '\n'); }
  if (typeof expected === 'object' && expected !== null) {
    var keys = Object.keys(expected);
    if (expected instanceof Error) keys.push('name', 'message');
    for (var i = 0; i < keys.length; i++) {
      var k = keys[i], a = actual == null ? undefined : actual[k], e = expected[k];
      if (typeof a === 'string' && e instanceof RegExp && e.test(a)) continue;
      if (!(actual != null && k in Object(actual)) || !deepEqual(a, e, true)) fail(actual, expected, message, name, 'Expected values to be strictly deep-equal:\n' + show(actual) + ' !== ' + show(expected) + '\n');
    }
    return true;
  }
  throw internal.invalidType('expected', 'of type function or an instance of Error, RegExp, or Object', expected);
}
function expects(name, fn, actualError, threw, expected, message) {
  if (typeof expected === 'string') { message = expected; expected = undefined; }
  if (!threw) {
    var details = expected && expected.name ? ' (' + expected.name + ')' : '';
    fail(undefined, expected, message === undefined ? 'Missing expected ' + (name === 'rejects' ? 'rejection' : 'exception') + details : message, name);
  }
  if (!matches(actualError, expected, message, name)) throw actualError;
}
assert.throws = function throws(fn, expected, message) {
  if (typeof fn !== 'function') throw internal.invalidType('fn', 'of type function', fn);
  var threw = false, err;
  try { fn(); } catch (e) { threw = true; err = e; }
  expects('throws', fn, err, threw, expected, message);
};
assert.doesNotThrow = function doesNotThrow(fn, expected, message) {
  if (typeof fn !== 'function') throw internal.invalidType('fn', 'of type function', fn);
  if (typeof expected === 'string') { message = expected; expected = undefined; }
  try { fn(); } catch (e) {
    if (expected === undefined || (typeof expected === 'function' && e instanceof expected) || (expected instanceof RegExp && expected.test(String(e)))) fail(e, expected, 'Got unwanted exception' + (message ? ': ' + message : '.') + '\nActual message: "' + (e && e.message) + '"', 'doesNotThrow');
    throw e;
  }
};
function promiseOf(p, name) {
  if (typeof p === 'function') { try { p = p(); } catch (e) { return Promise.reject(e); } if (!p || typeof p.then !== 'function') return Promise.reject(internal.coded(TypeError, 'ERR_INVALID_RETURN_VALUE', 'Expected instance of Promise to be returned from the "promiseFn" function but got ' + (p === null || p === undefined ? String(p) : typeof p === 'object' && p.constructor ? 'an instance of ' + p.constructor.name : 'type ' + typeof p) + '.')); }
  else if (!p || typeof p.then !== 'function') return Promise.reject(internal.invalidType('promiseFn', 'of type function or an instance of Promise', p));
  return p;
}
assert.rejects = function rejects(p, expected, message) {
  return new Promise(function (resolve, reject) {
    promiseOf(p).then(function () { try { expects('rejects', p, undefined, false, expected, message); } catch (e) { reject(e); } }, function (err) {
      if (err && (err.code === 'ERR_INVALID_RETURN_VALUE' || (err.code === 'ERR_INVALID_ARG_TYPE' && /promiseFn/.test(err.message)))) return reject(err);
      try { expects('rejects', p, err, true, expected, message); resolve(); } catch (e) { reject(e); }
    });
  });
};
assert.doesNotReject = function doesNotReject(p, expected, message) {
  if (typeof expected === 'string') { message = expected; expected = undefined; }
  return promiseOf(p).then(function () {}, function (e) {
    if (e && (e.code === 'ERR_INVALID_RETURN_VALUE' || (e.code === 'ERR_INVALID_ARG_TYPE' && /promiseFn/.test(e.message)))) throw e;
    if (expected === undefined || (typeof expected === 'function' && e instanceof expected) || (expected instanceof RegExp && expected.test(String(e)))) fail(e, expected, 'Got unwanted rejection' + (message ? ': ' + message : '.') + '\nActual message: "' + (e && e.message) + '"', 'doesNotReject');
    throw e;
  });
};
assert.match = function match(string, regexp, message) {
  if (!(regexp instanceof RegExp)) throw internal.invalidType('regexp', 'an instance of RegExp', regexp);
  if (typeof string !== 'string' || !regexp.test(string)) fail(string, regexp, message, 'match', typeof string !== 'string' ? 'The "string" argument must be of type string. Received type ' + typeof string + ' (' + util.inspect(string) + ')' : 'The input did not match the regular expression ' + util.inspect(regexp) + '. Input:\n\n' + util.inspect(string) + '\n');
};
assert.doesNotMatch = function doesNotMatch(string, regexp, message) {
  if (!(regexp instanceof RegExp)) throw internal.invalidType('regexp', 'an instance of RegExp', regexp);
  if (typeof string !== 'string' || regexp.test(string)) fail(string, regexp, message, 'doesNotMatch', typeof string !== 'string' ? 'The "string" argument must be of type string. Received type ' + typeof string + ' (' + util.inspect(string) + ')' : 'The input was expected to not match the regular expression ' + util.inspect(regexp) + '. Input:\n\n' + util.inspect(string) + '\n');
};
assert.AssertionError = AssertionError;
function strict(value, message) { assert.ok.apply(null, arguments); }
Object.keys(assert).forEach(function (k) { strict[k] = assert[k]; });
strict.equal = assert.strictEqual; strict.notEqual = assert.notStrictEqual; strict.deepEqual = assert.deepStrictEqual; strict.notDeepEqual = assert.notDeepStrictEqual;
assert.strict = strict; strict.strict = strict;
module.exports = assert;
