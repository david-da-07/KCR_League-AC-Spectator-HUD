--[[
  KCR Spectator TV 1.0 | T: TV, Y: rotación, F9: rótulos, F8: HUD
  ---------------------------------------------------------------------------
  Torre de tiempos estilo F1 para streams. Se configura por slots (CONFIG.hudSlots,
  hiddenSlots, safetyCarSlots), sin filtros de nombre ni de modelo.

  * Torre a la izquierda: posicion, escudo, nombre, gap (INTERVAL / LEADER) y neumatico.
  * Cabecera: VUELTA x/total en carrera, tiempo restante en practica/qualy.
  * Piloto spectateado:
      - Practica / Qualy -> sectores y tiempo total (morado / verde / amarillo).
      - Carrera          -> acelerador, freno, marcha, velocidad y mapa del circuito.
  * F7 cambia INTERVAL <-> LEADER, F8 oculta/muestra el HUD.

  Solo usa la API estandar de CSP (ac.getCar, ui.*), no necesita el plugin.
  Compatible con LuaJIT (sintaxis Lua 5.1).
]]

-- ============================================================================
-- CONFIGURACION
-- ============================================================================
local CONFIG = {
  -- SLOTS: numeros de CAR_n del entry_list.ini (empezando en 0), da igual quien los ocupe.
  -- Si la lista está vacía, F8 abre el HUD en el equipo del espectador.
  -- Para restringir la emisión, indica los slots concretos y ocúltalos en hiddenSlots.
  autoSeconds = 12,
  numbers = {}, -- Dorsales reales por slot, por ejemplo [0]='07'. Prioridad sobre el skin.
  teams = { -- Referencia del listado de este fichero, solo si no existe equipo de skin.
    [0] = "Squadra Corse Emilia",
    [1] = "Squadra Corse Emilia",
    [2] = "Covelo Racing",
    [3] = "Vortex Racing",
    [4] = "ESPT Competizione",
    [5] = "Virtual Grid Simracing Team",
    [6] = "Julapas Racing",
    [7] = "Julapas Racing",
    [8] = "ACRR Racing",
    [9] = "Covelo Racing",
    [10] = "ESPTEC Competizione",
    [11] = "Covelo GT3AM",
    [12] = "Virtual Grid Simracing Team",
    [13] = "ACRR Racing",
    [14] = "ESPT Competizione",
    [15] = "ESPTEC Competizione",
    [16] = "Covelo Academy",
    [17] = "Vortex Racing",
    [18] = "ACRR Academy",
    [19] = "ACRR Academy",
    [20] = "Covelo GT3AM",
    [21] = "Covelo Academy",
    [22] = "King's Championship Racing",
    [23] = "King's Championship Racing",
    [24] = "King's Championship Racing",
  },
  hudSlots = {22, 23, 24},            -- slots en los que se dibuja el HUD.         Ej: { 21 }
  hiddenSlots = {22, 23, 24},         -- slots que NO salen en la torre de tiempos.  Ej: { 21 }
  safetyCarSlots = { 22, 23, 24 },  -- slot(s) del Safety Car: no salen en la torre y activan el estado SC
  debugSlots = false,       -- true: dibuja un panel con tu slot y el de cada coche (para comprobar)

  -- Estado de pista
  stoppedSeconds = 3,              -- un coche parado en pista tanto tiempo => amarilla en su sector
  stoppedSpeedKmh = 10,            -- por debajo de esta velocidad se considera parado
  stoppedCarBanner = true,        -- false: el banner sigue solo la bandera del simulador y un coche parado marca
                                   -- unicamente su sector; true: ademas pone el banner en YELLOW FLAG

  -- LISTADO DE PILOTOS: ['SteamID'] = 'Nombre'. El SteamID (17 cifras) va SIEMPRE entre comillas.
  -- Si un piloto no esta en el listado se usa su nombre de AC. A estos nombres tambien se les aplica nameFormat.
  driverNames = {
    ['76561199026798015'] = 'Xinhao',               -- CAR_0  Squadra Corse Emilia
    ['76561199435170915'] = 'Novita',               -- CAR_1  Squadra Corse Emilia
    ['76561198398414752'] = 'Adrián Jimenez',       -- CAR_2  Covelo Racing
    ['76561198962603933'] = 'Pau Visconti',         -- CAR_3  Vortex Racing
    ['76561199210540735'] = 'Epsi',                 -- CAR_4  ESPT Competizione
    ['76561199011793226'] = 'Sergio Flores',        -- CAR_5  Virtual Grid Simracing Team
    ['76561198748602770'] = 'Leocoty',              -- CAR_6  Julapas Racing
    ['76561199806487202'] = 'TOTY',                 -- CAR_7  Julapas Racing
    ['76561199190364639'] = 'Alex Munti',           -- CAR_8  ACRR Racing
    ['76561199167494051'] = 'Angel Elchido',        -- CAR_9  Covelo Racing
    ['76561199511926449'] = 'Dani',                 -- CAR_10  ESPTEC Competizione
    ['76561198861438172'] = 'Vincent Wyss',         -- CAR_11  Covelo GT3AM
    ['76561199810389906'] = 'Raul Monter',          -- CAR_12  Virtual Grid Simracing Team
    ['76561199886290795'] = 'Javier Pescador',      -- CAR_13  ACRR Racing
    ['76561198348473508'] = 'Marc',                 -- CAR_14  ESPT Competizione
    ['76561198058067075'] = 'AL.FG',                -- CAR_15  ESPTEC Competizione
    ['76561198757208726'] = 'Gael Pérez',           -- CAR_16  Covelo Academy
    ['76561198985856285'] = 'Javier Ramírez',       -- CAR_17  Vortex Racing
    ['76561199113478420'] = 'Christian',            -- CAR_18  ACRR Academy
    ['76561199331786324'] = 'Lisandro',             -- CAR_19  ACRR Academy
    ['76561199578739987'] = 'Kri',                  -- CAR_20  Covelo GT3AM
    ['76561199085027312'] = 'Felipe González',      -- CAR_21  Covelo Academy
    ['76561199496816979'] = 'Raúl',                 -- CAR_22  King's Championship Racing
    ['76561199232976067'] = 'Nacho',                -- CAR_23  King's Championship Racing
    ['76561199304398601'] = 'David',                -- CAR_24  King's Championship Racing
  },

  defaultMode = 'interval',      -- 'interval' | 'leader'
  nameFormat = 'surname',        -- 'surname' | 'tla' (3 letras) | 'full'
  keyToggleMode = 'F7',
  keyToggleHud = 'F8',
  clickToFocus = true,          -- clic en una fila de la torre => seguir a ese piloto
  keyPrevCar = 'PageUp',        -- coche anterior de la torre (alternativa si no hay cursor)
  keyNextCar = 'PageDown',      -- coche siguiente de la torre
  keyToggleNames = 'F9',        -- muestra/oculta el nombre del piloto encima de cada coche
  nameTagsDefault = true,      -- true: las etiquetas empiezan visibles
  nameTagMode = 'auto',         -- 'auto' (2D sobre la pantalla; 3D si no hay forma de proyectar), '2d' o '3d'
  nameTagProjection = 'auto',   -- 'auto' (ui.projectPoint y, si falla, calculo propio), 'camera' (solo calculo propio) o 'api' (solo ui.projectPoint)
  nameTagFov = 0,               -- 0 = FOV del juego. Si pones grados verticales, 'auto' usa el calculo propio con ese FOV
  nameTagScale = 1,             -- tamano de la etiqueta 3D (sube/baja si se ve pequena/grande)
  nameTagHeight = 1.4,          -- metros sobre el coche a los que se dibuja la etiqueta
  keyOwnCar = 'Home',           -- vuelve a tu coche (camara conducible) para poder conducir
  hideNativeSessionInfo = true, -- oculta la pastilla de tiempo/sesion de AC mientras el HUD esta visible

  raceMinutes = 0,               -- carrera POR TIEMPO: duracion en minutos (0 = no es por tiempo)
  raceLaps = 0,                  -- carrera POR VUELTAS: total de vueltas (0 = usar el valor del juego)
  maxRows = 24,
  checkpoints = 300,             -- resolucion del calculo de gaps (por vuelta)
  statusTop = 30,                -- px (a 1080p) desde arriba del banner de estado de pista; evita el
                                 -- recuadro de sesion/vueltas del propio AC, que no se puede ocultar

  -- Escudo por equipo (ruta local o URL). Si no hay, se usa ui/badge.png del coche.
  -- Ejemplo: ['Vasser Sullivan'] = 'https://tu-servidor/badges/vasser.png'
  teamBadges = {},
  -- Color del equipo (r,g,b 0..1). Si no hay, se genera uno a partir del nombre.
  teamColors = {},

  -- Neumaticos: clave = nombre corto del compuesto (SHORT_NAME de tyres.ini, en mayusculas)
  tyres = {
    SS = { label = 'S', color = { 0.78, 0.30, 1.00 } },  -- ultra blando (morado)
    US = { label = 'U', color = { 0.78, 0.30, 1.00 } },
    S  = { label = 'S', color = { 0.93, 0.13, 0.15 } },  -- blando (rojo)
    M  = { label = 'M', color = { 1.00, 0.84, 0.00 } },  -- medio (amarillo)
    H  = { label = 'H', color = { 0.95, 0.95, 0.95 } },  -- duro (blanco)
    I  = { label = 'I', color = { 0.10, 0.75, 0.30 } },  -- intermedio (verde)
    W  = { label = 'W', color = { 0.15, 0.45, 1.00 } },  -- lluvia (azul)
    -- V = { label = 'V', color = { ... } },              -- anade aqui compuestos propios
  },
}

-- ============================================================================
-- UTILIDADES
-- ============================================================================
local N = CONFIG.checkpoints

local S = {
  now = 0,
  cars = {},
  mode = CONFIG.defaultMode,
  hud = #CONFIG.hudSlots>0,
  names = CONFIG.nameTagsDefault,
  nativeHidden = false,
  sessionIdx = nil,
  secStart = nil,      -- posiciones de spline donde empieza cada sector
  bestSec = {},        -- mejores sectores globales (ms)
  bestLap = nil,       -- mejor vuelta global (ms)
  map = nil,           -- false = no disponible
  tyreCache = {},
  errors = {},
}

local function try(f, ...)
  local ok, r = pcall(f, ...)
  if ok then return r end
  return nil
end

local function logOnce(msg)
  if S.errors[msg] then return end
  S.errors[msg] = true
  if ac and ac.log then pcall(ac.log, 'KCR Spectator: ' .. tostring(msg)) end
end

local function readFile(path)
  if io and io.load then
    local ok, r = pcall(io.load, path)
    if ok and type(r) == 'string' and r ~= '' then return r end
  end
  if io and io.open then
    local ok, f = pcall(io.open, path, 'rb')
    if ok and f then
      local d = f:read('*a')
      f:close()
      return d
    end
  end
  return nil
end

-- Slot del servidor (CAR_n) de un coche. Se usa car.sessionID (indice de la entry list);
-- si no existiera en tu version de CSP se usa el indice del cliente y se avisa en el log.
local function slotOf(car, i)
  local s = car and car.sessionID
  if s == nil then
    logOnce('car.sessionID no disponible: se usa el indice del cliente como slot')
    return i
  end
  return s
end

local function inList(list, v)
  for _, x in ipairs(list) do
    if x == v then return true end
  end
  return false
end

-- El HUD solo se dibuja si el coche local (indice 0 del cliente) esta en uno de hudSlots.
local function isHudClient()
  if #CONFIG.hudSlots == 0 then return S.hud end
  local car = ac.getCar(0)
  if not car then return false end
  return inList(CONFIG.hudSlots, slotOf(car, 0))
end

local function validTime(ms)
  return ms ~= nil and ms > 0 and ms < 3600000
end

local function fmtLap(ms)
  if not validTime(ms) then return '-:--.---' end
  local m = math.floor(ms / 60000)
  return string.format('%d:%06.3f', m, (ms - m * 60000) / 1000)
end

local function fmtSector(ms)
  if not ms or ms <= 0 then return '--.---' end
  if ms >= 60000 then return fmtLap(ms) end
  return string.format('%.3f', ms / 1000)
end

local function fmtGap(sec)
  if not sec then return "—" end
  if sec < 0 then sec = 0 end
  if sec < 60 then return string.format('+%.3f', sec) end
  local m = math.floor(sec / 60)
  return string.format('+%d:%04.1f', m, sec - m * 60)
end

local function fmtClock(ms)
  if not ms or ms < 0 then return '--:--' end
  local s = math.floor(ms / 1000)
  local h = math.floor(s / 3600)
  local m = math.floor((s - h * 3600) / 60)
  s = s - h * 3600 - m * 60
  if h > 0 then return string.format('%d:%02d:%02d', h, m, s) end
  return string.format('%02d:%02d', m, s)
end

-- ============================================================================
-- INFO ESTATICA: pistas, sectores, mapa
-- ============================================================================
local function trackBase()
  local root = try(ac.getFolder, ac.FolderID.ContentTracks)
  local id = try(ac.getTrackFullID, '/')
  if not root or not id then return nil end
  return root .. '/' .. id
end

local function loadSectors()
  local starts = {}
  local base = trackBase()
  local txt = base and readFile(base .. '/data/sections.ini')
  if txt then
    for v in txt:gmatch('[\r\n]%s*IN%s*=%s*([%d%.%-]+)') do
      local n = tonumber(v)
      if n and n >= 0 and n < 1 then starts[#starts + 1] = n end
    end
    table.sort(starts)
    if #starts >= 2 and #starts <= 5 then
      if starts[1] > 0.05 then table.insert(starts, 1, 0) end
      return starts
    end
  end
  return { 0, 1 / 3, 2 / 3 }
end

local function sectorIndex(sp)
  for i = #S.secStart, 1, -1 do
    if sp >= S.secStart[i] then return i end
  end
  return 1
end

local function loadMap()
  local base = trackBase()
  if not base then return false end
  local ini = readFile(base .. '/data/map.ini')
  if not ini then return false end
  local function val(k, d)
    local v = ini:match('[\r\n]%s*' .. k .. '%s*=%s*([%d%.%-eE]+)')
    return tonumber(v) or d
  end
  local m = {
    img = base .. '/map.png',
    w = val('WIDTH', 1000), h = val('HEIGHT', 1000),
    scale = val('SCALE_FACTOR', 1), xo = val('X_OFFSET', 0), zo = val('Z_OFFSET', 0),
  }
  if m.scale == 0 then m.scale = 1 end
  local sz = try(ui.imageSize, m.img)
  if sz and sz.x and sz.x > 1 and sz.y > 1 then m.w, m.h = sz.x, sz.y end
  return m
end

-- ============================================================================
-- ESTADO POR COCHE
-- ============================================================================
local function newLap() return { s = {}, col = {}, pit = false } end

local function getCS(i)
  local cs = S.cars[i]
  if not cs then
    cs = {
      times = {}, pb = {}, pbLap = nil,
      prof = {},          -- perfil de la vuelta en curso: checkpoint -> ms desde meta (para el delta)
      cur = newLap(), last = nil,
      lapCount = nil, info = nil, infoT = -100,
    }
    S.cars[i] = cs
  end
  return cs
end

-- ============================================================================
-- VUELTA REAL DE CARRERA (estado de KCRLeague)
-- El plugin difunde su estado (Idle/Grid/Formation/RollingStart/Green/...) a todos los clientes con el
-- evento online 'KCRLeague_Server'. La vuelta de carrera se cuenta desde la bandera verde oficial,
-- asi la vuelta de formacion y las vueltas previas del coche no cuentan.
-- Si el evento no llega (plugin ausente, o CSP no permite dos scripts con la misma clave),
-- se usa el contador del juego como antes.
-- ============================================================================
S.kcr = { state = nil, pending = {}, armed = false, started = false, ok = false,
          clock = { elapsed = 0, running = false, since = 0, known = false } }
local KCR_FRESH = { Idle = true, Grid = true, Formation = true }
-- El reloj deportivo del servidor solo corre en estos estados (bandera roja, formacion y rolling NO cuentan)
local KCR_CLOCK_RUNS = { Green = true, Yellow = true, FCY = true, SafetyCar = true }

pcall(function()
  -- Misma estructura (nombres, tipos, tamanos y orden alfabetico) que KCROnlineEvents.cs / kcrleague.lua
  ac.OnlineEvent({
    ac.StructItem.key('KCRLeague_Server'),
    ack = ac.StructItem.int32(),
    amber = ac.StructItem.int32(),
    code = ac.StructItem.string(24),
    flag = ac.StructItem.string(24),
    green = ac.StructItem.int32(),
    gridpos = ac.StructItem.int32(),
    heading = ac.StructItem.float(),
    hud = ac.StructItem.int32(),
    lap = ac.StructItem.int32(),
    msg = ac.StructItem.string(160),
    pdl = ac.StructItem.int32(),
    pid = ac.StructItem.int32(),
    ptype = ac.StructItem.string(24),
    px = ac.StructItem.float(),
    py = ac.StructItem.float(),
    pz = ac.StructItem.float(),
    red = ac.StructItem.int32(),
    seconds = ac.StructItem.int32(),
    seq = ac.StructItem.int32(),
    state = ac.StructItem.string(24),
    tint = ac.StructItem.int32(),
    type = ac.StructItem.string(16),
  }, function(sender, m)
    if m and type(m.state) == 'string' and m.state ~= '' then
      local q = S.kcr.pending
      q[#q + 1] = { m.state, S.now, m.msg or '', m.code or '' }
      if #q > 16 then table.remove(q, 1) end
    end
  end)
  S.kcr.ok = true
end)

-- El piloto decide si emite desde la app auxiliar. El espectador solo recibe.
local TV = {remote={}, auto=false, full=false, next=0, hint='', untilT=0}
local function field(obj,key)
  if obj==nil then return nil end
  local ok,v=pcall(function() return obj[key] end)
  if ok then return v end
end
local function number(v,high)
  v=tonumber(v)
  if v and v>=0 and v<=high then return v end
end
local function wear(car,j)
  return number(field(field(field(car,'wheels'),j),'tyreWear'),1)
end
local function schema()
  return {ac.StructItem.key('KCR_TV_LIVE_01'), brake=ac.StructItem.float(), fuel=ac.StructItem.float(),
    gas=ac.StructItem.float(), gear=ac.StructItem.int32(), w0=ac.StructItem.float(), w1=ac.StructItem.float(),
    w2=ac.StructItem.float(), w3=ac.StructItem.float()}
end
pcall(function()
  TV.channel=ac.OnlineEvent(schema(),function(src,m)
    if not src or not m or src.isConnected==false or not isHudClient() then return end
    local i=src.index
    if not i or i==0 then return end
    TV.remote[i]={t=S.now,slot=src.sessionID,name=try(ac.getDriverName,i),
      gas=number(m.gas,1),brake=number(m.brake,1),fuel=number(m.fuel,1500),
      gear=m.gear>=-1 and m.gear<=12 and m.gear or nil,
      tyres={number(m.w0,1),number(m.w1,1),number(m.w2,1),number(m.w3,1)}}
  end)
end)
local function readings(r)
  local car=r.car
  local packet=TV.remote[r.i]
  if packet and S.now-packet.t<1.5 and packet.slot==car.sessionID and packet.name==try(ac.getDriverName,r.i) then return packet end
  local phys=field(car,'physicsAvailable')==true or (r.i==0 and field(car,'physicsAvailable')~=false)
  local data={gear=field(car,'gear'),gas=number(field(car,'gas'),1),brake=number(field(car,'brake'),1),tyres={}}
  if phys then
    data.fuel=number(field(car,'fuel'),1500)
    for j=0,3 do data.tyres[j+1]=wear(car,j) end
  end
  return data
end

local function raceBase(cs)
  local sp = cs.lastSp or 0
  return (cs.total or 0) - sp + (sp > 0.5 and 1 or 0)   -- la meta mas cercana por delante (parrilla) o por detras
end

local function kcrOnState(ns, t, msg, code)
  if ns~='SafetyCar' then TV.scIn=false
  elseif code=='safety_car' then
    local txt=msg:upper()
    if txt:find('CANCEL') or txt:find('DESPLEGADO') then TV.scIn=false
    elseif txt:find('IN THIS LAP') or txt:find('ESTA VUELTA') then TV.scIn=true end
  end
  local K = S.kcr
  local prev = K.state
  -- reloj deportivo: misma regla que SessionState.SetExternalRaceRunning del servidor
  local c = K.clock
  if c.running then c.elapsed = c.elapsed + math.max(0, t - c.since) end
  c.running = KCR_CLOCK_RUNS[ns] == true
  c.since = t
  if KCR_FRESH[ns] or (prev == 'Finished' and ns ~= 'Finished' and not c.running) then
    c.elapsed = 0
    c.known = KCR_FRESH[ns] or c.known
  end
  K.state = ns
  if KCR_FRESH[ns] then
    K.armed, K.started = true, false            -- carrera nueva: todavia no ha empezado
    for _, cs in pairs(S.cars) do cs.rbase = nil end
  elseif ns == 'Green' and K.armed and not K.started then
    K.started = true                            -- bandera verde oficial: aqui empieza la vuelta 1
    for _, cs in pairs(S.cars) do
      if cs.total then cs.rbase = raceBase(cs) end
    end
  end
end

-- Milisegundos de carrera deportiva transcurridos, o nil si no se ha visto el inicio (script cargado a media carrera)
local function raceElapsedMs()
  local c = S.kcr.clock
  if not c.known then return nil end
  local e = c.elapsed
  if c.running then e = e + math.max(0, S.now - c.since) end
  return e * 1000
end

-- Progreso de carrera en vueltas (0 = linea de salida). Sin datos de KCRLeague usa el contador del juego.
local function raceProgress(cs)
  local K = S.kcr
  if K.armed then
    if not K.started then return 0 end
    if cs.total and not cs.rbase then cs.rbase = raceBase(cs) end   -- coche que aparece tras la salida
  end
  return (cs.total or 0) - (cs.rbase or 0)
end

local function resetAll()
  TV.remote,TV.scIn={},false
  S.cars = {}
  S.bestSec = {}
  S.bestLap = nil
  S.kcr.clock = { elapsed = 0, running = false, since = 0, known = false }
  S.kcr.state, S.kcr.armed, S.kcr.started = nil, false, false   -- 'pending' se conserva: un evento puede llegar justo al cambiar de sesion
end

local function hashColor(str)
  local h = 0
  for i = 1, #str do h = (h * 31 + str:byte(i)) % 360 end
  -- HSV (h, 0.65, 0.95) -> RGB
  local s, v = 0.65, 0.95
  local c = v * s
  local x = c * (1 - math.abs((h / 60) % 2 - 1))
  local m = v - c
  local r, g, b = 0, 0, 0
  if h < 60 then r, g, b = c, x, 0
  elseif h < 120 then r, g, b = x, c, 0
  elseif h < 180 then r, g, b = 0, c, x
  elseif h < 240 then r, g, b = 0, x, c
  elseif h < 300 then r, g, b = x, 0, c
  else r, g, b = c, 0, x end
  return { r + m, g + m, b + m }
end

-- Mayusculas con tildes: string.upper no toca los caracteres UTF-8 de dos bytes (a con tilde, enie...)
local function upperUtf8(s)
  s = s:upper():gsub('\195([\160-\182\184-\190])', function(c) return '\195' .. string.char(c:byte() - 32) end)
  return s
end

local function driverLabel(full)
  full = full or ''
  full = full:gsub('^%s+', ''):gsub('%s+$', '')
  if full == '' then return '---' end
  local surname = full:match('([^%s]+)$') or full
  if CONFIG.nameFormat == 'full' then return upperUtf8(full) end
  if CONFIG.nameFormat == 'tla' then return upperUtf8(surname:match('^' .. ('[^\128-\191]?[\128-\191]*'):rep(3))) end
  return upperUtf8(surname)
end

local function utf8char(c)
  if c < 0x80 then return string.char(c) end
  if c < 0x800 then return string.char(0xC0 + math.floor(c / 64), 0x80 + c % 64) end
  return string.char(0xE0 + math.floor(c / 4096), 0x80 + math.floor(c / 64) % 64, 0x80 + c % 64)
end

-- Decodifica los escapes de una cadena JSON (\uXXXX, \", \\, \/)
local function jsonString(s)
  s = s:gsub('\\u(%x%x%x%x)', function(h) return utf8char(tonumber(h, 16)) end)
  s = s:gsub('\\(["\\/])', '%1')
  return s
end

-- Valor de texto de un campo JSON simple ("clave": "valor"), respetando comillas escapadas
local function jsonField(txt, key)
  if not txt then return nil end
  local _, e = txt:find('"' .. key .. '"%s*:%s*"')
  if not e then return nil end
  local i, n = e + 1, #txt
  while i <= n do
    local c = txt:sub(i, i)
    if c == '\\' then i = i + 2
    elseif c == '"' then return jsonString(txt:sub(e + 1, i - 1))
    else i = i + 1 end
  end
  return nil
end

-- Ultimo recurso si no se puede leer ui_car.json: 'emka_lexus_rc_f_gt3' -> 'Emka Lexus RC F GT3'
local function prettyId(id)
  local out = {}
  for tok in (id or ''):gmatch('[^_%-%s]+') do
    if tok:match('^%a+%d+$') or #tok <= 3 then out[#out + 1] = tok:upper()
    else out[#out + 1] = tok:sub(1, 1):upper() .. tok:sub(2):lower() end
  end
  return table.concat(out, ' ')
end

-- ============================================================================
-- LISTADO SteamID -> NOMBRE
-- CSP no deja leer el SteamID de otros pilotos (ac.getUserSteamID solo da el propio), pero AssettoServer
-- publica en /api/details, por slot, ID = SHA1('antarcticfurseal' .. SteamID) (ACTcpClient.IdFromGuid).
-- Se calcula ese mismo ID para cada SteamID del listado y se comparan.
-- ============================================================================
local IDS_POLL, IDS_RETRY, IDS_TIMEOUT = 30, 5, 40     -- segundos: repaso, minimo entre peticiones, sin respuesta
S.ids = { byHash = nil, count = 0, slots = {}, nextT = 0, busy = false, status = 'sin consultar' }

-- SHA-1 en hexadecimal de un texto corto (hasta 55 bytes: un solo bloque)
local function sha1Short(msg)
  local band, bor, bxor, bnot, rol = bit.band, bit.bor, bit.bxor, bit.bnot, bit.rol
  local data = msg .. '\128' .. ('\0'):rep(55 - #msg)
  local w = {}
  for k = 0, 13 do
    local a, b, c, d = data:byte(k * 4 + 1, k * 4 + 4)
    w[k] = bor(a * 16777216, b * 65536, c * 256, d)
  end
  w[14], w[15] = 0, #msg * 8
  for k = 16, 79 do w[k] = rol(bxor(w[k - 3], w[k - 8], w[k - 14], w[k - 16]), 1) end
  local h = { 0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0 }
  local a, b, c, d, e = h[1], h[2], h[3], h[4], h[5]
  for k = 0, 79 do
    local f, q
    if k < 20 then f, q = bor(band(b, c), band(bnot(b), d)), 0x5A827999
    elseif k < 40 then f, q = bxor(b, c, d), 0x6ED9EBA1
    elseif k < 60 then f, q = bor(band(b, c), band(b, d), band(c, d)), 0x8F1BBCDC
    else f, q = bxor(b, c, d), 0xCA62C1D6 end
    a, b, c, d, e = band(rol(a, 5) + f + e + q + w[k], 0xFFFFFFFF), a, rol(b, 30), c, d
  end
  local out = {}
  for k, v in ipairs({ a, b, c, d, e }) do out[k] = string.format('%08x', (h[k] + v) % 4294967296) end
  return table.concat(out)
end

local function buildDriverList()
  local I = S.ids
  I.byHash, I.count = {}, 0
  for id, name in pairs(CONFIG.driverNames or {}) do
    if type(id) ~= 'string' or not id:match('^%d+$') or #id ~= 17 then
      -- sin comillas, Lua redondea las ultimas cifras y el SteamID ya no seria el mismo
      logOnce('driverNames: SteamID no valido (17 cifras y entre comillas): ' .. tostring(id))
      I.bad = (I.bad or 0) + 1
    elseif type(name) == 'string' and name:match('%S') then
      local ok, h = pcall(sha1Short, 'antarcticfurseal' .. id)
      if ok then I.byHash[h] = name I.count = I.count + 1
      else logOnce('driverNames: no se pudo calcular el ID: ' .. tostring(h)) end
    end
  end
end

-- Nombre de AC de cada slot conectado
local function acNamesBySlot(sim)
  local out = {}
  for i = 0, (sim.carsCount or 0) - 1 do
    local car = ac.getCar(i)
    if car and car.isConnected then out[slotOf(car, i)] = try(ac.getDriverName, i) or '' end
  end
  return out
end

local function applyDetails(before, body)
  local data = JSON.parse(body)
  local list = data and data.players and data.players.Cars
  if type(list) ~= 'table' then error('respuesta sin players.Cars', 0) end
  local now, slots, hits = acNamesBySlot(ac.getSim()), {}, 0
  for k, c in ipairs(list) do
    local slot = k - 1                                   -- el servidor lista los coches en el orden de la entry list
    local name = now[slot]
    -- si el piloto del slot ha cambiado durante la peticion, el ID podria ser del anterior: se repite
    if name and name == before[slot] and c.IsConnected and type(c.ID) == 'string' and c.ID ~= '' then
      local listed = S.ids.byHash[c.ID:lower()]
      slots[slot] = { ac = name, listed = listed }
      if listed then hits = hits + 1 end
    end
  end
  S.ids.slots = slots
  S.ids.status = hits .. ' en pista reconocidos'
end

local function updateDriverIds(sim)
  local I = S.ids
  if not isHudClient() then return end
  if not I.byHash then buildDriverList() end
  if I.count == 0 or not isHudClient() then return end
  if I.busy and S.now - I.sentT < IDS_TIMEOUT then return end
  local names, missing = acNamesBySlot(sim), false
  for slot, name in pairs(names) do
    local e = I.slots[slot]
    if not e or e.ac ~= name then missing = true end     -- piloto nuevo en ese slot
  end
  if S.now < I.nextT and not (missing and S.now - (I.sentT or -100) >= IDS_RETRY) then return end
  local ip, port = try(ac.getServerIP), try(ac.getServerPortHTTP)
  if not ip or not port or port <= 0 then I.status = 'sin servidor' return end
  I.busy, I.sentT, I.nextT = true, S.now, S.now + IDS_POLL
  I.req = (I.req or 0) + 1
  local req = I.req
  web.get('http://' .. ip .. ':' .. port .. '/api/details', function(err, res)
    if req ~= I.req then return end                      -- respuesta tardia de una peticion ya descartada
    I.busy = false
    local ok, e = pcall(function()
      if err and err ~= '' then error(tostring(err), 0) end
      if not res or res.status ~= 200 then error('HTTP ' .. tostring(res and res.status), 0) end
      applyDetails(names, res.body)
    end)
    if not ok then
      I.status = 'error: ' .. tostring(e)
      logOnce('listado de pilotos, /api/details: ' .. tostring(e))
    end
  end)
end

-- Nombre del listado o, si el piloto no esta (o aun no se ha identificado), el de AC
local function driverName(i)
  local name = try(ac.getDriverName, i) or ''
  local e = S.ids.slots[slotOf(ac.getCar(i), i)]
  if e and e.listed and e.ac == name then return e.listed end
  return name
end

local function refreshInfo(i, cs)
  local carId = try(ac.getCarID, i) or ''
  local skin = try(ac.getCarSkinID, i) or ''
  local name = driverName(i)
  local skinTeam, carName, num
  local slot=slotOf(ac.getCar(i),i)
  local root = try(ac.getFolder, (ac.FolderID or {}).ContentCars)
  if root and carId ~= '' then
    if skin ~= '' then
      local txt = readFile(root .. '/' .. carId .. '/skins/' .. skin .. '/ui_skin.json')
      skinTeam = jsonField(txt, 'team')
      num=jsonField(txt,'number') or (txt and txt:match('"number"%s*:%s*(%d+)'))
    end
    carName = jsonField(readFile(root .. '/' .. carId .. '/ui/ui_car.json'), 'name')
  end
  -- nombre visual del coche (ui_car.json); nunca el id crudo
  if not carName or carName == '' then carName = prettyId(carId) end
  if skinTeam == '' then skinTeam = nil end
  -- clave interna para colores y escudos (CONFIG.teamBadges / teamColors): equipo del skin o id del coche
  local function value(v)
    if v~=nil and tostring(v):match('%S') then return tostring(v) end
  end
  num=value(CONFIG.numbers[slot]) or value(num) or value(try(ac.getDriverNumber,i)) or value(try(ac.getCarNumber,i)) or '—'
  skinTeam=value(skinTeam) or value(try(ac.getDriverTeam,i)) or CONFIG.teams[slot]
  carName=value(carName) or value(try(ac.getCarName,i)) or 'Coche —'
  local team = skinTeam or carId
  local badge = CONFIG.teamBadges[team]
  if not badge and root and carId ~= '' then badge = root .. '/' .. carId .. '/ui/badge.png' end
  cs.info = {
    carId = carId, name = name, label = driverLabel(name), team = team,
    num = num:gsub('^#',''), carName = carName, skinTeam = skinTeam,
    color = CONFIG.teamColors[team] or hashColor(team), badge = badge,
  }
  cs.infoT = S.now
end

local function getInfo(i, cs)
  local name = driverName(i)
  if not cs.info or cs.info.name ~= name or S.now - cs.infoT > 5 then refreshInfo(i, cs) end
  return cs.info
end

-- Neumatico: devuelve {label, color{r,g,b}}
local function tyreOf(i, car)
  local ci = car.compoundIndex or 0
  local carId = try(ac.getCarID, i) or ''
  local key = carId .. ':' .. tostring(ci)
  local hit = S.tyreCache[key]
  if hit then return hit end
  local short = try(ac.getTyresName, i, ci)
  local long = try(ac.getTyresLongName, i, ci)
  if not short and not long then return { label = '?', color = { 0.6, 0.6, 0.6 } } end
  local s = (short or ''):upper()
  local l = (long or ''):lower()
  local res = CONFIG.tyres[s]
  if not res then
    if l:find('wet') or l:find('rain') or l:find('full') then res = CONFIG.tyres.W
    elseif l:find('inter') then res = CONFIG.tyres.I
    elseif l:find('ultra') or l:find('super') then res = CONFIG.tyres.SS
    elseif l:find('soft') then res = CONFIG.tyres.S
    elseif l:find('medium') then res = CONFIG.tyres.M
    elseif l:find('hard') then res = CONFIG.tyres.H
    end
  end
  if not res then
    local lab = (s ~= '' and s:sub(1, 1)) or (l ~= '' and l:sub(1, 1):upper()) or '?'
    res = { label = lab, color = { 0.80, 0.80, 0.80 } }
  end
  S.tyreCache[key] = res
  return res
end

-- ============================================================================
-- ACTUALIZACION (progreso, gaps, sectores)
-- ============================================================================
local function recordSector(cs, idx, ms, valid)
  local cur = cs.cur
  if not valid or ms <= 0 then
    cur.s[idx] = false
    return
  end
  local col = 'yellow'
  local gb = S.bestSec[idx]
  local pb = cs.pb[idx]
  if not gb or ms < gb then
    col = 'purple'
    S.bestSec[idx] = ms
  end
  if not pb or ms < pb then
    if col ~= 'purple' then col = 'green' end
    cs.pb[idx] = ms
  end
  cur.s[idx] = ms
  cur.col[idx] = col
end

-- Tiempo de la vuelta en curso (ms). Usa el cronometro del juego y, si no existe, uno propio
-- que arranca al pasar por meta.
local function lapMs(cs, car)
  local v = try(function() return car.lapTimeMs end)
  if type(v) == 'number' and v >= 0 then return v end
  return (S.now - (cs.lapT0 or S.now)) * 1000
end

-- Perfil de la vuelta: para cada checkpoint (0..N-1) los ms desde meta, interpolando entre frames.
-- Al cruzar meta el perfil terminado pasa a profDone y empieza uno nuevo.
local function recordProfile(cs, car, sp)
  local ms = lapMs(cs, car)
  local pos = sp * N
  local prev = cs.profPos
  if prev == nil then
    cs.prof = {}
  elseif pos < prev - N / 2 then
    cs.profDone = cs.prof            -- el spline dio la vuelta: este perfil esta terminado
    cs.wrapT = S.now
    cs.prof = { [0] = 0 }
  elseif pos > prev then
    for c = math.floor(prev) + 1, math.floor(pos) do
      local f = (c - prev) / (pos - prev)
      cs.prof[c] = cs.profMs + (ms - cs.profMs) * f
    end
  end
  cs.profPos, cs.profMs = pos, ms
end

-- Si la vuelta es la mejor personal y su perfil esta completo, pasa a ser la referencia del delta.
local function promoteProfile(cs, p, total)
  if not p then return end
  local cnt = 0
  for _ in pairs(p) do cnt = cnt + 1 end
  if cnt >= N * 0.97 then
    p[N] = total
    cs.bestProf = p
  end
end

-- Delta (ms) de la vuelta en curso contra la mejor personal en el mismo punto de la pista.
local function deltaMs(cs, car)
  local bp = cs.bestProf
  if not bp or cs.cur.pit then return nil end
  local pos = (car.splinePosition or 0) * N
  local c = math.floor(pos)
  local r0, r1 = bp[c], bp[c + 1]
  if not r0 or not r1 then return nil end
  return lapMs(cs, car) - (r0 + (r1 - r0) * (pos - c))
end

local function finishLap(cs, car)
  local cur = cs.cur
  local n = #S.secStart
  local total = car.previousLapTimeMs
  -- perfil de la vuelta que acaba de terminar: si el spline ya dio la vuelta (hace menos de 5 s) es
  -- profDone; si lapCount cambio antes que el spline, todavia es el perfil en curso
  local profile
  if cs.wrapT and S.now - cs.wrapT < 5 then
    profile = cs.profDone
  else
    profile = cs.prof
    cs.prof = {}
  end
  cs.wrapT = nil
  local lap = { s = cur.s, col = cur.col, pit = cur.pit, lapMs = nil, lapCol = nil }
  local ok = validTime(total) and not cur.pit
  if ok then
    local sum = 0
    for k = 1, n - 1 do
      if not cur.s[k] then ok = false break end
      sum = sum + cur.s[k]
    end
    if ok then
      local lastMs = total - sum
      if lastMs > 0 then
        -- el ultimo sector se calcula con el tiempo oficial de vuelta
        local saveCur = cs.cur
        cs.cur = lap
        recordSector(cs, n, lastMs, true)
        cs.cur = saveCur
        lap.lapMs = total
        local col = 'yellow'
        if not S.bestLap or total < S.bestLap then col = 'purple' S.bestLap = total end
        if not cs.pbLap or total < cs.pbLap then
          if col ~= 'purple' then col = 'green' end
          cs.pbLap = total
          promoteProfile(cs, profile, total)
        end
        lap.lapCol = col
      else
        lap.s[n] = false
      end
    end
  end
  if not lap.lapMs then
    if validTime(total) then lap.lapMsInvalid = total end
    lap.s[n] = lap.s[n] or false
  end
  cs.last = lap
  cs.cur = newLap()
end

local function updateSectors(cs, car, sp)
  local t = S.now
  local idx = sectorIndex(sp)
  local n = #S.secStart
  if car.isInPitlane then cs.cur.pit = true cs.secPit = true end
  if cs.secIdx == nil then
    cs.secIdx = idx
    cs.secStartT = t
    cs.lapT0 = t
    cs.secPit = true      -- sector empezado a medias: no vale
    cs.cur.pit = true     -- vuelta incompleta: no vale
    return
  end
  if idx == cs.secIdx then return end
  if idx == cs.secIdx + 1 then
    recordSector(cs, cs.secIdx, (t - cs.secStartT) * 1000, not cs.secPit)
    cs.secIdx = idx
    cs.secStartT = t
    cs.secPit = car.isInPitlane and true or false
  elseif idx == 1 and cs.secIdx == n then
    -- cruce de meta en el spline: el ultimo sector se cierra con previousLapTimeMs
    cs.secIdx = 1
    cs.secStartT = t
    cs.lapT0 = t
    cs.secPit = car.isInPitlane and true or false
  else
    -- salto (reset/teleport): la vuelta deja de ser valida
    cs.secIdx = idx
    cs.secStartT = t
    cs.secPit = true
    cs.cur.pit = true
  end
end

local function updateProgress(cs, car, dt)
  local sp = car.splinePosition or 0
  local t = S.now
  if cs.lastSp == nil then
    local total = (car.lapCount or 0) + sp
    if (car.lapCount or 0) == 0 and sp > 0.5 then total = sp - 1 end   -- parrilla antes de meta
    cs.total = total
    cs.lastSp = sp
    cs.lastT = t
    cs.cp = math.floor(total * N)
    cs.firstCp = cs.cp
    cs.times[cs.cp] = t
    return sp
  end
  local d = sp - cs.lastSp
  if d < -0.5 then d = d + 1 elseif d > 0.5 then d = d - 1 end
  cs.total = cs.total + d
  cs.lastSp = sp
  local newcp = math.floor(cs.total * N)
  if newcp > cs.cp then
    local span = newcp - cs.cp
    for c = cs.cp + 1, newcp do
      cs.times[c] = cs.lastT + (t - cs.lastT) * (c - cs.cp) / span
      cs.times[c - 2 * N - 2] = nil
    end
    cs.cp = newcp
  elseif newcp < cs.cp - 3 then
    cs.cp = newcp   -- marcha atras / reset: no tocamos tiempos
  end
  cs.lastT = t
  return sp
end

local function updateCar(i, car, dt)
  local cs = getCS(i)
  local lc = car.lapCount or 0
  if cs.lapCount ~= nil and lc < cs.lapCount then
    -- sesion reiniciada
    S.cars[i] = nil
    cs = getCS(i)
  end
  local sp = updateProgress(cs, car, dt)
  updateSectors(cs, car, sp)
  recordProfile(cs, car, sp)
  if cs.lapCount ~= nil and lc > cs.lapCount then finishLap(cs, car) end
  cs.lapCount = lc
  return cs
end

local function sessionInfo(sim)
  local kind = 'practice'
  local sess = try(ac.getSession, sim.currentSessionIndex)
  local t = sim.raceSessionType
  if t == nil and sess then t = sess.type end
  if ac.SessionType then
    if t == ac.SessionType.Race then kind = 'race'
    elseif t == ac.SessionType.Qualify then kind = 'qualy' end
  end
  local laps = sess and tonumber(sess.laps) or 0
  local timed = sess and sess.isTimedRace or false
  S.raceMinutes = nil
  if kind == 'race' then
    -- Con KCRLeague el cliente recibe TIME=0 / LAPS=9999 (el reglamento real no viaja al cliente):
    -- el objetivo se toma de CONFIG; si no hay, del juego solo cuando es un valor real.
    if laps >= 9999 then laps = 0 end
    if (CONFIG.raceMinutes or 0) > 0 then
      timed, laps, S.raceMinutes = true, (CONFIG.raceLaps or 0), CONFIG.raceMinutes
    elseif (CONFIG.raceLaps or 0) > 0 then
      timed, laps = false, CONFIG.raceLaps
    elseif timed then
      S.raceMinutes = tonumber(sess and sess.durationMinutes) or 0
      if S.raceMinutes <= 0 then S.raceMinutes = nil end
    end
  end
  return kind, laps, timed, sess
end

local function timeLeftMs(sim, sess)
  if sim.sessionTimeLeft then return sim.sessionTimeLeft end
  if sess and sess.durationMinutes and sim.currentSessionTime then
    return sess.durationMinutes * 60000 - sim.currentSessionTime
  end
  return nil
end

-- ============================================================================
-- ESTADO DE PISTA (banderas, Safety Car)
-- Manda la bandera del simulador (sim.raceFlagType), que es la que KCRLeague fuerza con /kcr race yellow on|off.
-- Lo que deduce el HUD (final por vueltas, coche parado) solo se usa si el simulador no muestra ninguna.
-- ============================================================================
-- Banderas que CSP puede presentar al cliente (sim.raceFlagType). Se resuelven por nombre
-- y si una no existe en tu version de CSP simplemente se ignora.
-- 4.o campo: true si la bandera afecta a TODA la pista y por tanto marca todos los sectores.
local FLAG_TABLE = {
  { 'SessionSuspended', 'RED FLAG',        'red',       true  },
  { 'PitLaneClosed',    'PIT LANE CLOSED', 'red',       false },
  { 'Code60',           'CODE 60',         'yellow',    true  },
  { 'Caution',          'AMARILLA',        'yellow',    false  },
  { 'SlowVehicle',      'SLOW VEHICLE',    'yellow',    false },
  { 'Ambulance',        'AMBULANCE',       'yellow',    false },
  { 'SessionFinished', 'FINAL', 'chequered', false },
  { 'Finished',         'CHEQUERED FLAG',  'chequered', false },
  { 'OneLapLeft',       'FINAL LAP',       'white',     false },
}

local function simFlag(sim)
  local ft, v = ac.FlagType, sim.raceFlagType
  if not ft or v == nil then return nil end
  for _, f in ipairs(FLAG_TABLE) do
    local e = ft[f[1]]
    if e ~= nil and v == e then return f end
  end
  return nil
end

local function updateTrack(sim, kind, laps, timed)
  local sc = { present = false, active = false }
  local hz, hzList = {}, {}
  local movers, leader = 0, 0
  for i = 0, (sim.carsCount or 0) - 1 do
    local car = ac.getCar(i)
    if car and car.isConnected then
      local slot = slotOf(car, i)
      if inList(CONFIG.safetyCarSlots, slot) then
        sc.present = true
        if not car.isInPitlane and not field(car,'isInPit') then sc.active = true end
      elseif not inList(CONFIG.hiddenSlots, slot) then
        local cs = getCS(i)
        local v = car.speedKmh or 0
        local prog = raceProgress(cs)
        if cs.total and prog > leader then leader = prog end
        if car.isInPitlane or field(car,'isInPit') or KCR_FRESH[S.kcr.state] or S.kcr.state=='RollingStart' then
          cs.wasMoving = false
          cs.stopT = nil
        elseif v > 40 then
          movers = movers + 1
          cs.wasMoving = true
          cs.stopT = nil
        elseif v < CONFIG.stoppedSpeedKmh and cs.wasMoving then
          cs.stopT = cs.stopT or S.now
          if S.now - cs.stopT >= CONFIG.stoppedSeconds then
            local k = sectorIndex(car.splinePosition or 0)
            if not hz[k] then hz[k] = true hzList[#hzList + 1] = k end
          end
        else
          cs.stopT = nil
        end
      end
    end
  end
  table.sort(hzList)
  -- sin coches rodando (bandera roja, final de sesion, parrilla) no hay peligro local que avisar
  if movers == 0 then hz, hzList = {}, {} end

  local f = simFlag(sim)
  local state=S.kcr.state
  local waiting=KCR_FRESH[state] or state=='RollingStart' or (not state and field(sim,'isSessionStarted')==false)
  if waiting then hz,hzList={},{} end
  if f and f[3]=='yellow' then
    local index=field(sim,'raceFlagCause')
    local cause=index and index>=0 and try(ac.getCar,index)
    if waiting or (cause and (cause.isInPitlane or field(cause,'isInPit'))) then f=nil
    elseif cause then hz[sectorIndex(cause.splinePosition or 0)]=true end
  end
  -- Con KCRLeague en Green o Yellow no hay periodo de Safety Car, aunque su coche este fuera de boxes
  local scOff = S.kcr.state == 'Green' or S.kcr.state == 'Yellow'
  local derivedFinish = kind == 'race' and laps and laps > 0 and not timed and leader >= laps
  local derivedLast = kind == 'race' and laps and laps > 1 and not timed
                      and leader >= laps - 1 and leader < laps

  -- T.all: color con el que se marcan TODOS los sectores (bandera de pista completa).
  -- Si es nil, solo se marcan los sectores con un coche parado (T.hz).
  local T = { key = 'clear', text = 'TRACK CLEAR', color = 'green', hz = hz, sc = sc, all = nil }
  if state=='RedFlag' or state=='RedFlagFormation' then
    T.key,T.text,T.color,T.all='red','BANDERA ROJA','red','red'
  elseif state=='Finished' then
    T.key,T.text,T.color='chequered','FINAL','chequered'
  elseif f and f[3] == 'red' then
    T.key, T.text, T.color = 'red', f[2], 'red'
    if f[4] then T.all = 'red' end
  elseif state=='SafetyCar' then
    T.key,T.text,T.color,T.all='sc',TV.scIn and 'SC IN THIS LAP' or 'SAFETY CAR','orange','orange'
  elseif state=='FCY' then
    T.key,T.text,T.color,T.all='fcy','FCY  /  LIMITADOR','yellow','yellow'
  elseif state=='Yellow' then
    T.key,T.text,T.color,T.all='yellow','AMARILLA GENERAL','yellow','yellow'
  elseif waiting then
    T.key,T.text='grid',state=='Formation' and 'FORMACIÓN' or state=='RollingStart' and 'SALIDA LANZADA' or 'ESPERA'
  elseif sc.active and not scOff and not state then
    T.key, T.text, T.color, T.all = 'sc', 'SAFETY CAR', 'orange', 'orange'
  elseif (f and f[3] == 'chequered') or (derivedFinish and not f) then
    T.key, T.text, T.color = 'chequered', 'CHEQUERED FLAG', 'chequered'
  elseif (f and f[3] == 'yellow') or (CONFIG.stoppedCarBanner and not f and #hzList > 0) then
    local global = f and f[3] == 'yellow' and f[4]
    local txt = f and f[3] == 'yellow' and f[2] or 'YELLOW FLAG'
    if global then
      T.all = 'yellow'   -- amarilla en toda la pista: todos los sectores, sin lista de sectores
    elseif #hzList > 0 then
      local parts = {}
      for _, k in ipairs(hzList) do parts[#parts + 1] = 'S' .. k end
      txt = txt .. '  ' .. table.concat(parts, ' ')
    end
    T.key, T.text, T.color = 'yellow', txt, 'yellow'
  elseif (f and f[3] == 'white') or (derivedLast and not f) then
    T.key, T.text, T.color = 'white', f and f[3] == 'white' and f[2] or 'FINAL LAP', 'white'
  end
  S.track = T
end

-- Oculta/restaura la pastilla nativa de sesion de AC (mismo elemento y patron que usa KCRLeague).
local nativeReleaseRegistered = false
local function syncNativeHud()
  local want = (CONFIG.hideNativeSessionInfo and S.hud and isHudClient()) and true or false
  if want == S.nativeHidden then return end
  S.nativeHidden = want
  if type(ac.disableExtraHUDElements) ~= 'function' then
    logOnce('ac.disableExtraHUDElements no esta disponible: no se puede ocultar el HUD nativo')
    return
  end
  if want and not nativeReleaseRegistered and type(ac.onRelease) == 'function' then
    nativeReleaseRegistered = true
    pcall(ac.onRelease, function() pcall(ac.disableExtraHUDElements, 'sessionTime', false) end)
  end
  local ok, err = pcall(ac.disableExtraHUDElements, 'sessionTime', want)
  if not ok then logOnce('ac.disableExtraHUDElements fallo: ' .. tostring(err)) end
end

function script.update(dt)
  local ok, err = pcall(function()
    S.now = S.now + (dt or 0)
    local sim = ac.getSim()
    if not sim then return end
    if not S.secStart then S.secStart = try(loadSectors) or {0,1/3,2/3} end
    syncNativeHud()
    if S.sessionIdx ~= sim.currentSessionIndex then
      S.sessionIdx = sim.currentSessionIndex
      resetAll()
    end
    for i = 0, (sim.carsCount or 0) - 1 do
      local car = ac.getCar(i)
      if car and car.isConnected then
        local who=tostring(slotOf(car,i))..'/'..tostring(try(ac.getDriverName,i))
        if S.cars[i] and S.cars[i].who~=who then S.cars[i]=nil TV.remote[i]=nil end
        updateCar(i,car,dt).who=who
      else S.cars[i]=nil TV.remote[i]=nil end
    end
    local q = S.kcr.pending
    if #q > 0 then
      S.kcr.pending = {}
      for _, ev in ipairs(q) do kcrOnState(ev[1],ev[2],ev[3],ev[4]) end
    end
    local kind, laps, timed = sessionInfo(sim)
    updateTrack(sim, kind, laps, timed)
    local okIds, errIds = pcall(updateDriverIds, sim)
    if not okIds then S.ids.status = 'error: ' .. tostring(errIds) logOnce('listado de pilotos: ' .. tostring(errIds)) end
  end)
  if not ok then logOnce('update: ' .. tostring(err)) end
end

-- ============================================================================
-- ORDEN Y GAPS
-- ============================================================================
local function buildRows(sim, kind)
  local rows = {}
  for i = 0, (sim.carsCount or 0) - 1 do
    local car = ac.getCar(i)
    if car and car.isConnected then
      local cs = getCS(i)
      local info = getInfo(i, cs)
      local slot = slotOf(car, i)
      if not inList(CONFIG.hiddenSlots, slot) and not inList(CONFIG.safetyCarSlots, slot) then
        rows[#rows + 1] = {
          i = i, car = car, cs = cs, info = info,
          best = validTime(car.bestLapTimeMs) and car.bestLapTimeMs or nil,
          pos = car.racePosition or 0,
        }
      end
    end
  end
  if kind == 'race' then
    table.sort(rows, function(a, b)
      local pa = a.pos > 0 and a.pos or 1000
      local pb = b.pos > 0 and b.pos or 1000
      if pa ~= pb then return pa < pb end
      local ta, tb = a.cs.total or 0, b.cs.total or 0
      if ta ~= tb then return ta > tb end
      return a.i < b.i
    end)
  else
    table.sort(rows, function(a, b)
      if a.best and b.best then
        if a.best ~= b.best then return a.best < b.best end
        return a.i < b.i
      end
      if a.best then return true end
      if b.best then return false end
      return a.i < b.i
    end)
  end
  return rows
end

-- gap en segundos (a delante de b) o numero de vueltas de diferencia
local function raceGap(a, b, trackLen)
  local diff = raceProgress(a.cs)-raceProgress(b.cs)
  if diff<0 or (S.kcr.armed and not S.kcr.started) then return nil,0 end
  local laps = math.floor(diff + 1e-6)
  if laps >= 1 then return nil, laps end
  local c = b.cs.cp
  local ta = c and a.cs.times[c+math.floor(((a.cs.rbase or 0)-(b.cs.rbase or 0))*N+.5)]
  local tb = c and b.cs.times[c]
  if ta and tb and tb>=ta and ta>0 and c~=b.cs.firstCp and not (tb==ta and diff>.001) then return tb-ta,0 end
  if trackLen<=0 or (b.car.speedKmh or 0)<5 then return nil,0 end
  local speed = (b.car.speedKmh or 0) / 3.6
  return math.max(0, diff * trackLen / speed), 0,true
end

local function gapText(rows, k, kind, trackLen)
  local r = rows[k]
  if r.car.isInPitlane then return 'PIT', 'pit' end
  if kind == 'race' then
    if k == 1 then return 'LEADER', 'leader' end
    local ref = (S.mode == 'leader') and rows[1] or rows[k - 1]
    local sec, laps, approx = raceGap(ref, r, trackLen)
    if approx then return string.format("~%.1f",sec),"gap" end
    if laps and laps >= 1 then return string.format('+%d LAP%s', laps, laps > 1 and 'S' or ''), 'lapped' end
    return fmtGap(sec), 'gap'
  end
  -- practica / qualy
  if not r.best then return 'NO TIME', 'none' end
  if k == 1 then return fmtLap(r.best), 'leader' end
  local ref = (S.mode == 'leader') and rows[1] or rows[k - 1]
  return fmtGap((r.best - ref.best) / 1000), 'gap'
end

-- ============================================================================
-- DIBUJO
-- ============================================================================
local function rgb(c, a) return rgbm(c[1], c[2], c[3], a or 1) end

local COL = {
  bg       = function() return rgbm(0.04, ... (Tiempo restante: 33 KB)
