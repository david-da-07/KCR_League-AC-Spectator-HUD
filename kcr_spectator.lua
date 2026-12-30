--[[
  KCR Spectator TV 1.1 | T: TV, Y: rotación, F9: rótulos, F8: HUD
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
  hudSlots = { 22, 23, 24 },            -- slots en los que se dibuja el HUD.         Ej: { 21 }
  hiddenSlots = { 22, 23, 24 },         -- slots que NO salen en la torre de tiempos.  Ej: { 21 }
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
local function listenTV()
  TV.retry=S.now+3
  pcall(function()
  TV.channel=ac.OnlineEvent(schema(),function(src,m)
    if not src or not m or src.isConnected==false or not isHudClient() then return end
    local i=field(src,'index')
    if not i and src.sessionID then
      for j=1,ac.getSim().carsCount-1 do
        if field(ac.getCar(j),'sessionID')==src.sessionID then i=j break end
      end
    end
    if not i or i==0 then return end
    TV.remote[i]={t=S.now,slot=src.sessionID,name=try(ac.getDriverName,i),
      gas=number(m.gas,1),brake=number(m.brake,1),fuel=number(m.fuel,1500),
      gear=m.gear>=-1 and m.gear<=12 and m.gear or nil,
      tyres={number(m.w0,1),number(m.w1,1),number(m.w2,1),number(m.w3,1)}}
  end)
end)
end
listenTV()
local function readings(r)
  local car=r.car
  local packet=TV.remote[r.i]
  if not (packet and S.now-packet.t<1.5 and packet.slot==car.sessionID and packet.name==try(ac.getDriverName,r.i)) then packet=nil end
  local phys=field(car,'physicsAvailable')==true or r.i==0
  local data={gear=field(car,'gear'),gas=number(field(car,'gas'),1),brake=number(field(car,'brake'),1),tyres={}}
  if phys then
    data.fuel=number(field(car,'fuel'),1500)
    for j=0,3 do data.tyres[j+1]=wear(car,j) end
  end
  if packet then
    for _,key in ipairs({'fuel','gear','gas','brake','t'}) do data[key]=packet[key] or data[key] end
    for j=1,4 do data.tyres[j]=packet.tyres[j] or data.tyres[j] end
  end
  data.complete=data.fuel and data.tyres[1] and data.tyres[2] and data.tyres[3] and data.tyres[4]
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
    TV.fast=nil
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
  TV.full,TV.fast,TV.clock,TV.old,TV.nextRead=false,nil,nil,{},0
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

local paths={'apps/lua/KCRTV/kcr_clock.txt','kcr_clock.txt'}
pcall(function() table.insert(paths,1,ac.getFolder(ac.FolderID.Root)..'/apps/lua/KCRTV/kcr_clock.txt') end)
pcall(function() table.insert(paths,1,ac.getFolder(ac.FolderID.ScriptOrigin)..'/kcr_clock.txt') end)
local function syncClock()
  if S.now<(TV.nextRead or 0) then return end
  TV.nextRead=S.now+.25
  TV.clock=nil
  for _,p in ipairs(paths) do
    local stamp,mode,left,total,done,running,finish=(readFile(p) or ''):match('^(%d+) (%a+) (%d+) (%d+) (%d+) (%d) (%d)$')
    if stamp and os and os.time and math.abs(os.time()-tonumber(stamp)/1000)<3 then
      TV.clock={mode=mode,left=tonumber(left),total=tonumber(total),done=tonumber(done),paused=running=='0',finish=finish=='1'}
      return
    end
  end
end
local function checkFastest(sim,kind)
  if kind~='race' then TV.fast=nil TV.old={} return end
  local waiting=KCR_FRESH[S.kcr.state] or (S.kcr.armed and not S.kcr.started) or field(sim,'isSessionStarted')==false
  if waiting then TV.fast=nil end
  TV.old=TV.old or {}
  for i,cs in pairs(S.cars) do
    local car=ac.getCar(i)
    local slot=slotOf(car,i)
    local ms=car.bestLapTimeMs
    if waiting then TV.old[cs.who]=ms
    elseif not inList(CONFIG.hiddenSlots,slot) and not inList(CONFIG.safetyCarSlots,slot)
      and validTime(ms) and ms~=TV.old[cs.who] and (not TV.fast or ms<TV.fast.ms) then
      local info=getInfo(i,cs)
      TV.fast={who=cs.who,name=info.name,num=info.num,ms=ms,t=S.now}
    end
  end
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
    if not TV.channel and S.now>=(TV.retry or 0) then listenTV() end
    if kind=='race' and not sim.isReplayActive then pcall(syncClock) else TV.clock=nil end
    checkFastest(sim,kind)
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
  bg       = function() return rgbm(0.04, 0.04, 0.06, 0.88) end,
  bgHead   = function() return rgbm(0.10, 0.10, 0.15, 0.95) end,
  bgFocus  = function() return rgbm(0.22, 0.22, 0.32, 0.95) end,
  white    = function() return rgbm(1, 1, 1, 1) end,
  dim      = function() return rgbm(0.65, 0.65, 0.70, 1) end,
  pit      = function() return rgbm(0.25, 0.85, 1.00, 1) end,
  purple   = function() return rgbm(0.75, 0.35, 1.00, 1) end,
  green    = function() return rgbm(0.10, 0.90, 0.35, 1) end,
  yellow   = function() return rgbm(1.00, 0.85, 0.05, 1) end,
  throttle = function() return rgbm(0.10, 0.90, 0.30, 1) end,
  brake    = function() return rgbm(0.95, 0.12, 0.12, 1) end,
}

local function sectorColor(name)
  if name == 'purple' then return COL.purple() end
  if name == 'green' then return COL.green() end
  if name == 'yellow' then return COL.yellow() end
  return COL.dim()
end

local function drawText(str, size, x, y, col)
  ui.dwriteDrawText(str, size, vec2(x, y), col)
end

local function drawTextRight(str, size, xr, y, col)
  local w = 0
  local m = try(ui.measureDWriteText, str, size)
  if m and m.x then w = m.x else w = #str * size * 0.55 end
  ui.dwriteDrawText(str, size, vec2(xr - w, y), col)
end

local function drawTextCenter(str, size, xc, y, col)
  local w = 0
  local m = try(ui.measureDWriteText, str, size)
  if m and m.x then w = m.x else w = #str * size * 0.55 end
  ui.dwriteDrawText(str, size, vec2(xc - w / 2, y), col)
end

local function drawTyre(cx, cy, r, tyre)
  ui.drawCircleFilled(vec2(cx, cy), r, rgbm(0.02, 0.02, 0.03, 1), 24)
  ui.drawCircle(vec2(cx, cy), r - 1.5, rgb(tyre.color), 24, math.max(2, r * 0.28))
  drawTextCenter(tyre.label, r * 1.15, cx, cy - r * 0.72, COL.white())
end

local function drawTower(rows, kind, sim, laps, timed, sess, u, focusIdx, trackLen)
  local x0, y0 = 24 * u, 60 * u
  local W, headH, rowH = 410 * u, 38 * u, 30 * u
  local count = math.min(#rows, CONFIG.maxRows)
  S.hit = {}   -- rectangulos clicables de esta frame (lo usa handleFocusInput)

  -- cabecera
  ui.drawRectFilled(vec2(x0, y0), vec2(x0 + W, y0 + headH), COL.bgHead(), 4 * u, 3)
  local title
  if kind == 'race' then
    local lead = rows[1] and raceProgress(rows[1].cs) or 0
    local lap = math.max(1, math.floor(lead) + 1)
    local c=TV.clock
    local left,paused
    if c then
      lap=c.done+1
      if c.mode=='time' then left=c.left paused=c.paused else laps=c.total end
    elseif S.raceMinutes and raceElapsedMs() then
      left=math.max(0,S.raceMinutes*60000-raceElapsedMs())
      paused=not S.kcr.clock.running
    elseif timed or (laps or 0)==0 then
      local raw=timeLeftMs(sim,sess)
      if raw and raw<604800000 and (raw>0 or timed and raw==0) then left=raw end
    end
    title='VUELTA '..lap
    if left then title=title..'   '..fmtClock(math.ceil(left/1000)*1000)..(paused and '  II' or '')
    elseif laps and laps>0 then title=title..'/'..laps..'   RESTAN '..math.max(0,laps-lap+1)
    else title=title..'   --:--' end
    if (c and c.finish) or S.kcr.state=='Finished' or (not left and laps and laps>0 and lap>laps) then title='FINAL' end
  elseif kind == 'qualy' then
    title = 'QUALY  ' .. fmtClock(timeLeftMs(sim, sess))
  else
    title = 'PRACTICE  ' .. fmtClock(timeLeftMs(sim, sess))
  end
  drawText(title, (kind=='race' and 18 or 21) * u, x0 + 12 * u, y0 + 6 * u, COL.white())
  drawTextRight(S.mode == 'leader' and 'LEADER' or 'INTERVAL', 13 * u, x0 + W - 12 * u, y0 + 12 * u, COL.dim())

  -- cuerpo
  local by = y0 + headH
  ui.drawRectFilled(vec2(x0, by), vec2(x0 + W, by + rowH * count), COL.bg(), 4 * u, 12)
  for k = 1, count do
    local r = rows[k]
    local y = by + (k - 1) * rowH
    S.hit[#S.hit + 1] = { x1 = x0, y1 = y, x2 = x0 + W, y2 = y + rowH, idx = r.i }
    if r.i == focusIdx then
      ui.drawRectFilled(vec2(x0, y), vec2(x0 + W, y + rowH), COL.bgFocus())
    elseif S.hover == r.i then
      ui.drawRectFilled(vec2(x0, y), vec2(x0 + W, y + rowH), rgbm(1, 1, 1, 0.10))
    end
    local vr=TV.fast and TV.fast.who==r.cs.who
    -- posicion
    ui.drawRectFilled(vec2(x0 + 4 * u, y + 3 * u), vec2(x0 + 34 * u, y + rowH - 3 * u), vr and COL.purple() or rgbm(0.95, 0.95, 0.95, 1), 3 * u)
    drawTextCenter(tostring(k), 17 * u, x0 + 19 * u, y + 5 * u, rgbm(0.05, 0.05, 0.08, 1))
    -- color de equipo
    ui.drawRectFilled(vec2(x0 + 38 * u, y + 3 * u), vec2(x0 + 42 * u, y + rowH - 3 * u), rgb(r.info.color))
    -- escudo
    if r.info.badge then
      pcall(ui.drawImage, r.info.badge, vec2(x0 + 47 * u, y + 3 * u), vec2(x0 + 47 * u + (rowH - 6 * u), y + rowH - 3 * u),
        rgbm(1, 1, 1, 1), vec2(0, 0), vec2(1, 1), true)
    end
    -- nombre
    drawText(r.info.label, 17 * u, x0 + 82 * u, y + 5 * u, COL.white())
    -- gap
    local txt, st = gapText(rows, k, kind, trackLen)
    local gcol = COL.white()
    if st == 'pit' then gcol = COL.pit()
    elseif st == 'none' or st == 'lapped' then gcol = COL.dim() end
    drawTextRight(txt, 16 * u, x0 + W - 46 * u, y + 6 * u, gcol)
    -- neumatico
    drawTyre(x0 + W - 22 * u, y + rowH / 2, 10 * u, tyreOf(r.i, r.car))
    if k < count then
      ui.drawLine(vec2(x0 + 4 * u, y + rowH), vec2(x0 + W - 4 * u, y + rowH), rgbm(1, 1, 1, 0.06), 1)
    end
  end
end

local function textWidth(str, size)
  local m = try(ui.measureDWriteText, str, size)
  if m and m.x then return m.x end
  return #str * size * 0.55
end

-- Quita el ultimo caracter UTF-8 solo si ha quedado cortado a medias
local function trimBrokenUtf8(s)
  local i, cont = #s, 0
  while i > 0 and s:byte(i) >= 0x80 and s:byte(i) < 0xC0 do i = i - 1 cont = cont + 1 end
  if i == 0 then return '' end
  local b = s:byte(i)
  if b < 0x80 then return s end
  local need = (b >= 0xF0 and 3) or (b >= 0xE0 and 2) or 1
  if cont >= need then return s end
  return s:sub(1, i - 1)
end

-- Cabecera del panel: piloto, a su derecha (separado) el nombre visual del coche y el equipo,
-- y el neumatico a la derecha del todo. `reserve` = espacio a la derecha que no se puede pisar.
local function panelHeader(x, y, w, u, row, reserve)
  local tyre = tyreOf(row.i, row.car)
  local labelSize = 20 * u
  local lw = textWidth(row.info.label, labelSize)
  drawText(row.info.label, labelSize, x + 14 * u, y + 6 * u, COL.white())

  local sub = row.info.carName or ''
  if row.info.skinTeam and row.info.skinTeam ~= '' and row.info.skinTeam ~= sub then
    sub = sub .. '  ·  ' .. row.info.skinTeam
  end
  local sx = x + 14 * u + lw + 18 * u
  local maxW = (x + w - (reserve or 60 * u)) - sx
  if textWidth(sub, 13 * u) > maxW then
    -- recortar reservando sitio para los puntos suspensivos
    while #sub > 1 and textWidth(sub .. '...', 13 * u) > maxW do
      sub = trimBrokenUtf8(sub:sub(1, #sub - 1))
    end
    sub = sub .. '...'
  end
  if sub ~= '' and maxW > 20 * u then drawText(sub, 13 * u, sx, y + 12 * u, COL.dim()) end
  drawTyre(x + w - 24 * u, y + 20 * u, 11 * u, tyre)
end

local function fmtDelta(ms)
  return string.format('%+.3f', ms / 1000)
end

local drawMap   -- definida mas abajo

-- Panel de Practica / Qualy: mapa, S1..Sn, TOTAL y DELTA. Todo cuenta en vivo desde el paso por meta.
drawMap = function(x, y, w, h, rows, focusIdx, u)
  if S.map == nil then S.map = loadMap() end
  local m = S.map
  if not m then
    -- Alternativa lineal para circuitos sin map.ini.
    ui.drawLine(vec2(x,y+h/2),vec2(x+w,y+h/2),COL.dim(),3*u)
    for pass=1,2 do
      for _,r in ipairs(rows) do
        local active=r.i==focusIdx
        if active==(pass==2) and r.car.splinePosition then
          ui.drawCircleFilled(vec2(x+w*r.car.splinePosition,y+h/2),(active and 7 or 4)*u,active and COL.yellow() or rgb(r.info.color),16)
        end
      end
    end
    return
  end
  local k = math.min(w / m.w, h / m.h)
  local ox = x + (w - m.w * k) / 2
  local oy = y + (h - m.h * k) / 2
  pcall(ui.drawImage, m.img, vec2(ox, oy), vec2(ox + m.w * k, oy + m.h * k), rgbm(1, 1, 1, 0.85))
  for _, r in ipairs(rows) do
    local p = r.car.position
    if p then
      local px = ox + ((p.x + m.xo) / m.scale) * k
      local py = oy + ((p.z + m.zo) / m.scale) * k
      local focus = r.i == focusIdx
      local rad = (focus and 6 or 3.5) * u
      if focus then ui.drawCircleFilled(vec2(px, py), rad + 2 * u, rgbm(1, 1, 1, 1), 16) end
      ui.drawCircleFilled(vec2(px, py), rad, rgb(r.info.color), 16)
    end
  end
end

local function bar(x, y, w, h, v, col)
  ui.drawRectFilled(vec2(x, y), vec2(x + w, y + h), rgbm(0.12, 0.12, 0.16, 1), 3)
  v = math.max(0, math.min(1, v or 0))
  if v > 0 then
    ui.drawRectFilled(vec2(x, y + h * (1 - v)), vec2(x + w, y + h), col, 3)
  end
end

local function gearText(g)
  if g == nil then return 'N' end
  if g < 0 then return 'R' end
  if g == 0 then return 'N' end
  return tostring(math.floor(g))
end

local function drawTelemetryPanel(row, rows, u, W, H, withMap)
  local mapW = withMap and 190 * u or 0
  local w = mapW + 440 * u
  local h = 170 * u
  local x, y = (W - w) / 2, H - h - 28 * u
  ui.drawRectFilled(vec2(x, y), vec2(x + w, y + h), COL.bg(), 6 * u)
  panelHeader(x, y, w, u, row)
  local car = row.car
  local cx = x
  if withMap then
    drawMap(x + 8 * u, y + 44 * u, mapW - 16 * u, h - 52 * u, rows, row.i, u)
    cx = x + mapW
  end
  -- barras
  local bh = h - 62 * u
  local bw = 26 * u
  local by = y + 46 * u
  bar(cx + 26 * u, by, bw, bh, car.gas, COL.throttle())
  bar(cx + 26 * u + bw + 12 * u, by, bw, bh, car.brake, COL.brake())
  drawTextCenter('THR', 11 * u, cx + 26 * u + bw / 2, by + bh + 2 * u, COL.dim())
  drawTextCenter('BRK', 11 * u, cx + 26 * u + bw * 1.5 + 12 * u, by + bh + 2 * u, COL.dim())
  -- marcha
  local gx = cx + 170 * u
  drawTextCenter(gearText(car.gear), 78 * u, gx, y + 46 * u, COL.white())
  drawTextCenter('GEAR', 12 * u, gx, y + h - 22 * u, COL.dim())
  -- velocidad
  local sx = cx + 330 * u
  drawTextCenter(tostring(math.floor((car.speedKmh or 0) + 0.5)), 58 * u, sx, y + 52 * u, COL.white())
  drawTextCenter('KM/H', 13 * u, sx, y + h - 36 * u, COL.dim())
end

local gold=rgbm(1,.79,.27,1)
local night=rgbm(.031,.041,.067,.96)
local slate=rgbm(.09,.112,.156,.97)
local function box(x,y,w,h,c)
  ui.drawRectFilled(vec2(x,y),vec2(x+w,y+h),c)
end
local function fit(s,sz,x,y,w,c)
  s=tostring(s or '—')
  local tw=textWidth(s,sz)
  if tw>w then
    sz=math.max(sz*.80,sz*w/tw)
    if textWidth(s,sz)>w then
      local a,b=0,#s
      while a<b do
        local n=math.ceil((a+b)/2)
        if textWidth(trimBrokenUtf8(s:sub(1,n))..'…',sz)<=w then a=n else b=n-1 end
      end
      s=trimBrokenUtf8(s:sub(1,a))..'…'
    end
  end
  drawText(s,sz,x,y,c)
end
local function pct(v)
  return v and math.floor(v*100+.5)..'%' or '—'
end
local function delta(rows,k,ref,kind,length)
  if k==1 then return 'LÍDER' end
  local a,b=rows[ref],rows[k]
  if kind~='race' then
    if not a.best or not b.best then return '—' end
    return fmtGap((b.best-a.best)/1000)
  end
  local sec,laps,estimate=raceGap(a,b,length)
  if laps>=1 then return '+'..laps..' V' end
  if not sec then return '—' end
  if estimate then return string.format('~%.1f',sec) end
  return fmtGap(sec)
end
local function orderBox(rows,k,kind,len,W,H,u)
  local x,y=W-455*u,H-199*u
  box(x,y,431*u,163*u,night)
  box(x,y,431*u,3*u,gold)
  drawText('POS     PILOTO',14*u,x+13*u,y+12*u,gold)
  drawTextRight(kind=='race' and 'AL LÍDER' or 'MEJOR',14*u,x+317*u,y+12*u,gold)
  drawTextRight('INTERVAL',14*u,x+417*u,y+12*u,gold)
  for n=k-1,k+1 do
    local r=rows[n]
    local yy=y+(38+40*(n-k+1))*u
    if n==k then box(x,yy,431*u,39*u,slate) box(x,yy,4*u,39*u,gold) end
    if r then
      local c=n==k and gold or COL.white()
      drawText('P'..n,17*u,x+12*u,yy+8*u,c)
      fit(r.info.name,17*u,x+58*u,yy+8*u,155*u,c)
      local l=delta(rows,n,1,kind,len)
      if kind~='race' and n==1 then l=r.best and fmtLap(r.best) or '—' end
      drawTextRight(l,16*u,x+317*u,yy+9*u,c)
      drawTextRight(n==1 and '—' or delta(rows,n,n-1,kind,len),16*u,x+417*u,yy+9*u,c)
    else
      drawText(n<1 and 'SIN PILOTO DELANTE' or 'SIN PILOTO DETRÁS',13*u,x+58*u,yy+11*u,COL.dim())
    end
  end
end
local function mini(r)
  local g=readings(r).gear
  return (r.car.speedKmh and math.floor(r.car.speedKmh+.5)..' km/h' or '—')..'   M '..(g and gearText(g) or '—')
end
local function header(r,k,x,y,u,qual)
  local function rect(a,b,w,h,c) box(x+a*u,y+b*u,w*u,h*u,c) end
  local function mid(s,size,a,b,c) drawTextCenter(s,size*u,x+a*u,y+b*u,c or COL.white()) end
  rect(0,0,790,186,night)
  rect(0,0,790,3,gold)
  rect(0,3,68,57,gold)
  mid('P'..k,25,34,15,night)
  fit(r.info.name,23*u,x+81*u,y+5*u,(qual and 205 or 337)*u,COL.white())
  fit(r.info.skinTeam or 'Equipo —',15*u,x+81*u,y+34*u,334*u,COL.dim())
  fit(r.info.carName,18*u,x+427*u,y+17*u,260*u,COL.white())
  fit('#'..r.info.num,23*u,x+697*u,y+14*u,88*u,gold)
  rect(0,60,790,1,slate)
  if qual then fit(mini(r),15*u,x+292*u,y+10*u,129*u,gold) end
end
local function drawTimingPanel(row,rows,u,W,H,k,kind)
  local x,y=W/2-395*u,H-222*u
  header(row,k,x,y,u,kind=='qualy')
  local cs,car=row.cs,row.car
  local n=#S.secStart
  local boxes=n+2
  local mapW,gap=0,6*u
  local boxW=(790*u-(boxes+1)*gap)/boxes
  local by,bh=y+67*u,85*u
  local last=cs.last
  drawText('KCR  /  '..(kind=='qualy' and 'QUALY' or 'LIBRES'),13*u,x+12*u,y+161*u,gold)
  drawText('ÚLTIMA   '..fmtLap(last and (last.lapMs or last.lapMsInvalid)),14*u,x+181*u,y+161*u,COL.dim())
  drawText('MEJOR   '..fmtLap(row.best or cs.pbLap),14*u,x+416*u,y+161*u,COL.white())
  drawTextRight('GOMA  /  '..tyreOf(row.i,car).label,14*u,x+777*u,y+161*u,gold)
  for k = 1, boxes do
    local bx = x + mapW + gap + (k - 1) * (boxW + gap)
    ui.drawRectFilled(vec2(bx, by), vec2(bx + boxW, by + bh), rgbm(0.10, 0.10, 0.14, 1), 4 * u)
    local label, txt, col, bar
    if k <= n then
      label = 'S' .. k
      local v = cs.cur.s[k]
      if v then
        txt, col = fmtSector(v), sectorColor(cs.cur.col[k])
        bar = true
      elseif v == nil and cs.secIdx == k and cs.secStartT then
        -- sector en curso: cronometro en vivo (el S1 arranca al pasar por meta)
        txt = fmtSector((S.now - cs.secStartT) * 1000)
        col = cs.secPit and COL.dim() or COL.white()
      else
        txt, col = '--.---', COL.dim()
      end
    elseif k == n + 1 then
      label = 'TOTAL'
      txt = fmtLap(lapMs(cs, car))
      col = cs.cur.pit and COL.dim() or COL.white()
    else
      label = 'DELTA'
      local d = deltaMs(cs, car)
      if d then
        txt = fmtDelta(d)
        col = d <= 0 and COL.green() or COL.brake()
        bar = true
      else
        txt, col = '--', COL.dim()
      end
    end
    drawText(label, 12 * u, bx + 8 * u, by + 6 * u, COL.dim())
    drawTextCenter(txt, math.min(26*u,boxW/5.6), bx + boxW / 2, by + 30 * u, col)
    if bar then
      ui.drawRectFilled(vec2(bx, by + bh - 4 * u), vec2(bx + boxW, by + bh), col, 2 * u)
    end
  end
end

local function drawRecord(rows,W,u)
  local f=TV.fast
  if not f then return end
  local violet=rgbm(.48,.08,.77,1)
  local x,y=24*u,(100+30*math.min(#rows,CONFIG.maxRows))*u
  box(x,y,410*u,31*u,night)
  box(x,y,45*u,31*u,violet)
  drawText('VR',16*u,x+10*u,y+5*u,COL.white())
  fit(f.name,16*u,x+55*u,y+5*u,226*u,COL.white())
  drawTextRight(fmtLap(f.ms),18*u,x+399*u,y+4*u,COL.purple())
  local age=S.now-f.t
  if age>=6 then return end
  x,y=W/2-208*u,(142-14*math.max(0,1-age*4,(age-5.75)*4))*u
  box(x,y,416*u,70*u,night)
  box(x,y,416*u,27*u,violet)
  drawTextCenter('VUELTA RÁPIDA DE CARRERA',16*u,W/2,y+3*u,COL.white())
  fit('#'..f.num..'   '..f.name,21*u,x+13*u,y+33*u,248*u,COL.white())
  drawTextRight(fmtLap(f.ms),24*u,x+403*u,y+31*u,COL.purple())
end
local function television(rows,k,kind,len,W,H,u)
  local r=rows[k]
  local data=readings(r)
  local x,y=W/2-395*u,H-222*u
  local function rect(a,b,w,h,c) box(x+a*u,y+b*u,w*u,h*u,c) end
  local function label(s,size,a,b,c) drawText(s,size*u,x+a*u,y+b*u,c or COL.white()) end
  local function mid(s,size,a,b,c) drawTextCenter(s,size*u,x+a*u,y+b*u,c or COL.white()) end
  header(r,k,x,y,u,kind=='qualy')
  mid(data.gear and gearText(data.gear) or '—',49,40,70,gold)
  mid('MARCHA',12,40,140,COL.dim())
  mid(r.car.speedKmh and math.floor(r.car.speedKmh+.5)..'' or '—',40,143,78)
  mid('KM/H',13,143,140,COL.dim())
  for j,v in ipairs({'GAS','FRENO'}) do
    local value=data[j==1 and 'gas' or 'brake']
    local yy=73+(j-1)*47
    label(v,14,214,yy,COL.dim())
    drawTextRight(pct(value),16*u,x+418*u,y+yy*u,COL.white())
    rect(214,yy+22,204,9,slate)
    if value then rect(214,yy+22,204*value,9,j==1 and COL.throttle() or COL.brake()) end
  end
  mid('COMBUSTIBLE',13,505,78,COL.dim())
  mid(data.fuel and string.format('%.1f L',data.fuel) or '—',26,505,105)
  mid('DESGASTE  /  '..tyreOf(r.i,r.car).label,14,685,70,COL.dim())
  for j,side in ipairs({'DI','DD','TI','TD'}) do
    local val=data.tyres[j]
    local xx=600+92*((j-1)%2)
    local yy=j<3 and 97 or 126
    label(side,13,xx,yy+3,COL.dim())
    label(pct(val),17,xx+25,yy,val and val>.75 and COL.yellow() or COL.white())
  end
  local prog=raceProgress(rows[1].cs)-raceProgress(r.cs)
  local dist=kind=='race' and len>0 and prog>=0 and string.format('%.0f m AL LÍDER',prog*len) or ''
  label(TV.auto and 'KCR   /   TV AUTO' or 'KCR   /   TV',13,12,163,gold)
  label(dist,13,218,163,COL.dim())
  drawTextRight(not data.complete and (data.t and 'DATOS PARCIALES' or 'SIN ENLACE TV LINK') or (data.t and 'TELEMETRÍA KCR' or 'DATOS CSP'),12*u,x+777*u,y+163*u,gold)
  orderBox(rows,k,kind,len,W,H,u)
end

local FLAG_FILL = {
  green     = { { 0.05, 0.50, 0.22, 0.95 }, { 1, 1, 1 } },
  yellow    = { { 1.00, 0.82, 0.00, 0.98 }, { 0.05, 0.05, 0.05 } },
  red       = { { 0.85, 0.07, 0.07, 0.98 }, { 1, 1, 1 } },
  orange    = { { 1.00, 0.50, 0.00, 0.98 }, { 0.05, 0.05, 0.05 } },
  white     = { { 0.94, 0.94, 0.94, 0.98 }, { 0.05, 0.05, 0.05 } },
  chequered = { { 0.05, 0.05, 0.05, 0.98 }, { 1, 1, 1 } },
}

local function drawTrackStatus(u, W)
  local T = S.track
  if not T then return end
  local bw, bh = 320 * u, 38 * u
  local x, y = (W - bw) / 2, CONFIG.statusTop * u
  local fill = FLAG_FILL[T.color] or FLAG_FILL.green
  ui.drawRectFilled(vec2(x, y), vec2(x + bw, y + bh), rgbm(fill[1][1], fill[1][2], fill[1][3], fill[1][4]), 5 * u)
  if T.color == 'chequered' then
    -- cuadros a los lados y placa negra al centro para el texto
    local sq = bh / 3
    local cols = math.floor(bw / sq)
    for r = 0, 2 do
      for c = 0, cols - 1 do
        if (r + c) % 2 == 0 then
          ui.drawRectFilled(vec2(x + c * sq, y + r * sq), vec2(x + (c + 1) * sq, y + (r + 1) * sq), rgbm(1, 1, 1, 1))
        end
      end
    end
    ui.drawRectFilled(vec2(x + bw * 0.18, y + 3 * u), vec2(x + bw * 0.82, y + bh - 3 * u), rgbm(0.05, 0.05, 0.05, 1), 4 * u)
  end
  drawTextCenter(T.text, 19 * u, x + bw / 2, y + 7 * u, rgbm(fill[2][1], fill[2][2], fill[2][3], 1))

  -- tira de sectores: todos del color de la bandera si afecta a toda la pista (T.all),
  -- si no, amarillo solo en los sectores con un coche parado
  local ALL = {
    yellow = rgbm(1.00, 0.82, 0.00, 1),
    red    = rgbm(0.85, 0.07, 0.07, 1),
    orange = rgbm(1.00, 0.50, 0.00, 1),
  }
  local n = #S.secStart
  local gap = 4 * u
  local sw = (bw - gap * (n - 1)) / n
  for k = 1, n do
    local sx = x + (k - 1) * (sw + gap)
    local hot = T.hz and T.hz[k]
    local c = hot and rgbm(1.00, 0.82, 0.00, 1) or rgbm(0.10, 0.55, 0.25, 0.9)
    if T.all and ALL[T.all] then c = ALL[T.all] end
    ui.drawRectFilled(vec2(sx, y + bh + 4 * u), vec2(sx + sw, y + bh + 9 * u), c, 2 * u)
  end

  -- Safety Car: activo / en boxes (solo si hay un coche de seguridad conectado)
  if T.sc and T.sc.present then
    local cw, ch = 150 * u, 22 * u
    local cx, cy = (W - cw) / 2, y + bh + 14 * u
    local on = T.sc.active
    ui.drawRectFilled(vec2(cx, cy), vec2(cx + cw, cy + ch),
      on and rgbm(1.00, 0.50, 0.00, 0.98) or rgbm(0.10, 0.10, 0.15, 0.9), 4 * u)
    drawTextCenter(on and 'SC  ON TRACK' or 'SC  IN PIT', 13 * u, W / 2, cy + 3 * u,
      on and rgbm(0.05, 0.05, 0.05, 1) or COL.dim())
  end
end

-- Cambiar el coche seguido (camara/HUD). Usa ac.focusCar con el indice de coche del cliente.
local function focusCarIndex(idx)
  if not ac.focusCar then
    logOnce('ac.focusCar no esta disponible en esta version de CSP')
    return
  end
  TV.next=S.now+CONFIG.autoSeconds
  local ok, err = pcall(ac.focusCar, idx)
  if not ok then logOnce('ac.focusCar fallo: ' .. tostring(err)) end
end

local function keyIndex(name)
  local ki = ui.KeyIndex
  local k = ki and name and ki[name]
  if k == nil and name then logOnce('ui.KeyIndex no tiene la tecla ' .. tostring(name)) end
  return k
end

-- Clic en una fila de la torre y teclas anterior/siguiente.
local function handleFocusInput(rows, focusIdx)
  S.hover = nil
  if CONFIG.clickToFocus then
    local mp = try(ui.mousePos)
    if mp and mp.x and mp.x >= 0 and mp.y >= 0 then
      for _, h in ipairs(S.hit or {}) do
        if mp.x >= h.x1 and mp.x <= h.x2 and mp.y >= h.y1 and mp.y <= h.y2 then
          S.hover = h.idx
          if ui.mouseClicked(0) and h.idx ~= focusIdx then focusCarIndex(h.idx) end
          break
        end
      end
    end
  end

  local dir = 0
  local kp, kn = keyIndex(CONFIG.keyPrevCar), keyIndex(CONFIG.keyNextCar)
  if kp and ui.keyboardButtonPressed(kp, false) then dir = -1 end
  if kn and ui.keyboardButtonPressed(kn, false) then dir = 1 end
  if dir ~= 0 and #rows > 0 then
    local cur = 0
    for k, r in ipairs(rows) do if r.i == focusIdx then cur = k end end
    local nxt = cur + dir
    if cur == 0 then nxt = (dir > 0) and 1 or #rows end
    if nxt < 1 then nxt = #rows elseif nxt > #rows then nxt = 1 end
    focusCarIndex(rows[nxt].i)
  end
end

-- Punto del mundo -> pantalla (coordenadas de ui.*). Devuelve nil si no se puede proyectar, si esta
-- detras de la camara o si queda fuera de la pantalla segun CSP.
-- 1) ui.projectPoint: la proyeccion del propio CSP, en las mismas unidades en las que dibuja ui.*;
-- 2) calculo propio con la camara (posicion, frente, arriba, FOV).
local function isFinite(v)
  return type(v) == 'number' and v == v and v > -math.huge and v < math.huge
end

local function projectApi(pos)
  local fn = type(ui) == 'table' and ui.projectPoint
  if not fn then return nil end
  local p = try(fn, pos)
  if p and isFinite(p.x) and isFinite(p.y) then return { x = p.x, y = p.y } end   -- CSP devuelve inf si queda fuera
  return nil
end

local function cameraFov()
  local fov = tonumber(CONFIG.nameTagFov) or 0
  if fov <= 0 then fov = try(ac.getCameraFOV) end      -- grados (SDK de CSP)
  if type(fov) == 'number' and fov > 0 and fov < 180 then return fov end
  return nil
end

local function projectCamera(pos, sc)
  local cp, cf, cu, fov = try(ac.getCameraPosition), try(ac.getCameraForward), try(ac.getCameraUp), cameraFov()
  if not (cp and cf and cu and fov) then return nil end
  -- El mundo de AC es de mano DERECHA (con y hacia arriba, +x a la derecha y +z hacia abajo en map.png):
  -- derecha = frente x arriba. Con arriba x frente sale la IZQUIERDA y las etiquetas van en espejo.
  local sx, sy, sz = cf.y * cu.z - cf.z * cu.y, cf.z * cu.x - cf.x * cu.z, cf.x * cu.y - cf.y * cu.x
  local sl = math.sqrt(sx * sx + sy * sy + sz * sz)
  if sl <= 1e-6 then return nil end
  sx, sy, sz = sx / sl, sy / sl, sz / sl
  local ux, uy, uz = sy * cf.z - sz * cf.y, sz * cf.x - sx * cf.z, sx * cf.y - sy * cf.x   -- arriba = derecha x frente
  local dx, dy, dz = pos.x - cp.x, pos.y - cp.y, pos.z - cp.z
  local depth = dx * cf.x + dy * cf.y + dz * cf.z
  if depth <= 0.1 then return nil end
  local f = 1 / math.tan(math.rad(fov) / 2)                  -- FOV vertical
  local nx = (dx * sx + dy * sy + dz * sz) / depth * f / (sc.x / sc.y)
  local ny = (dx * ux + dy * uy + dz * uz) / depth * f
  return { x = (nx * 0.5 + 0.5) * sc.x, y = (0.5 - ny * 0.5) * sc.y }
end

-- Texto para el panel de debugSlots: la camara y el mismo punto calculado de las dos formas
local function projectionDebug(api, cam)
  local cp, cf = try(ac.getCameraPosition), try(ac.getCameraForward)
  if not (cp and cf) then return 'sin camara' end
  local function pt(p) return p and string.format('(%.0f,%.0f)', p.x, p.y) or '(fuera)' end
  return string.format('api%s cam%s fov %.1f pos(%.0f,%.0f,%.0f) fwd(%.2f,%.2f,%.2f)',
    pt(api), pt(cam), cameraFov() or 0, cp.x, cp.y, cp.z, cf.x, cf.y, cf.z)
end

local function projectToScreen(pos)
  local sc = ui.windowSize()
  local cp, cf = try(ac.getCameraPosition), try(ac.getCameraForward)
  if cp and cf then
    local dx, dy, dz = pos.x - cp.x, pos.y - cp.y, pos.z - cp.z
    if dx * cf.x + dy * cf.y + dz * cf.z <= 0.1 then return nil end   -- detras de la camara
  end
  local mode = CONFIG.nameTagProjection or 'auto'
  local api = mode ~= 'camera' and projectApi(pos) or nil
  local cam = mode ~= 'api' and projectCamera(pos, sc) or nil
  if CONFIG.debugSlots then S.projDbg = projectionDebug(api, cam) end
  if mode == 'auto' and (tonumber(CONFIG.nameTagFov) or 0) > 0 and cam then api = nil end   -- FOV puesto a mano
  if api then S.projKind = 'API' return api end
  if cam then S.projKind = 'camara' return cam end
  return nil
end

local function canProject()
  if type(ui) == 'table' and ui.projectPoint then return true end
  return (try(ac.getCameraUp) ~= nil) and (type(try(ac.getCameraFOV)) == 'number')
end

-- Etiquetas 3D: se dibujan dentro de la escena (render.debugText) y por tanto siguen al coche tal cual.
S.tags = {}
S.renderHooked = false
if type(render) == 'table' and type(render.on) == 'function' then
  S.renderHooked = pcall(render.on, 'main.root.transparent', function()
    local tags = S.tags
    if not S.names or type(render.debugText) ~= 'function' then return end
    for _, t in ipairs(tags) do pcall(render.debugText, t.pos, t.text, t.col, t.scale) end
  end)
end

local function tagMode()
  local m = CONFIG.nameTagMode or 'auto'
  if m == 'auto' then m = canProject() and '2d' or '3d' end
  return m
end

local function drawNameTags(rows,focusIdx,u,kind)
  local tags,occupied={},{}
  local sc=ui.windowSize()
  local world=tagMode()=='3d' and S.renderHooked and type(render.debugText)=='function'
  local w,h=269*u,(kind=='qualy' and 94 or 75)*u
  for pass=1,2 do
    for k,r in ipairs(rows) do
      local pos,info=r.car.position,r.info
      local focus=r.i==focusIdx
      if pos and info and focus==(pass==1) and field(r.car,'isInView')~=false then
        local anchor=vec3(pos.x,pos.y+CONFIG.nameTagHeight,pos.z)
        local title='P'..k..'   #'..info.num..'   '..info.name
        local team=info.skinTeam or 'Equipo —'
        if world then
          tags[#tags+1]={pos=anchor,text=title..'\n'..team..'\n'..info.carName..(kind=='qualy' and '\n'..mini(r) or ''),col=COL.white(),scale=CONFIG.nameTagScale}
        else
          local p=projectToScreen(anchor)
          if p and p.x>0 and p.x<sc.x and p.y>0 and p.y<sc.y then
            local x0=math.max(6*u,math.min(sc.x-w-6*u,p.x-w/2))
            local y0=math.max(6*u,math.min(sc.y-h-6*u,p.y-h-19*u))
            local x,y
            for j=0,14 do
              local xx=x0+w+6*u
              if j%3==0 then xx=x0 elseif j%3==1 then xx=x0-w-6*u end
              local yy=y0-math.floor(j/3)*(h+5*u)
              local ok=xx>=0 and xx+w<=sc.x and yy>=0
              if ok and xx<436*u and yy< (100+30*math.min(#rows,CONFIG.maxRows))*u and yy+h>58*u then ok=false end
              if ok and yy<110*u and math.abs(xx+w/2-sc.x/2)<310*u then ok=false end
              if ok then
                for _,b in ipairs(occupied) do if math.abs(b.x-xx)<w+3*u and math.abs(b.y-yy)<h+3*u then ok=false break end end
              end
              if ok then x,y=xx,yy break end
            end
            if x then
              occupied[#occupied+1]={x=x,y=y}
              local c=focus and gold or rgb(info.color)
              ui.drawLine(vec2(x+w/2,y+h),vec2(p.x,p.y),c,1.6*u)
              ui.drawCircleFilled(vec2(p.x,p.y),3*u,c,12)
              box(x,y,w,h,night)
              box(x,y,4*u,h,c)
              box(x+4*u,y,48*u,29*u,focus and gold or COL.white())
              drawTextCenter('P'..k,17*u,x+28*u,y+4*u,night)
              fit('#'..info.num,16*u,x+59*u,y+4*u,54*u,gold)
              fit(info.name,17*u,x+114*u,y+4*u,148*u,COL.white())
              fit(team,15*u,x+12*u,y+30*u,249*u,COL.white())
              fit(info.carName,14*u,x+12*u,y+51*u,249*u,COL.dim())
              if kind=='qualy' then fit(mini(r),14*u,x+12*u,y+72*u,245*u,gold) end
            end
          end
        end
      end
    end
  end
  S.tags=tags
end

local function tvCamera()
  -- La cámara conserva la vista de sectores elegida.
  local m=ac.CameraMode or {}
  local mode=field(m,'Track') or field(m,'Trackside') or field(m,'TrackSide') or field(m,'TV')
  local ok,res=false,nil
  if mode~=nil and ac.setCurrentCamera then ok,res=pcall(ac.setCurrentCamera,mode) end
  TV.hint=ok and res~=false and 'KCR  /  TV' or 'TV  /  F3 PARA CÁMARAS DE PISTA'
  TV.untilT=S.now+3
end
local function goToOwnCar()
  TV.auto,TV.full=false,false
  focusCarIndex(0)
  if ac.setCurrentCamera and ac.CameraMode and ac.CameraMode.Drivable then
    local ok, err = pcall(ac.setCurrentCamera, ac.CameraMode.Drivable)
    if not ok then logOnce('ac.setCurrentCamera fallo: ' .. tostring(err)) end
  end
end

local function drawHud()
  local sim = ac.getSim()
  if not sim or not S.secStart then return end
  local screen = ui.windowSize()
  local W, H = screen.x, screen.y
  local u = math.min(H / 1080,W / 1920)
  local kind, laps, timed, sess = sessionInfo(sim)
  local rows = buildRows(sim, kind)
  if #rows == 0 then return end
  local trackLen = (sim.trackLengthM and sim.trackLengthM > 0) and sim.trackLengthM or 0
  local focusIdx = sim.focusedCar
  if TV.auto then
    local chase
    if kind=='race' and S.kcr.state~='Finished' and not KCR_FRESH[S.kcr.state] and
        S.kcr.state~='RollingStart' and field(sim,'isSessionStarted')~=false then
      for j=2,#rows do
        local a,b=rows[j-1],rows[j]
        if not (a.car.isInPitlane or b.car.isInPitlane or field(a.car,'isInPit') or field(b.car,'isInPit'))
            and (a.car.speedKmh or 0)>5 and (b.car.speedKmh or 0)>5 then
          local sec=raceGap(a,b,trackLen)
          if sec and sec>=0 and sec<1 then chase=b.i break end
        end
      end
    end
    if chase then
      if chase~=focusIdx and (TV.target~=chase or S.now>=(TV.retryFocus or 0)) then
        focusCarIndex(chase)
        TV.retryFocus=S.now+.4
      end
      TV.next=S.now+CONFIG.autoSeconds
    elseif S.now>=TV.next then
      local n=0
      for j,r in ipairs(rows) do if r.i==focusIdx then n=j end end
      focusCarIndex(rows[n%#rows+1].i)
      TV.next=S.now+CONFIG.autoSeconds
    end
    TV.target=chase
    focusIdx=sim.focusedCar
  else TV.target=nil end
  pcall(drawMap,W-235*u,96*u,208*u,152*u,rows,focusIdx,u)
  if S.names then drawNameTags(rows,focusIdx,u,kind) end
  drawTrackStatus(u, W)
  if S.now<TV.untilT then drawTextCenter(TV.hint,18*u,W/2,112*u,gold) end
  drawTower(rows, kind, sim, laps, timed, sess, u, focusIdx, trackLen)
  drawRecord(rows,W,u)
  handleFocusInput(rows, focusIdx)

  if S.toast and S.now - S.toast.t < 2.5 then
    local m = tagMode()
    local msg = 'NOMBRES ' .. (S.toast.on and 'ON' or 'OFF') .. '  (' .. m:upper() .. (m == '2d' and (' / ' .. tostring(S.projKind or 'sin proyeccion')) or '') .. ')'
    local sc = ui.windowSize()
    local size = 20 * u
    local w = textWidth(msg, size) + 24 * u
    ui.drawRectFilled(vec2(sc.x / 2 - w / 2, 70 * u), vec2(sc.x / 2 + w / 2, 70 * u + size + 14 * u), rgbm(0, 0, 0, 0.8), 4 * u)
    drawText(msg, size, sc.x / 2 - w / 2 + 12 * u, 70 * u + 7 * u, COL.white())
  end

  for k,r in ipairs(rows) do
    if r.i==focusIdx then
      if kind=='race' or TV.full then television(rows,k,kind,trackLen,W,H,u)
      else drawTimingPanel(r,rows,u,W,H,k,kind) orderBox(rows,k,kind,trackLen,W,H,u) end
      break
    end
  end
end

-- Panel de comprobacion (CONFIG.debugSlots): tu slot y el slot de cada coche conectado.
local function drawSlotDebug()
  local sim = ac.getSim()
  if not sim then return end
  local me = ac.getCar(0)
  local lines = { 'SLOT DEBUG  -  tu slot: ' .. tostring(me and slotOf(me, 0)),
                  'KCR evento: ' .. (S.kcr.ok and 'registrado' or 'NO registrado')
                  .. '  estado: ' .. tostring(S.kcr.state or '(sin datos)'),
                  'listado: ' .. S.ids.count .. ' pilotos, ' .. (S.ids.bad or 0) .. ' SteamID mal escritos, ' .. S.ids.status,
                  'bandera: simulador=' .. tostring(sim.raceFlagType) .. '  HUD=' .. tostring(S.track and S.track.key),
                  'etiquetas: render.on=' .. tostring(S.renderHooked) .. ' debugText=' .. tostring(type(render) == 'table' and type(render.debugText) == 'function')
                  .. ' projectPoint=' .. tostring(type(ui.projectPoint) == 'function')
                  .. ' camara=' .. tostring(canProject()) .. ' modo=' .. tagMode(),
                  'proyeccion: ' .. tostring(S.projKind) .. '  ' .. tostring(S.projDbg or '') }
  for i = 0, (sim.carsCount or 0) - 1 do
    local car = ac.getCar(i)
    if car and car.isConnected then
      lines[#lines + 1] = string.format('CAR_%s   %s%s', tostring(slotOf(car, i)), tostring(try(ac.getDriverName, i) or '?'),
        driverName(i) ~= (try(ac.getDriverName, i) or '') and ('  ->  ' .. driverName(i)) or '')
    end
  end
  local x, y = ui.windowSize().x - 700, 20      -- ancho para que quepa entera la linea 'proyeccion:'
  ui.drawRectFilled(vec2(x - 8, y - 6), vec2(x + 692, y + #lines * 20 + 6), rgbm(0, 0, 0, 0.8))
  for k, t in ipairs(lines) do
    ui.dwriteDrawText(t, 15, vec2(x, y + (k - 1) * 20), rgbm(1, 1, 1, 1))
  end
end

function script.drawUI(dt)
  local ok, err = pcall(function()
    local k1 = ui.KeyIndex and ui.KeyIndex[CONFIG.keyToggleMode]
    local k2 = ui.KeyIndex and ui.KeyIndex[CONFIG.keyToggleHud]
    if k1 and ui.keyboardButtonPressed(k1, false) then
      S.mode = (S.mode == 'interval') and 'leader' or 'interval'
    end
    if k2 and ui.keyboardButtonPressed(k2, false) then S.hud = not S.hud; TV.auto=false end
    if S.hud and isHudClient() then
      local function pressed(name)
        local k=keyIndex(name)
        return k and ui.keyboardButtonPressed(k,false)
      end
      if pressed('T') then
        tvCamera()
        local sim=ac.getSim()
        local rows=buildRows(sim,sessionInfo(sim))
        local selected=false
        for _,r in ipairs(rows) do if r.i==sim.focusedCar then selected=true end end
        if not selected and rows[1] then focusCarIndex(rows[1].i) end
      end
      if pressed('Y') then
        TV.auto=not TV.auto
        if TV.auto then tvCamera() TV.next=S.now end
        TV.hint=TV.auto and 'TV AUTO  /  BATALLAS SUB-1 s' or 'TV MANUAL'
        TV.untilT=S.now+2
      end
      if pressed('U') then TV.full=not TV.full end
      local k3 = keyIndex(CONFIG.keyToggleNames)
      local k4 = keyIndex(CONFIG.keyOwnCar)
      if k3 and ui.keyboardButtonPressed(k3, false) then S.names = not S.names; S.toast = { t = S.now, on = S.names } end
      if k4 and ui.keyboardButtonPressed(k4, false) then goToOwnCar() end
    end
    if CONFIG.debugSlots then pcall(drawSlotDebug) end
    if not S.hud or not isHudClient() then S.tags = {} return end
    if not S.names then S.tags = {} end
    local fontPushed = pcall(ui.pushDWriteFont, 'Segoe UI;Weight=Bold')
    local ok2, err2 = pcall(drawHud)
    if fontPushed then pcall(ui.popDWriteFont) end
    if not ok2 then error(err2, 0) end
  end)
  if not ok then logOnce('drawUI: ' .. tostring(err)) end
end
