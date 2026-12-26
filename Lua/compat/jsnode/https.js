// require('https'): http over tls sockets, as Node 20's https. The pieces are those of http.js; only the sockets differ. XtouchPR's own code.
var tls = internal.require('tls'), http = internal.require('http'), H = http._https, invalidType = internal.invalidType;
function Server(options, listener) {
  if (!(this instanceof Server)) return new Server(options, listener);
  if (typeof options === 'function') { listener = options; options = {}; }
  else if (options == null) options = {};
  else if (typeof options !== 'object') throw invalidType('options', 'of type object', options);
  options = Object.assign({ ALPNProtocols: ['http/1.1'] }, options, { allowHalfOpen: true });
  tls.Server.call(this, options);
  H.setupServer(this, options, listener, 'secureConnection');
}
Object.setPrototypeOf(Server.prototype, tls.Server.prototype); Object.setPrototypeOf(Server, tls.Server);
Object.assign(Server.prototype, H.serverMethods);
Server.prototype.close = function (cb) { tls.Server.prototype.close.call(this, cb); this.closeIdleConnections(); return this; };
function createServer(options, listener) { return new Server(options, listener); }
function Agent(options) {
  if (!(this instanceof Agent)) return new Agent(options);
  H.Agent.call(this, options);
  this.defaultPort = 443; this.protocol = 'https:'; this.maxCachedSessions = this.options.maxCachedSessions === undefined ? 100 : this.options.maxCachedSessions;
}
Object.setPrototypeOf(Agent.prototype, H.Agent.prototype); Object.setPrototypeOf(Agent, H.Agent);
Agent.prototype.createConnection = function (options, cb) { return tls.connect(options, cb); };
// Connections with different trust settings are not shared.
Agent.prototype.getName = function (options) {
  options = options || {};
  var name = H.Agent.prototype.getName.call(this, options);
  ['ca', 'cert', 'key', 'passphrase', 'servername', 'minVersion', 'maxVersion'].forEach(function (k) { name += ':'; if (options[k]) name += typeof options[k] === 'string' ? options[k].length + options[k].slice(-24) : String(options[k].length); });
  name += ':'; if (options.rejectUnauthorized !== undefined) name += options.rejectUnauthorized;
  return name;
};
var globalAgent = new Agent({ keepAlive: true, scheduling: 'lifo', timeout: 5000 });
var client = H.clients['https:'] = { get agent() { return exports.globalAgent; }, protocol: 'https:', port: 443, connect: tls.connect };
function request(input, options, cb) { return new H.ClientRequest(input, options, cb, client); }
function get(input, options, cb) { var req = request(input, options, cb); req.end(); return req; }
exports.request = request; exports.get = get; exports.createServer = createServer; exports.Server = Server; exports.Agent = Agent; exports.globalAgent = globalAgent;
Object.defineProperty(exports, '_client', { value: client, enumerable: false });
