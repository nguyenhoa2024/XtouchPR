-- wificonf, ethconf, localization, localization_catalogs, simulated_location, app.local_network_permissions, sys.respring. Run by system.lua as chunk(P, N, X, H):
-- X = the natives of system_net.c (netconfig, local_network, language, simulated_location), H = helpers of system.lua.
-- Results, key names and messages as the original gives them (observed 2026-12-25, version 1.3.8-20261225). What was not observed is marked "ours" or "assumed".
local P, N, X, H = ...
local list, text = H.list, H.text
local json, plist = json, plist
local app_language = sys.interface_language                              -- the language of the application's own interface

-- ---------- the network settings of iOS ----------
-- One property list: NetworkServices, Sets, CurrentSet as in /Library/Preferences/SystemConfiguration/preferences.plist, and when iOS tells them PrimaryService, CurrentWiFi, SavedWiFi.
-- iOS keeps one set per Wi-Fi network whose settings were touched, named by the SSID, and the set "Automatic" for all others.
local function arrays(t) if type(t) ~= 'table' then return t end if t[1] ~= nil then setmetatable(t, json.array_mt) else setmetatable(t, nil) end for _, v in pairs(t) do arrays(v) end return t end
local function preferences()
  local raw, why = X.netconfig() if not raw then return nil, why end
  local t = plist.load(raw) if type(t) ~= 'table' then return nil, 'network configuration: iOS gave no readable settings' end
  return arrays(t)
end
local function set_named(t, name) for _, s in pairs(type(t.Sets) == 'table' and t.Sets or {}) do if type(s) == 'table' and s.UserDefinedName == name then return s end end end
local function current_set(t) local id = type(t.CurrentSet) == 'string' and t.CurrentSet:match('^/Sets/(.+)$') return id and type(t.Sets) == 'table' and t.Sets[id] or nil end
local function at(t, ...) for i = 1, select('#', ...) do if type(t) ~= 'table' then return nil end t = t[(select(i, ...))] end return t end
-- The services of one set: in the order iOS uses them, then the others by identifier.
local function services(t, set)
  local out, seen, all = {}, {}, type(t.NetworkServices) == 'table' and t.NetworkServices or {}
  local function take(id)
    if type(id) ~= 'string' or seen[id] then return end seen[id] = true
    local s, link = all[id], at(set, 'Network', 'Service', id, '__LINK__')
    if type(link) == 'string' then s = all[link:match('([^/]+)$') or id] or s elseif type(at(set, 'Network', 'Service', id)) == 'table' and not s then s = at(set, 'Network', 'Service', id) end
    if type(s) == 'table' then out[#out + 1] = s end
  end
  for _, id in ipairs(at(set, 'Network', 'Global', 'IPv4', 'ServiceOrder') or {}) do take(id) end
  local rest = {} for id in pairs(at(set, 'Network', 'Service') or {}) do if type(id) == 'string' and not seen[id] then rest[#rest + 1] = id end end
  table.sort(rest) for _, id in ipairs(rest) do take(id) end
  return out
end
local function device_of(s) local n = at(s, 'Interface', 'DeviceName') return type(n) == 'string' and n or nil end
local function wifi_service(t, set)
  local l = services(t, set)
  for _, s in ipairs(l) do if device_of(s) == 'en0' then return s end end                                                      -- Wi-Fi of every iPhone and iPad; awdl0 is "AirPort" hardware too
  for _, s in ipairs(l) do if at(s, 'Interface', 'Hardware') == 'AirPort' and not (device_of(s) or ''):find('^awdl') then return s end end
end
local function saved_wifi(t)
  local out = {}
  if type(t.SavedWiFi) == 'table' then for _, n in ipairs(t.SavedWiFi) do if type(n) == 'string' then out[#out + 1] = n end end
  else for _, s in pairs(type(t.Sets) == 'table' and t.Sets or {}) do local n = type(s) == 'table' and s.UserDefinedName if type(n) == 'string' and n ~= 'Automatic' then out[#out + 1] = n end end end
  table.sort(out) return out
end
local function utf8_text(v) return type(v) == 'string' and v ~= '' and utf8.len(v) ~= nil end

do
  local M = { _VERSION = sys.xtversion() }
  -- The names of the Wi-Fi networks the device remembers. Arguments are ignored.
  function M.networks() local t, why = preferences() if not t then return nil, why end return list(saved_wifi(t)), nil end
  -- No argument: the network the device is on. Otherwise a remembered network.
  function M.get_config(ssid)
    if ssid ~= nil and not utf8_text(ssid) then return nil, 'SSID must be a non-empty UTF-8 string' end
    local t, why = preferences() if not t then return nil, why end
    if ssid == nil then
      ssid = type(t.CurrentWiFi) == 'string' and t.CurrentWiFi ~= '' and t.CurrentWiFi or nil
      if not ssid and t.SavedWiFi == nil then local s = current_set(t) local n = s and s.UserDefinedName if type(n) == 'string' and n ~= 'Automatic' then ssid = n end end
      if not ssid then return nil, 'Wi-Fi is not connected to a network' end                                                   -- ours: not observed, the test phone was always connected
    else
      local known = false for _, n in ipairs(saved_wifi(t)) do if n == ssid then known = true break end end
      if not known then return nil, 'Wi-Fi network not found in saved networks' end
    end
    local own = set_named(t, ssid)
    local s = wifi_service(t, own or set_named(t, 'Automatic') or current_set(t) or {}) or {}
    return { SSID = ssid, HasCustomConfig = own ~= nil, IPv4 = s.IPv4 or {}, DNS = s.DNS or {}, Proxies = s.Proxies or {} }, nil
  end
  -- The arguments of the original are not known (never called on the test phone: it would change the network), so nothing is changed here.
  function M.set_config() return nil, 'wificonf.set_config: not supported by XtouchPR (the arguments of the original are not known); change the network in Settings' end
  wificonf = M package.loaded.wificonf = M
end

do
  local M = { _VERSION = sys.xtversion() }
  -- The BSD names of the network services of the current set, in the order iOS uses them.
  function M.interfaces()
    local t, why = preferences() if not t then return nil, why end
    local out, seen = {}, {}
    for _, s in ipairs(services(t, current_set(t) or {})) do local n = device_of(s) if n and not seen[n] then seen[n] = true out[#out + 1] = n end end
    return list(out), nil
  end
  -- The whole service of one interface as iOS stores it. No name or '': the service the device reaches the network through, else en0.
  function M.get_config(name)
    if name ~= nil and type(name) ~= 'string' then return nil, 'interface name must be a UTF-8 string' end
    local t, why = preferences() if not t then return nil, why end
    local l = services(t, current_set(t) or {})
    if name == nil or name == '' then
      local s = type(t.PrimaryService) == 'string' and at(t, 'NetworkServices', t.PrimaryService) if type(s) == 'table' and device_of(s) then return s, nil end
      name = 'en0'
    end
    for _, s in ipairs(l) do if device_of(s) == name then return s, nil end end
    return nil, ("no network service found for interface '%s'"):format(name)
  end
  function M.set_config() return nil, 'ethconf.set_config: not supported by XtouchPR (the arguments of the original are not known); change the network in Settings' end
  ethconf = M package.loaded.ethconf = M
end

-- ---------- app.local_network_permissions ----------
-- What Settings > Privacy > Local Network holds for one application; nil when iOS has no entry (the application never asked). Reading only: a second argument is ignored (not observed).
function app.local_network_permissions(...)
  local bid = text('app.local_network_permissions', 1, nil, ...)
  local raw, why = X.local_network(bid) if not raw then if why then return nil, why end return nil end
  local deny, chosen, cell, wifi = raw:match('^(%d+)\t(%d+)\t(-?%d+)\t(-?%d+)$') if not deny then return nil end
  deny, chosen = deny == '1', chosen == '1'
  if not deny and not chosen then return nil end      -- a rule that only holds the mobile data choice: the application never asked for the local network, the original answers nil (seen 2026-12-26)
  return { bundleIdentifier = bid, denyMulticast = deny, multicastPreferenceSet = chosen, cellularBehavior = math.tointeger(tonumber(cell)), wifiBehavior = math.tointeger(tonumber(wifi)),
    allowsLocalNetwork = chosen and not deny, authorizationStatus = not chosen and 0 or deny and 1 or 2 }
end

-- ---------- sys.respring ----------
-- The same as the respring this engine already does for device.change_resolution. The result of the original was not observed (never called there).
function sys.respring()
  if N.respring and N.respring() then return true end
  local ok, e = P.root('power', { how = 'respring' }) if ok then return true end
  return false, 'sys.respring: ' .. tostring(e)
end

-- ---------- localization ----------
local OTHERS = { en = true, vi = true, ja = true, ko = true, es = true, ru = true, fr = true, de = true }
local function starts(s, p) return s:sub(1, #p) == p end
-- A language tag → one of the eleven languages, or nil.
local function known(v)
  if type(v) ~= 'string' then return nil end
  local s = v:match('^%s*(.-)%s*$'):lower():gsub('_', '-')
  if starts(s, 'zh') then
    if starts(s, 'zh-hans') or starts(s, 'zh-cn') or starts(s, 'zh-sg') then return 'zh-Hans' end
    if starts(s, 'zh-hant') or starts(s, 'zh-tw') or starts(s, 'zh-hk') or starts(s, 'zh-mo') then return 'zh-Hant' end
    if s == 'zh' then return 'zh-Hans' end return nil
  end
  if s == 'pt' or s == 'pt-br' or starts(s, 'pt-br-') or s == 'pt-latn-br' or starts(s, 'pt-latn-br-') then return 'pt-BR' end
  local two = s:sub(1, 2) if OTHERS[two] and (#s == 2 or s:sub(3, 3) == '-') then return two end
  return nil
end
-- The qvalue of HTTP: 0, 0.5, 0.123, 1, 1.000. Anything else counts as 0.
local function weight(v)
  if v == '0' or v == '1' or v == '0.' or v == '1.' then return tonumber(v) end
  if v:match('^0%.%d%d?%d?$') then return tonumber(v) end
  if v:match('^1%.00?0?$') then return 1 end
  return 0
end

-- Texts of the volume key menu. The keys are the English texts; the translations are XtouchPR's own.
package.preload.localization_catalogs = function()
  local K = { 'OK', 'Options', 'Start recording script', 'Unknown error #%d', 'XXTouch', '⏩ Resume', '⏩ Script is running...', '⏸️ Pause', '⏸️ Script is pausing...', '⏹️ Stop', '⏺️ Record', '▶️ Launch',
    '✅ Recording finished\nscript saved to `%s`', '❌ Failed to communicate with daemon\nService has not started yet, please wait...', '🚫 Cancel' }
  local T = {
    vi = { 'OK', 'Tuỳ chọn', 'Bắt đầu ghi script', 'Lỗi không rõ #%d', 'XtouchPR', '⏩ Tiếp tục', '⏩ Script đang chạy...', '⏸️ Tạm dừng', '⏸️ Script đang tạm dừng...', '⏹️ Dừng', '⏺️ Ghi', '▶️ Chạy',
      '✅ Đã ghi xong\nscript lưu tại `%s`', '❌ Không liên lạc được với dịch vụ\nDịch vụ chưa khởi động, vui lòng chờ...', '🚫 Huỷ' },
    ['zh-Hans'] = { '好', '选项', '开始录制脚本', '未知错误 #%d', 'XtouchPR', '⏩ 继续', '⏩ 脚本正在运行...', '⏸️ 暂停', '⏸️ 脚本已暂停...', '⏹️ 停止', '⏺️ 录制', '▶️ 启动',
      '✅ 录制完成\n脚本已保存到 `%s`', '❌ 无法与服务通信\n服务尚未启动，请稍候...', '🚫 取消' },
    ['zh-Hant'] = { '好', '選項', '開始錄製腳本', '未知錯誤 #%d', 'XtouchPR', '⏩ 繼續', '⏩ 腳本正在執行...', '⏸️ 暫停', '⏸️ 腳本已暫停...', '⏹️ 停止', '⏺️ 錄製', '▶️ 啟動',
      '✅ 錄製完成\n腳本已儲存到 `%s`', '❌ 無法與服務通訊\n服務尚未啟動，請稍候...', '🚫 取消' },
    ja = { 'OK', 'オプション', 'スクリプトの記録を開始', '不明なエラー #%d', 'XtouchPR', '⏩ 再開', '⏩ スクリプト実行中...', '⏸️ 一時停止', '⏸️ スクリプト一時停止中...', '⏹️ 停止', '⏺️ 記録', '▶️ 起動',
      '✅ 記録が完了しました\nスクリプトは `%s` に保存されました', '❌ サービスと通信できません\nサービスはまだ起動していません。お待ちください...', '🚫 キャンセル' },
    ko = { '확인', '옵션', '스크립트 녹화 시작', '알 수 없는 오류 #%d', 'XtouchPR', '⏩ 계속', '⏩ 스크립트 실행 중...', '⏸️ 일시 정지', '⏸️ 스크립트 일시 정지 중...', '⏹️ 정지', '⏺️ 녹화', '▶️ 실행',
      '✅ 녹화 완료\n스크립트가 `%s`에 저장되었습니다', '❌ 서비스와 통신할 수 없습니다\n서비스가 아직 시작되지 않았습니다. 잠시 기다려 주세요...', '🚫 취소' },
    es = { 'Aceptar', 'Opciones', 'Empezar a grabar el script', 'Error desconocido #%d', 'XtouchPR', '⏩ Reanudar', '⏩ El script se está ejecutando...', '⏸️ Pausar', '⏸️ El script está en pausa...', '⏹️ Detener', '⏺️ Grabar', '▶️ Iniciar',
      '✅ Grabación terminada\nscript guardado en `%s`', '❌ No se pudo comunicar con el servicio\nEl servicio aún no se ha iniciado, espere...', '🚫 Cancelar' },
    ['pt-BR'] = { 'OK', 'Opções', 'Começar a gravar o script', 'Erro desconhecido #%d', 'XtouchPR', '⏩ Retomar', '⏩ O script está em execução...', '⏸️ Pausar', '⏸️ O script está em pausa...', '⏹️ Parar', '⏺️ Gravar', '▶️ Iniciar',
      '✅ Gravação concluída\nscript salvo em `%s`', '❌ Falha ao comunicar com o serviço\nO serviço ainda não foi iniciado, aguarde...', '🚫 Cancelar' },
    ru = { 'OK', 'Параметры', 'Начать запись скрипта', 'Неизвестная ошибка #%d', 'XtouchPR', '⏩ Продолжить', '⏩ Скрипт выполняется...', '⏸️ Пауза', '⏸️ Скрипт на паузе...', '⏹️ Стоп', '⏺️ Запись', '▶️ Запуск',
      '✅ Запись завершена\nскрипт сохранён в `%s`', '❌ Не удалось связаться со службой\nСлужба ещё не запущена, подождите...', '🚫 Отмена' },
    fr = { 'OK', 'Options', "Commencer l'enregistrement du script", 'Erreur inconnue #%d', 'XtouchPR', '⏩ Reprendre', "⏩ Le script est en cours d'exécution...", '⏸️ Pause', '⏸️ Le script est en pause...', '⏹️ Arrêter', '⏺️ Enregistrer', '▶️ Lancer',
      '✅ Enregistrement terminé\nscript enregistré dans `%s`', "❌ Impossible de communiquer avec le service\nLe service n'a pas encore démarré, veuillez patienter...", '🚫 Annuler' },
    de = { 'OK', 'Optionen', 'Skriptaufnahme starten', 'Unbekannter Fehler #%d', 'XtouchPR', '⏩ Fortsetzen', '⏩ Skript läuft...', '⏸️ Pause', '⏸️ Skript ist pausiert...', '⏹️ Stopp', '⏺️ Aufnehmen', '▶️ Starten',
      '✅ Aufnahme beendet\nSkript gespeichert unter `%s`', '❌ Keine Verbindung zum Dienst\nDer Dienst ist noch nicht gestartet, bitte warten...', '🚫 Abbrechen' },
  }
  local volume_key = { en = {} }
  for i, k in ipairs(K) do volume_key.en[k] = k end volume_key.en.XXTouch = 'XtouchPR'
  for lang, l in pairs(T) do local c = {} for i, k in ipairs(K) do c[k] = l[i] end volume_key[lang] = c end
  return { volume_key = volume_key }
end

package.preload.localization = function()
  local M = {
    supported_interface_languages = { 'system', 'en', 'zh-Hans', 'zh-Hant', 'vi', 'ja', 'ko', 'es', 'pt-BR', 'ru', 'fr', 'de' },
    changed_notification = 'com.xxtouch.localization.changed', reload_notification = 'com.xxtouch.localization.reload',
    current_process_key = 'xxtouch.localization.current', script_current_process_key = 'xxtouch.localization.script.current',
    preferences_key = 'interfaceLanguage',                                 -- ours: the key XtouchPR keeps its language under (the original: its own key)
    preferences_path = XXT_PREFERENCES_PATH,
  }
  local OURS = { system = true } for _, name in ipairs(M.supported_interface_languages or {}) do OURS[name] = true end      -- the interface of XtouchPR has every language of the original
  function M.normalize(language) return known(language) or 'en' end
  -- The best supported language of an Accept-Language header; none: the fallback language.
  function M.from_accept_language(header, fallback)
    local best, top = nil, 0
    if type(header) == 'string' then
      for part in header:gmatch('[^,]+') do
        local tag = part:match('^%s*([^%s;]+)')
        local lang = tag and (tag == '*' and 'en' or known(tag))
        if lang then
          local q
          for name, value in part:gmatch(';%s*([^=;]-)%s*=%s*([^;]-)%s*%f[;\0]') do if q == nil and name:lower() == 'q' then q = weight(value) end end
          q = q or 1
          if q > top then best, top = lang, q end
        end
      end
    end
    return best or M.normalize(fallback)
  end
  M.accept_language = M.from_accept_language
  local function pinned(key) if proc_get(key .. '.pinned') == '1' then local v = proc_get(key) if type(v) == 'string' and v ~= '' then return known(v) or 'en' end end end
  -- The language texts are shown in: what a script pinned, else what the process pinned, else the language of the application.
  function M.current() return pinned(M.script_current_process_key) or pinned(M.current_process_key) or known(app_language()) or 'en' end
  function M.configured_language() return X.language() or 'system' end
  -- Ours (never called on the original): only the languages the interface of XtouchPR has; false and the reason otherwise.
  function M.set_configured_language(language)
    if type(language) ~= 'string' then return false, 'localization.set_configured_language: a language name expected' end
    local want = language == 'system' and 'system' or known(language)
    if not want then return false, ("localization.set_configured_language: unsupported language '%s'"):format(language) end
    if not OURS[want] then return false, ("localization.set_configured_language: XtouchPR has no interface in '%s'"):format(want) end
    local now, why = X.language(want) if not now then return false, why or 'localization.set_configured_language: the application did not answer' end
    return true
  end
  -- No argument (observed): stores the current language under the process key and returns it. With a language (assumed): pins it.
  local function pin(key, ...)
    local v
    if select('#', ...) > 0 and (...) ~= nil then v = M.normalize((...)) proc_put(key, v) proc_put(key .. '.pinned', '1')
    else proc_put(key .. '.pinned', '') v = M.current() proc_put(key, v) end
    return v
  end
  function M.pin_current(...) return pin(M.current_process_key, ...) end
  function M.pin_script_current(...) return pin(M.script_current_process_key, ...) end
  local function get(t, k) if type(t) == 'table' then return t[k] end end
  -- catalogs = { language = { key = text } }: the text in the language, else the English one, else the key itself.
  function M.text(catalogs, key, language)
    local lang if language == nil then lang = M.current() else lang = M.normalize(language) end
    local v = get(catalogs[lang], key) if v ~= nil then return v end
    v = get(catalogs.en, key) if v ~= nil then return v end
    return key
  end
  function M.localizer(catalogs) return function(key) return M.text(catalogs, key) end end
  -- The original looks for catalogs of the script here; XtouchPR has no such folder.
  function M.directory() return nil end
  function M.catalog() return {} end
  -- One language for the time of one request (the web interface): the texts of `catalogs` through a proxy. Entering does not change current().
  function M.request_scope(language)
    local lang = M.normalize(language)
    local scope = {}
    function scope.current() return lang end
    function scope.enter() return { key = coroutine.running() } end
    function scope.leave() end
    function scope.catalog_proxy(self, catalogs)
      return setmetatable({}, {
        __index = function(_, key) local now = self:current() local v = get(catalogs[now], key) if v ~= nil then return v end return get(catalogs.en, key) end,
        __newindex = function() error('localized catalog is read-only', 2) end })
    end
    return scope
  end
  return M
end
-- Not through require: a script's first require sets been_require, and this is asked while the engine starts.
function sys.interface_language() local m = package.loaded.localization if m == nil then m = package.preload.localization() package.loaded.localization = m end return m.current() end

package.preload.simulated_location = X.simulated_location
