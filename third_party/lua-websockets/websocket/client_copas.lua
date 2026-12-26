local socket = require'socket'
local sync = require'websocket.sync'
local tools = require'websocket.tools'

local new = function(ws)
  ws = ws or {}
  local copas = require'copas'
  
  local self = {}
  
  self.sock_connect = function(self,host,port)
    self.sock = socket.tcp()
    if ws.timeout ~= nil then
      self.sock:settimeout(ws.timeout)
    end
    local _,err = copas.connect(self.sock,host,port)
    if err and err ~= 'already connected' then
      self.sock:close()
      return nil,err
    end
  end
  
  self.sock_send = function(self,...)
    return copas.send(self.sock,...)
  end
  
  self.sock_receive = function(self,...)
    return copas.receive(self.sock,...)
  end
  
  -- XtouchPR: the TLS handshake without stopping the other threads; nil and the reason when it fails
  self.sock_handshake = function(self)
    local ok,sock = pcall(function()
      if self.sock then self.sock:settimeout(0) end
      return copas.dohandshake(self.sock)
    end)
    if not ok then
      return nil,sock
    end
    self.sock = sock
    return true
  end
  
  self.sock_close = function(self)
    if self.sock.shutdown then self.sock:shutdown() end                  -- XtouchPR: a TLS connection has none
    self.sock:close()
  end
  
  self = sync.extend(self)
  return self
end

return new
