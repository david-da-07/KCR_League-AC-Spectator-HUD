--[[
  KCR Spectator TV 2.0 | T: TV, Y: rotación, F9: rótulos, F8: HUD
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
  -- Si hudSlots está vacío, J abre el HUD del espectador; SC configurado arranca visible.
  -- Para restringir la emisión, indica los slots concretos y ocúltalos en hiddenSlots.
  autoSeconds = 12,
  cameraMinHold = 4,           -- segundos mínimos entre luchas; incidente nuevo tiene prioridad
  carClasses = {},             -- ej. ['ks_ferrari_488_gt3']='GT3'; clasifica mods ambiguos aquí
  battleRoofFPS = 30,            -- objetivo por vista, alternando una captura por frame
  battleRoofHeight = 1.4,        -- altura aproximada sobre el origen del coche (metros)
  battleSeconds = 1.0,           -- intervalo al coche inmediatamente anterior
  incidentSeconds = 7,           -- hold de cámara por incidente
  incidentQueueSeconds = 15,     -- un incidente nuevo puede esperar mientras se muestra otro
  nameTagGapSeconds = 3,         -- maximo intervalo al piloto enfocado, en cada direccion
  nameTagLimit = 5,              -- limite absoluto de rotulos flotantes (no de la torre)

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
  autoHudForSafetyCar = true, -- autoactivar solo en slots de SC si hudSlots está vacío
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
  keyTelemetry = 'M',          -- telemetría básica / completa (U conserva sectores en libres/cuali)
  keyToggleHud = 'J',           -- F8 es captura nativa de AC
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
  hud = next(CONFIG.hudSlots)~=nil,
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
local function slotNumber(v)
  if type(v)=='string' then v=v:match('^[Cc][Aa][Rr]_(%d+)$') or v end
  return tonumber(v)
end
local function slotOf(car, i)
  local s = car and try(function() return car.sessionID end)
  s=slotNumber(s)
  if s == nil then
    logOnce('car.sessionID no disponible: se usa el indice del cliente como slot')
    return i
  end
  return s
end

local function inList(list, v)
  local n=slotNumber(v)
  if n==nil then return false end
  for k,x in pairs(list or {}) do
    local candidate=x==true and slotNumber(k) or slotNumber(x)
    if candidate==n then return true end
  end
  return false
end
local function slotsText(list)
  local r={}
  for k,x in pairs(list or {}) do
    local n=x==true and slotNumber(k) or slotNumber(x)
    if n~=nil then r[#r+1]=n end
  end
  table.sort(r)
  return #r>0 and table.concat(r,', ') or 'TODOS (manual)'
end

-- El HUD solo se dibuja si el coche local (indice 0 del cliente) esta en uno de hudSlots.
local function isHudClient()
  if next(CONFIG.hudSlots)==nil then return S.hud end
  local car = ac.getCar(0)
  if not car then return false end
  return inList(CONFIG.hudSlots, slotOf(car, 0))
end

-- Inicializar una vez cuando CSP haya asignado el slot local. No reabrir el
-- HUD si el usuario lo ha cerrado manualmente y no mostrarlo a pilotos normales.
local function initAutoHud()
  if S.hudAutoInitialized then return end
  local c=try(ac.getCar,0)
  if not c or c.isConnected==false then return end
  S.hudAutoInitialized=true
  -- Aviso breve independiente del permiso de HUD para comprobar el slot real.

if ac.log then pcall(ac.log,'KCR TV 3.4.3 | local CAR_'..tostring(slotOf(c,0))..' | HUD slots: '..slotsText(CONFIG.hudSlots)) end
  if S.manualHudOverride then return end
  if next(CONFIG.hudSlots)~=nil then S.hud=inList(CONFIG.hudSlots,slotOf(c,0))
  elseif CONFIG.autoHudForSafetyCar and inList(CONFIG.safetyCarSlots,slotOf(c,0)) then S.hud=true end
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
    -- Only the authoritative server can supply a sporting state.
    if sender~=nil and sender.index and sender.index>=0 then return end
    if m and type(m.state) == 'string' and m.state ~= '' then
      local q = S.kcr.pending
      q[#q + 1] = { m.state, S.now, m.msg or '', m.code or '', m.type=='race_control' and m.ptype or '' }
      if #q > 16 then table.remove(q, 1) end
    end
  end)
  S.kcr.ok = true
end)

-- El piloto decide si emite desde la app auxiliar. El espectador solo recibe.
local TV = {remote={}, auto=false, full=false, compact=false, next=0, hint='', untilT=0}
local PIP={selected={},shots={},enabled=true,next=0}
local PRO={eventsOn=true,statsOn=true,graph=false,panel=false,eco=false}
local function releasePip()
  for _,shot in pairs(PIP.shots) do pcall(function() shot:dispose() end) end
  PIP.shots={} PIP.scene=nil PIP.sceneSig=nil PIP.ready=false PIP.who=nil PIP.next=0
  PIP.last={} PIP.rate={} PIP.turn=nil
end
if ac.onRelease then pcall(ac.onRelease,releasePip) end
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
-- Session-local bridge for the spectator's own vehicle, in addition to the
-- existing online event. The public telemetry is identical; no new private fields.
local function localLayout()
  return {ac.StructItem.key('KCR_TV_LOCAL_02'), seq=ac.StructItem.int32(), slot=ac.StructItem.int32(), enabled=ac.StructItem.int32(),
    brake=ac.StructItem.float(), fuel=ac.StructItem.float(), gas=ac.StructItem.float(), gear=ac.StructItem.int32(),
    w0=ac.StructItem.float(),w1=ac.StructItem.float(),w2=ac.StructItem.float(),w3=ac.StructItem.float()}
end
local function ackLayout()
  return {ac.StructItem.key('KCR_TV_ACK_01'), slot=ac.StructItem.int32()}
end

-- Explicit cross-script namespace (CSP ac.SharedNamespace.Shared).
local function sharedNamespace()
  return field(field(ac,'SharedNamespace'),'Shared') or 'shared'
end
local function relayLayout()
  return {ac.StructItem.key('KCR_TV_MONITOR_RELAY_01'),
    seq=ac.StructItem.int32(), epoch=ac.StructItem.int32(), clock=ac.StructItem.string(128),
    penalties=ac.StructItem.string(16384)}
end

local function relayNow()
  local m=TV.monitorRelay
  if not m then return nil end
  local seq=tonumber(field(m,'seq'))
  if not seq or seq<=0 then return nil end
  if TV.relaySeq~=seq then TV.relaySeq=seq TV.relaySeen=S.now end
  if not TV.relaySeen or S.now-TV.relaySeen>=2.5 then return nil end
  return tonumber(field(m,'epoch'))
end
local function wallNow()
  local ok,value=pcall(function() return os.time() end)
  if ok and tonumber(value) then return tonumber(value) end
  return relayNow()
end
TV.link={rx=0,raw=0,sharedRx=0,acks={},lastRx=-100}
local function decodePacket(m,slot,name)
  local g=tonumber(field(m,'gear'))
  return {t=S.now,slot=slot,name=name,
    gas=number(field(m,'gas'),1),brake=number(field(m,'brake'),1),fuel=number(field(m,'fuel'),1500),
    gear=g and g>=-1 and g<=12 and g or nil,
    tyres={number(field(m,'w0'),1),number(field(m,'w1'),1),number(field(m,'w2'),1),number(field(m,'w3'),1)}}
end
local function receiveTV(src,m,route)
  TV.link.raw=TV.link.raw+1
  if not src or not m or field(src,'isConnected')==false or not isHudClient() then return end
  local sim=try(ac.getSim)
  if not sim then return end
  local slot=tonumber(field(src,'sessionID'))
  local i=tonumber(field(src,'index'))
  -- El índice 0 también es válido: el espectador puede enfocar su propio coche.
  -- Resolver por slot real de servidor cuando exista; índice solo como respaldo.
  local c=i and i>=0 and i<(sim.carsCount or 0) and try(ac.getCar,i) or nil
  if slot~=nil and (not c or (field(c,'sessionID')~=nil and tonumber(field(c,'sessionID'))~=slot)) then
    c=nil
    for j=0,(sim.carsCount or 0)-1 do
      local v=try(ac.getCar,j)
      if v and tonumber(field(v,'sessionID'))==slot then i=j c=v break end
    end
  end
  if not c or i==nil or field(c,'isConnected')==false then return end
  local actualSlot=tonumber(field(c,'sessionID')) or i
  TV.remote[i]=decodePacket(m,actualSlot,try(ac.getDriverName,i))
  TV.remote[i].route=route
  TV.link.rx=TV.link.rx+1 TV.link.lastRx=S.now
  if route=='shared' then TV.link.sharedRx=TV.link.sharedRx+1 end
  -- ACK dirigido al piloto, como máximo una vez por segundo.
  local ack=route=='shared' and TV.sharedAck or TV.ack
  local key=tostring(slot)..':'..tostring(route)
  if ack and slot~=nil and S.now-(TV.link.acks[key] or -100)>=1 then
    TV.link.acks[key]=S.now
    pcall(ack,{slot=slot},false,slot)
  end
end
local function listenTV()
  TV.retry=S.now+3
  if not TV.channel then
    local ok,result=pcall(function() return ac.OnlineEvent(schema(),function(src,m) receiveTV(src,m,'legacy') end) end)
    if ok then TV.channel=result else TV.link.error=tostring(result) end
  end
  if not TV.ack then
    pcall(function() TV.ack=ac.OnlineEvent(ackLayout(),function() end) end)
  end
  if not TV.sharedChannel then
    pcall(function() TV.sharedChannel=ac.OnlineEvent(schema(),function(src,m) receiveTV(src,m,'shared') end,sharedNamespace()) end)
  end
  if not TV.sharedAck then
    pcall(function() TV.sharedAck=ac.OnlineEvent(ackLayout(),function() end,sharedNamespace()) end)
  end
  if not TV.localShared then
    pcall(function() TV.localShared=ac.connect(localLayout(),false,sharedNamespace()) end)
  end
  if not TV.monitorRelay then
    pcall(function() TV.monitorRelay=ac.connect(relayLayout(),false,sharedNamespace()) end)
  end
end
listenTV()
local function ownShared(car)
  local m=TV.localShared
  if not m then return nil end
  local slot=tonumber(field(car,'sessionID')) or 0
  local seq=tonumber(field(m,'seq'))
  if field(m,'enabled')~=1 or tonumber(field(m,'slot'))~=slot or not seq or seq<=0 then return nil end
  if TV.localSeq~=seq then
    TV.localSeq=seq TV.localSeen=S.now
  end
  if not TV.localSeen or S.now-TV.localSeen>1.5 then return nil end
  local p=decodePacket(m,slot,try(ac.getDriverName,0))
  p.localBridge=true
  return p
end
local function readings(r)
  local car=r.car
  local packet=TV.remote[r.i]
  local slot=tonumber(field(car,'sessionID')) or r.i
  local name=try(ac.getDriverName,r.i)
  if not (packet and S.now-packet.t<2.5 and packet.slot==slot and (not packet.name or not name or packet.name==name)) then packet=nil end
  if r.i==0 then packet=ownShared(car) or packet end
  local phys=field(car,'physicsAvailable')==true or r.i==0
  local data={gear=field(car,'gear'),gas=number(field(car,'gas'),1),brake=number(field(car,'brake'),1),tyres={}}
  if phys then
    data.fuel=number(field(car,'fuel'),1500)
    for j=0,3 do data.tyres[j+1]=wear(car,j) end
  end
  if packet then
    for _,key in ipairs({'fuel','gear','gas','brake','t'}) do if packet[key]~=nil then data[key]=packet[key] end end
    for j=1,4 do if packet.tyres[j]~=nil then data.tyres[j]=packet.tyres[j] end end
    data.localBridge=packet.localBridge data.route=packet.route
  end
  data.complete=data.fuel~=nil and data.tyres[1]~=nil and data.tyres[2]~=nil and data.tyres[3]~=nil and data.tyres[4]~=nil
  return data
end

local function raceBase(cs)
  local sp = cs.lastSp or 0
  return (cs.total or 0) - sp + (sp > 0.5 and 1 or 0)   -- la meta mas cercana por delante (parrilla) o por detras
end

local function kcrOnState(ns, t, msg, code, mode)
  -- 1.10.7 uses the same sporting state Yellow for ordinary yellow and FCY.
  -- Updated server transmits an explicit FCY/YELLOW marker without changing the CSP layout.
  if ns=='Yellow' then
    local legacy=(msg or ''):upper():find('FULL COURSE YELLOW',1,true)==1
    if mode=='FCY' or code=='fcy' or (mode~='YELLOW' and code=='yellow' and legacy) then ns='FCY'
    elseif mode~='YELLOW' and code~='yellow' and code~='monitor' and S.kcr.state=='FCY' then ns='FCY' end
  end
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
  TV.link.rx=0 TV.link.raw=0 TV.link.sharedRx=0 TV.link.acks={} TV.link.lastRx=-100 TV.localSeq=nil TV.localSeen=nil
  TV.full,TV.fast,TV.clock,TV.old,TV.nextRead=false,nil,nil,{},0
  TV.stateEventAt=nil
  TV.director = nil
  if PRO.reset then PRO.reset() end
  if PRO.penaltyReset then PRO.penaltyReset() end
  TV.primaryPair=nil
  PIP.selected={} PIP.pair=nil releasePip()
  TV.target, TV.retryFocus = nil, nil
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
  local skinTeam, carName, num, classTags
  local slot=slotOf(ac.getCar(i),i)
  local root = try(ac.getFolder, (ac.FolderID or {}).ContentCars)
  if root and carId ~= '' then
    if skin ~= '' then
      local txt = readFile(root .. '/' .. carId .. '/skins/' .. skin .. '/ui_skin.json')
      skinTeam = jsonField(txt, 'team')
      num=jsonField(txt,'number') or (txt and txt:match('"number"%s*:%s*(%d+)'))
    end
    local carJson=readFile(root .. '/' .. carId .. '/ui/ui_car.json')
    carName=jsonField(carJson,'name')
    classTags=carJson and ((jsonField(carJson,'class') or '')..' '..(carJson:match('"tags"%s*:%s*(%b[])') or ''))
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
    carId = carId, name = name, label = driverLabel(name), team = team, classTags=classTags,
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
  -- Guardar el perfil medido aunque el cierre de parciales no esté completo:
  -- se aceptará como referencia solo si el mejor tiempo oficial coincide.
  if validTime(total) and not cur.pit then
    cs.lastTiming={ms=total,profile=profile,s=lap.s,t=S.now}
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
  local hz, hzList, incidents = {}, {}, {}
  local leader = 0
  local state=S.kcr.state
  -- Idle es el estado normal de Dirección en libres/cuali. Solo es espera en carrera.
  local waiting=kind=='race' and (KCR_FRESH[state] or state=='RollingStart' or (not state and field(sim,'isSessionStarted')==false))
  local neutral=state=='SafetyCar' or state=='FCY' or state=='Yellow' or state=='RedFlag' or state=='RedFlagFormation' or state=='Finished'
  local activeSession=not waiting and not neutral and (kind~='race' or state=='Green' or field(sim,'isSessionStarted')==true)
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
        local sp=tonumber(field(car,'splinePosition'))
        if car.isInPitlane or field(car,'isInPit') or waiting or neutral or not sp or sp<0 or sp>1 then
          cs.wasMoving = false
          cs.stopT = nil
        elseif v >= 15 then
          cs.wasMoving = true
          cs.stopT = nil
        elseif v < CONFIG.stoppedSpeedKmh and (cs.wasMoving or activeSession) then
          -- A stopped car is a sector hazard even if it is the ONLY racing car.
          -- A valid active-session position also handles late-joining spectators.
          cs.stopT = cs.stopT or S.now
          if S.now - cs.stopT >= CONFIG.stoppedSeconds then
            local k = sectorIndex(sp)
            if not hz[k] then hz[k] = true hzList[#hzList + 1] = k end
            incidents[i] = {who=cs.who, exact=false}
          end
        else
          cs.stopT = nil
        end
      end
    end
  end
  table.sort(hzList)
  -- No borrar un peligro porque no haya otro piloto circulando.
  local f = simFlag(sim)
  if waiting then hz,hzList,incidents={},{},{} end
  -- En SC/FCY o roja no confundimos coches ralentizados por Dirección con accidentes.
  if state=='SafetyCar' or state=='FCY' or state=='Yellow' or state=='RedFlag' or state=='RedFlagFormation' or state=='Finished' then incidents={} end
  if f and f[3]=='yellow' then
    -- CSP's Caution is LOCAL to the viewer, not a race-wide instruction.
    -- Do not promote an unmapped alert from the spectator/SC/box to the broadcast.
    if waiting then f=nil
    elseif not f[4] then
      local index=tonumber(field(sim,'raceFlagCause'))
      local cause=index and index>=0 and index<(sim.carsCount or 0) and try(ac.getCar,index)
      local sp=cause and tonumber(field(cause,'splinePosition'))
      local slot=cause and slotOf(cause,index)
      local valid=cause and cause.isConnected and not cause.isInPitlane and not field(cause,'isInPit')
        and not inList(CONFIG.hiddenSlots,slot) and not inList(CONFIG.safetyCarSlots,slot)
        and sp and sp>=0 and sp<=1
      if not valid then
        -- Only genuine, independently detected sectors may still be yellow.
        -- An unknown/local cause alone must never produce AMARILLA with 3 green sectors.
        f=nil
      else
        local k=sectorIndex(sp)
        if not hz[k] then hz[k]=true hzList[#hzList+1]=k table.sort(hzList) end
        local cs=S.cars[index]
        if state~='FCY' and state~='Yellow' and state~='RedFlag' and state~='RedFlagFormation' and state~='Finished'
            and state~='SafetyCar' and cs then
          incidents[index]={who=cs.who,exact=true}
        end
      end
    end
  end
  -- Con KCRLeague en Green o Yellow no hay periodo de Safety Car, aunque su coche este fuera de boxes
  local scOff = S.kcr.state == 'Green' or S.kcr.state == 'FCY' or S.kcr.state == 'Yellow'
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
    T.key,T.text,T.color,T.all='fcy','FCY / FULL COURSE YELLOW','yellow','yellow'
    local v=tonumber(field(sim,'pitsSpeedLimit'))
    T.detail=(v and v>=20 and v<=150 and ('LIMITADOR '..math.floor(v+.5)..' KM/H') or 'LIMITADOR OBLIGATORIO')..'  /  NO ADELANTAR'
  elseif state=='Yellow' then
    T.key,T.text,T.color,T.all='yellow','AMARILLA GENERAL','yellow','yellow'
  elseif waiting then
    T.key,T.text='grid',state=='Formation' and 'FORMACIÓN' or state=='RollingStart' and 'SALIDA LANZADA' or 'ESPERA'
  elseif sc.active and not scOff and not state then
    T.key, T.text, T.color, T.all = 'sc', 'SAFETY CAR', 'orange', 'orange'
  elseif (f and f[3] == 'chequered') or (derivedFinish and not f) then
    T.key, T.text, T.color = 'chequered', 'CHEQUERED FLAG', 'chequered'
  elseif (f and f[3] == 'yellow' and (f[4] or #hzList>0)) or (CONFIG.stoppedCarBanner and not f and #hzList > 0) then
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
  T.incidents=incidents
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
local function syncClock(kind)
  if S.now<(TV.nextRead or 0) then return end
  TV.nextRead=S.now+.25
  local cached=TV.clock
  TV.clock=nil
  TV.clockStatus='SIN RELOJ KCR'
  local sources={}
  local relayText=relayNow() and field(TV.monitorRelay,'clock')
  if type(relayText)=='string' and relayText~='' then sources[#sources+1]=relayText end
  for _,p in ipairs(paths) do local raw=readFile(p) if raw then sources[#sources+1]=raw end end
  local sessionKind={race='race',qualifying='qualy',qualify='qualy',practice='practice'}
  local official={Idle=true,Grid=true,Formation=true,RollingStart=true,Green=true,
    Yellow=true,FCY=true,SafetyCar=true,RedFlag=true,RedFlagFormation=true,Finished=true}
  local best=nil
  for _,raw in ipairs(sources) do
    raw=raw:gsub('^%s+',''):gsub('%s+$','')
    local stamp,mode,left,total,done,running,finish,state,session,scIn=raw:match('^(%d+)%s+(%a+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d)%s+(%d)%s+(%a+)%s+(%a+)%s+(%d)$')
    if not stamp then stamp,mode,left,total,done,running,finish=raw:match('^(%d+)%s+(%a+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d)%s+(%d)$') end
    local wall=wallNow()
    if stamp and wall and math.abs(wall-tonumber(stamp)/1000)<4 and (not session or not kind or sessionKind[session:lower()]==kind) then
      if not best or tonumber(stamp)>best.stamp then
        best={stamp=tonumber(stamp),mode=mode,left=left,total=total,done=done,running=running,finish=finish,state=state,session=session,scIn=scIn}
      end
    end
  end
  if not best then
    -- A temporary file lock must not erase the last fresh official snapshot.
    local wall=wallNow()
    if cached and cached.stamp and wall and math.abs(wall-cached.stamp/1000)<4 then
      TV.clock=cached TV.clockStatus='RELOJ OFICIAL KCR'
    end
    return
  end
  TV.clockStatus='MONITOR SIN CRONOMETRAJE'
  if best.mode=='time' or best.mode=='laps' or best.mode=='infinite' then
    TV.clock={mode=best.mode,left=tonumber(best.left),total=tonumber(best.total),done=tonumber(best.done),
      paused=best.running=='0',finish=best.finish=='1',stamp=best.stamp}
    TV.clockStatus='RELOJ OFICIAL KCR'
  end
  -- TCP monitor snapshot is an independent, fresh authoritative fallback. Do not
  -- overwrite a newly received native online order with a lagging snapshot.
  local state=best.state
  if official[state] then
    local recently=TV.stateEventAt and S.now-TV.stateEventAt<1.5
    if not recently or S.kcr.state==state then
      if S.kcr.state~=state then kcrOnState(state,S.now,'','monitor') end
      if state=='SafetyCar' and best.scIn~=nil then TV.scIn=best.scIn=='1' end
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
    initAutoHud()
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
      for _, ev in ipairs(q) do kcrOnState(ev[1],ev[2],ev[3],ev[4],ev[5]); TV.stateEventAt=S.now end
    end
    local kind, laps, timed = sessionInfo(sim)
    if (not TV.channel or not TV.ack or not TV.sharedChannel or not TV.sharedAck or not TV.localShared or not TV.monitorRelay) and S.now>=(TV.retry or 0) then listenTV() end
    if not sim.isReplayActive then pcall(syncClock,kind) else TV.clock=nil end
    updateTrack(sim, kind, laps, timed)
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

-- Comprueba dos coches en pista y con menos de un segundo, sin doblados.
local function closeBattle(a,b,trackLen)
  if not (a and b) or a.i==b.i then return nil end
  if a.car.isInPitlane or b.car.isInPitlane or field(a.car,'isInPit') or field(b.car,'isInPit')
      or (a.car.speedKmh or 0)<=5 or (b.car.speedKmh or 0)<=5 then return nil end
  -- La posición física decide el sentido, aunque el orden oficial tarde un frame en cambiar.
  if raceProgress(a.cs)<raceProgress(b.cs) then a,b=b,a end
  local sec,laps=raceGap(a,b,trackLen)
  if sec and sec>=0 and sec<CONFIG.battleSeconds and (not laps or laps==0) then
    return {front=a,back=b,sec=sec}
  end
end
local function manualBattle(a,b,kind,trackLen)
  if kind=='race' then return closeBattle(a,b,trackLen) end
  if not (a and b) or a.i==b.i or trackLen<=0 then return nil end
  local pa,pb=tonumber(a.car.splinePosition),tonumber(b.car.splinePosition)
  if not pa or not pb then return nil end
  if a.car.isInPitlane or b.car.isInPitlane or field(a.car,'isInPit') or field(b.car,'isInPit')
     or (a.car.speedKmh or 0)<=5 or (b.car.speedKmh or 0)<=5 then return nil end
  local d=(pa-pb+.5)%1-.5
  if d<0 then a,b=b,a d=-d end
  local sec=d*trackLen/((b.car.speedKmh or 0)/3.6)
  if sec<CONFIG.battleSeconds then return {front=a,back=b,sec=sec} end
end
local function bestBattle(rows,trackLen,excluded)
  excluded=excluded or {}
  for j=2,#rows do
    local a,b=rows[j-1],rows[j]
    if not excluded[a.i] and not excluded[b.i] then
      local battle=closeBattle(a,b,trackLen)
      if battle then return battle end
    end
  end
end
-- Cuando no hay pelea <1s, elegir la menor distancia temporal válida entre
-- dos puestos consecutivos. Nunca boxes ni doblados; si faltan datos, rotación.
function PRO.closestBattle(rows,trackLen)
  local best
  for j=2,#rows do
    local a,b=rows[j-1],rows[j]
    if not (a.car.isInPitlane or b.car.isInPitlane or field(a.car,'isInPit') or field(b.car,'isInPit'))
       and (a.car.speedKmh or 0)>5 and (b.car.speedKmh or 0)>5 then
      local sec,laps,approx=raceGap(a,b,trackLen)
      if sec and sec>=0 and (not laps or laps==0) and (not best or sec<best.sec) then
        best={front=a,back=b,sec=sec,approx=approx}
      end
    end
  end
  return best
end
local function rowWho(r) return r.cs.who or (tostring(r.i)..'/'..tostring(r.info and r.info.name)) end
local function clickBattleRow(rows,i)
  local pick
  for _,r in ipairs(rows) do if r.i==i then pick=rowWho(r) break end end
  if not pick then return end
  PIP.enabled=true
  -- Dos clics distintos fijan una batalla; pulsar un seleccionado vuelve a automático.
  for _,id in ipairs(PIP.selected) do if id==pick then PIP.selected={} return end end
  if #PIP.selected>=2 then PIP.selected={pick} else PIP.selected[#PIP.selected+1]=pick end
end
local function secondaryBattle(rows,sim,kind,trackLen)
  if not PIP.enabled then return nil end
  local state=S.kcr.state
  if state=='RedFlag' or state=='RedFlagFormation' or state=='SafetyCar' or state=='FCY' or state=='Yellow' or state=='Finished'
     or (S.track and (S.track.key=='red' or S.track.key=='chequered' or S.track.key=='sc' or S.track.key=='fcy')) then return nil end
  if kind=='race' and (KCR_FRESH[state] or state=='RollingStart' or field(sim,'isSessionStarted')==false) then return nil end
  if #PIP.selected>0 then
    if #PIP.selected<2 then return nil end
    local a,b
    for _,r in ipairs(rows) do
      local id=rowWho(r)
      if id==PIP.selected[1] then a=r elseif id==PIP.selected[2] then b=r end
    end
    return manualBattle(a,b,kind,trackLen)
  end
  if not TV.auto or kind~='race' then return nil end
  local excluded={}
  if TV.primaryPair then
    excluded[TV.primaryPair.front.i]=true
    excluded[TV.primaryPair.back.i]=true
  elseif TV.target~=nil then excluded[TV.target]=true -- realización principal sobre un incidente
  else return nil end -- no hay batalla primaria
  return bestBattle(rows,trackLen,excluded)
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

-- Semáforo de sectores por piloto (libres/qualy). Tras cruzar meta conserva
-- la última vuelta hasta que se completa S1 de la nueva, para que se pueda leer S3.
local function sectorLamp(cs,k)
  local cur=cs.cur
  local lap=cur
  if cur and next(cur.s or {})==nil then lap=cs.last or cur end
  if not lap or not lap.s or not lap.s[k] or not lap.col then return 'none' end
  local v,c=lap.s[k],lap.col[k]
  if c=='purple' and S.bestSec[k] and v<=S.bestSec[k] then return 'purple' end
  if (c=='purple' or c=='green') and cs.pb and cs.pb[k] and v<=cs.pb[k] then return 'green' end
  if c=='yellow' or c=='green' or c=='purple' then return 'yellow' end
  return 'none'
end
local TOWER_HEAD, TOWER_ROW, TOWER_TOP, TOWER_WIDTH=66,30,60,410
local function towerWidth(kind) return TOWER_WIDTH+(kind=='race' and 0 or 48) end
local function drawTower(rows, kind, sim, laps, timed, sess, u, focusIdx, trackLen)
  local x0, y0 = 24 * u, TOWER_TOP * u
  local W, headH, rowH = towerWidth(kind) * u, TOWER_HEAD * u, TOWER_ROW * u
  local brand=rgbm(1,.79,.27,1)
  local towerBlack=rgbm(.031,.041,.067,1)
  local rowA,rowB=rgbm(.053,.065,.09,1),rgbm(.075,.089,.115,1)
  local focusedRow=rgbm(.17,.145,.09,1)
  local function tr(x,y,w,h,c) ui.drawRectFilled(vec2(x,y),vec2(x+w,y+h),c) end
  local count = math.min(#rows, CONFIG.maxRows)
  S.hit = {}   -- rectangulos clicables de esta frame (lo usa handleFocusInput)

  -- Identidad de emisión KCR: misma paleta que el panel de telemetría inferior.
  tr(x0-1*u,y0-1*u,W+2*u,headH+rowH*count+2*u,towerBlack)
  tr(x0,y0,W,headH,towerBlack)
  tr(x0,y0,W,3*u,brand)
  tr(x0,y0+3*u,122*u,30*u,brand)
  drawText('KCR  /  TV',18*u,x0+9*u,y0+6*u,towerBlack)
  drawTextRight("KING'S CHAMPIONSHIP RACING",11*u,x0+W-10*u,y0+12*u,brand)
  tr(x0,y0+33*u,W,1*u,brand)
  local title
  if kind == 'race' then
    local lead = rows[1] and raceProgress(rows[1].cs) or 0
    local lap = math.max(1, math.floor(lead) + 1)
    local c=TV.clock
    local left,paused
    if c then
      lap=(c.done or 0)+1
      if c.mode=='time' then left=c.left paused=c.paused elseif c.mode=='laps' then laps=c.total end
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
    elseif c and c.mode=='infinite' then title=title..'   SIN LÍMITE'
    else title=title..'   SIN RELOJ' end
    if (c and c.finish) or S.kcr.state=='Finished' or (not left and laps and laps>0 and lap>laps) then title='FINAL' end
  else
    local clock=TV.clock
    local label=kind=='qualy' and 'QUALY  ' or 'LIBRES  '
    if clock and clock.finish then title=label..'FINAL'
    elseif clock and clock.mode=='time' then title=label..fmtClock(math.ceil(clock.left/1000)*1000)..(clock.paused and ' II' or '')
    elseif clock and clock.mode=='infinite' then title=label..'SIN LÍMITE'
    else title=label..fmtClock(timeLeftMs(sim,sess)) end
  end
  if PRO.class then title=PRO.class..' / '..title end
  drawText(title, (PRO.class and 13 or (kind=='race' and 17 or 19)) * u, x0 + 12 * u, y0 + 40 * u, COL.white())
  local timingHead=S.mode=='leader' and 'LEADER' or 'INTERVAL'
  if kind~='race' then
    timingHead='MEJOR  /  '..timingHead
    drawTextCenter('S1 S2 S3',9*u,x0+221*u,y0+45*u,brand)
  end
  drawTextRight(timingHead, 12 * u, x0 + W - 12 * u, y0 + 43 * u, brand)

  -- cuerpo
  local by = y0 + headH
  tr(x0,by,W,rowH*count,towerBlack)
  for k = 1, count do
    local r = rows[k]
    local y = by + (k - 1) * rowH
    S.hit[#S.hit + 1] = { x1 = x0, y1 = y, x2 = x0 + W, y2 = y + rowH, idx = r.i }
    local focused=r.i==focusIdx
    tr(x0,y,W,rowH,focused and focusedRow or (k%2==0 and rowB or rowA))
    local chosen=false
    for _,who in ipairs(PIP.selected) do if who==rowWho(r) then chosen=true break end end
    local pip=PIP.pair
    if chosen or (pip and (pip.front.i==r.i or pip.back.i==r.i)) then tr(x0+W-3*u,y,3*u,rowH,rgbm(.15,.83,1,1)) end
    if focused then tr(x0,y,3*u,rowH,brand)
    elseif S.hover == r.i then tr(x0,y,W,rowH,rgbm(1,1,1,.10)) end
    local vr=TV.fast and TV.fast.who==r.cs.who
    -- Posiciones doradas; P1/enfocado destacado; morado sólo para vuelta rápida.
    local posFill=vr and COL.purple() or ((k==1 or focused) and brand or towerBlack)
    tr(x0+5*u,y+3*u,30*u,rowH-6*u,posFill)
    drawTextCenter(tostring(k),17*u,x0+20*u,y+5*u,(vr or k==1 or focused) and towerBlack or brand)
    -- color de equipo
    ui.drawRectFilled(vec2(x0 + 38 * u, y + 3 * u), vec2(x0 + 42 * u, y + rowH - 3 * u), rgb(r.info.color))
    -- escudo
    if r.info.badge then
      pcall(ui.drawImage, r.info.badge, vec2(x0 + 47 * u, y + 3 * u), vec2(x0 + 47 * u + (rowH - 6 * u), y + rowH - 3 * u),
        rgbm(1, 1, 1, 1), vec2(0, 0), vec2(1, 1), true)
    end
    -- El mismo diseño KCR y el mismo icono de goma en las tres sesiones.
    local nameSize=17*u
    local maxNameWidth=(kind=='race' and 145 or 110)*u
    local name=r.info.label
    local function measured(t,size)
      local m=try(ui.measureDWriteText,t,size)
      return m and m.x or #t*size*.55
    end
    while measured(name,nameSize)>maxNameWidth and nameSize>10*u do nameSize=nameSize-u end
    drawText(name,nameSize,x0+82*u,y+(rowH-nameSize)/2-1*u,focused and brand or COL.white())
    if kind=='race' then
      local pit=PRO.pits and PRO.pits[rowWho(r)]
      if pit and pit.age~=nil then drawTextRight(tostring(pit.age)..'V',10*u,x0+239*u,y+3*u,COL.dim()) end
      if not PRO.class and PRO.classes and #PRO.classes>1 and r.classPos then
        drawTextRight(tostring(r.classPos)..' '..(r.class or ''):sub(1,3),9*u,x0+240*u,y+18*u,COL.dim())
      end
      local txt, st = gapText(rows, k, kind, trackLen)
      local gcol = COL.white()
      if st == 'leader' then gcol=brand
      elseif st == 'pit' then gcol = COL.pit()
      elseif st == 'none' or st == 'lapped' then gcol = COL.dim() end
      drawTextRight(txt, 16 * u, x0 + W - 46 * u, y + 6 * u, gcol)
    else
      -- Libres/qualy: semáforos de sectores de cada piloto, tiempos absolutos y diferencias.
      local n=math.min(5,math.max(1,#(S.secStart or {0,1/3,2/3})))
      local sw=(48-(n-1)*2)/n
      local colors={
        yellow=rgbm(1,.79,.05,1),green=rgbm(.10,.74,.29,1),
        purple=rgbm(.70,.20,.95,1),none=rgbm(.18,.20,.24,1)
      }
      for sec=1,n do
        local color=sectorLamp(r.cs,sec)
        local xx=x0+(197+(sec-1)*(sw+2))*u
        tr(xx,y+11*u,sw*u,8*u,colors[color] or colors.none)
      end
      local best=r.best and fmtLap(r.best) or '--:--.---'
      local delta='—'
      local dcol=COL.dim()
      if k>1 and r.best then
        local ref=S.mode=='leader' and rows[1] or rows[k-1]
        if ref and ref.best then delta=fmtGap((r.best-ref.best)/1000) dcol=COL.white() end
      end
      drawTextRight(best,15*u,x0+331*u,y+7*u,r.best and (k==1 and COL.purple() or COL.white()) or COL.dim())
      if r.car.isInPitlane then delta='PIT' dcol=COL.pit() end
      drawTextRight(delta,14*u,x0+W-46*u,y+7*u,dcol)
    end
    -- neumatico
    drawTyre(x0 + W - 22 * u, y + rowH / 2, 10 * u, tyreOf(r.i, r.car))
    if k < count then
      ui.drawLine(vec2(x0 + 4 * u, y + rowH), vec2(x0 + W - 4 * u, y + rowH), rgbm(.82,.65,.25,.13), 1)
    end
  end
  tr(x0,by+rowH*count,W,2*u,brand)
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
    local tr=S.track or {}
    for i,sp in ipairs(S.secStart or {0,1/3,2/3}) do
      local endSp=S.secStart[i+1] or 1
      local key=tr.all or ((tr.hz or {})[i] and 'yellow')
      local col=key=='red' and COL.brake() or key=='yellow' and COL.yellow() or key=='orange' and rgbm(1,.5,.1,1) or COL.dim()
      ui.drawLine(vec2(x+w*sp,y+h/2),vec2(x+w*endSp,y+h/2),col,4*u)
      drawTextCenter('S'..i,11*u,x+w*(sp+endSp)/2,y+h/2+9*u,COL.white())
    end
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
  local function mp(p)
    return vec2(ox+((p.x+m.xo)/m.scale)*k,oy+((p.z+m.zo)/m.scale)*k)
  end
  local function hazard(sp)
    local tr=S.track or {}
    return tr.all or ((tr.hz or {})[sectorIndex(sp)] and 'yellow')
  end
  local colors={yellow=COL.yellow(),red=COL.brake(),orange=rgbm(1,.5,.1,1)}
  for i=0,119 do
    local a,b=PRO.path and PRO.path[i],PRO.path and PRO.path[(i+1)%120]
    local c=a and hazard(a.sp)
    if a and b and colors[c] then ui.drawLine(mp(a),mp(b),colors[c],4*u) end
  end
  for _, r in ipairs(rows) do
    local p = r.car.position
    if p then
      local px = ox + ((p.x + m.xo) / m.scale) * k
      local py = oy + ((p.z + m.zo) / m.scale) * k
      local focus = r.i == focusIdx
      local rad = (focus and 6 or 3.5) * u
      if focus then ui.drawCircleFilled(vec2(px, py), rad + 2 * u, rgbm(1, 1, 1, 1), 16) end
      local hazardColor=colors[hazard(r.car.splinePosition or 0)]
      if hazardColor and not r.car.isInPitlane then ui.drawCircleFilled(vec2(px,py),rad+2*u,hazardColor,16) end
      ui.drawCircleFilled(vec2(px, py), rad, rgb(r.info.color), 16)
      if focus or r.pos==1 then drawTextCenter(tostring(r.pos>0 and r.pos or '•'),12*u,px,py-20*u,COL.white()) end
    end
  end
  local sim=try(ac.getSim)
  for i=0,(sim and sim.carsCount or 0)-1 do
    local c=ac.getCar(i)
    if c and c.isConnected and inList(CONFIG.safetyCarSlots,slotOf(c,i)) and c.position
       and not c.isInPitlane and not field(c,'isInPit') then
      local v=mp(c.position)
      ui.drawRectFilled(vec2(v.x-6*u,v.y-5*u),vec2(v.x+6*u,v.y+5*u),colors.orange)
      drawTextCenter('SC',11*u,v.x,v.y-19*u,COL.white())
    end
  end
  local tr=S.track or {}
  for i=1,#(S.secStart or {}) do
    local col=tr.all or ((tr.hz or {})[i] and 'yellow')
    local ww=w/#S.secStart
    ui.drawRectFilled(vec2(x+(i-1)*ww,y+h+3*u),vec2(x+i*ww-2*u,y+h+17*u),colors[col] or rgbm(.09,.31,.16,1))
    drawTextCenter('S'..i,10*u,x+(i-.5)*ww,y+h+4*u,COL.white())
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
  drawTextRight('GOMA  /',14*u,x+746*u,y+161*u,gold)
  drawTyre(x+767*u,y+169*u,11*u,tyreOf(row.i,car))
  for k = 1, boxes do
    local bx = x + mapW + gap + (k - 1) * (boxW + gap)
    ui.drawRectFilled(vec2(bx, by), vec2(bx + boxW, by + bh), rgbm(0.10, 0.10, 0.14, 1), 4 * u)
    local label, txt, col, bar
    if k <= n then
      label = 'S' .. k
      local v = cs.cur.s[k]
      if v then
        txt, col = fmtSector(v), sectorColor(sectorLamp(cs,k))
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
  local x,y=24*u,(TOWER_TOP+TOWER_HEAD+TOWER_ROW*math.min(#rows,CONFIG.maxRows)+4)*u
  box(x,y,410*u,31*u,night)
  box(x,y,45*u,31*u,violet)
  drawText('VR',16*u,x+10*u,y+5*u,COL.white())
  fit(f.name,16*u,x+55*u,y+5*u,226*u,COL.white())
  drawTextRight(fmtLap(f.ms),18*u,x+399*u,y+4*u,COL.purple())

end
-- Compact telemetry: exact same source as the full information panel.
function TV.drawCompact(rows,k,W,H,u)
  local r=rows[k]
  local data=readings(r)
  local w,h=480*u,88*u
  local x,y=(W-w)/2,H-h-36*u
  box(x,y,w,h,night) box(x,y,w,3*u,gold)
  box(x,y+3*u,47*u,25*u,gold)
  drawTextCenter('P'..k,14*u,x+23*u,y+7*u,night)
  fit(r.info.name,15*u,x+56*u,y+6*u,350*u,COL.white())
  drawTextRight('KCR TV',11*u,x+w-8*u,y+8*u,gold)
  drawTextCenter(data.gear~=nil and gearText(data.gear) or '—',33*u,x+40*u,y+30*u,gold)
  drawTextCenter('MARCHA',9*u,x+40*u,y+69*u,COL.dim())
  drawTextCenter(r.car.speedKmh and tostring(math.floor(r.car.speedKmh+.5)) or '—',27*u,x+127*u,y+34*u,COL.white())
  drawTextCenter('KM/H',9*u,x+127*u,y+69*u,COL.dim())
  for j,v in ipairs({'GAS','FRENO'}) do
    local val=data[j==1 and 'gas' or 'brake']
    local yy=y+(33+(j-1)*25)*u
    drawText(v,11*u,x+191*u,yy,COL.dim())
    drawTextRight(pct(val),12*u,x+w-11*u,yy,COL.white())
    box(x+246*u,yy+3*u,177*u,8*u,slate)
    if val~=nil then box(x+246*u,yy+3*u,177*u*math.max(0,math.min(1,val)),8*u,j==1 and COL.throttle() or COL.brake()) end
  end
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
  -- Fondo opaco y una sola escritura por lectura. Los avisos van al pie.
  rect(430,63,357,95,rgbm(.031,.041,.067,1))
  mid('COMBUSTIBLE',13,505,78,COL.dim())
  if data.fuel~=nil then
    mid(string.format('%.1f L',data.fuel),26,505,105)
  end
  mid('DESGASTE  /',14,664,70,COL.dim())
  drawTyre(x+747*u,y+80*u,11*u,tyreOf(r.i,r.car))
  for j,side in ipairs({'DI','DD','TI','TD'}) do
    local val=data.tyres[j]
    local xx=600+92*((j-1)%2)
    local yy=j<3 and 97 or 126
    label(side,13,xx,yy+3,COL.dim())
    if val~=nil then
      drawTextRight(pct(val),17*u,x+(xx+76)*u,y+yy*u,val>.75 and COL.yellow() or COL.white())
    end
  end
  local prog=raceProgress(rows[1].cs)-raceProgress(r.cs)
  local dist=kind=='race' and len>0 and prog>=0 and string.format('%.0f m AL LÍDER',prog*len) or ''
  label(TV.auto and 'KCR   /   TV AUTO' or 'KCR   /   TV',13,12,163,gold)
  label(dist,13,218,163,COL.dim())
  local linkText
  if data.complete then linkText=data.localBridge and 'TV LINK LOCAL' or (data.t and (data.route=='shared' and 'TELEMETRÍA KCR SHARED' or 'TELEMETRÍA KCR') or 'DATOS CSP')
  elseif data.t or data.fuel or next(data.tyres) then linkText='DATOS PARCIALES'
  elseif TV.link.rx==0 then
    if TV.link.raw>0 then linkText='TV LINK: PAQUETES SIN PILOTO'
    else linkText=(TV.channel or TV.sharedChannel) and 'TV LINK: 0 PAQUETES' or 'TV LINK: SIN RECEPTOR CSP' end
  else linkText='TV LINK: SIN DATOS DE ESTE PILOTO' end
  drawTextRight(linkText,12*u,x+777*u,y+163*u,gold)
end

local FLAG_FILL = {
  green     = { { 0.05, 0.50, 0.22, 0.95 }, { 1, 1, 1 } },
  yellow    = { { 1.00, 0.82, 0.00, 0.98 }, { 0.05, 0.05, 0.05 } },
  red       = { { 0.85, 0.07, 0.07, 0.98 }, { 1, 1, 1 } },
  orange    = { { 1.00, 0.50, 0.00, 0.98 }, { 0.05, 0.05, 0.05 } },
  white     = { { 0.94, 0.94, 0.94, 0.98 }, { 0.05, 0.05, 0.05 } },
  chequered = { { 0.05, 0.05, 0.05, 0.98 }, { 1, 1, 1 } },
}

-- Banner estilo retransmisión: sólido, gran contraste y sector etiquetado.
local function statusLayout(u,W)
  local T=S.track
  local compact=not T or T.color=='green'
  local bw,bh=(compact and 390 or 490)*u,(T and T.detail and 58 or compact and 40 or 44)*u
  local x,y=(W-bw)/2,CONFIG.statusTop*u
  local bottom=y+bh+15*u
  if T and T.sc and T.sc.present then bottom=bottom+25*u end
  return x,y,bw,bh,bottom
end

local function drawTrackStatus(u,W)
  local T=S.track
  if not T then return end
  local x,y,bw,bh,bottom=statusLayout(u,W)
  local fill=FLAG_FILL[T.color] or FLAG_FILL.green
  local ink=rgbm(fill[2][1],fill[2][2],fill[2][3],1)
  local pulse=T.color=='green' and 1 or (.72+.28*(.5+.5*math.cos(S.now*2*math.pi/2.5)))
  local bg=rgbm(fill[1][1]*pulse,fill[1][2]*pulse,fill[1][3]*pulse,1)
  local dark=rgbm(.025,.035,.055,1)
  local white=rgbm(1,1,1,1)
  local function rect(a,b,c,d,col,round)
    ui.drawRectFilled(vec2(a,b),vec2(c,d),col,round or 0)
  end
  -- Sin marco exterior: placa de color directamente sobre la retransmisión.
  rect(x,y,x+bw,y+bh,bg,4*u)
  local alert=T.color=='yellow' or T.color=='red' or T.color=='orange'
  local bar=T.color~='green' and rgbm(pulse,pulse,pulse,1) or white
  if T.color=='chequered' then
    -- Dos banderas completas en blanco y negro, separadas por placa central.
    local sq=bh/4
    local cols=5
    for _,left in ipairs({x,x+bw-cols*sq}) do
      for r=0,3 do
        for c=0,cols-1 do
          rect(left+c*sq,y+r*sq,left+(c+1)*sq,y+(r+1)*sq,
               (r+c)%2==0 and rgbm(pulse,pulse,pulse,1) or dark)
        end
      end
    end
    rect(x+cols*sq,y,x+bw-cols*sq,y+bh,dark)
  else
    rect(x+4*u,y+4*u,x+12*u,y+bh-4*u,bar,2*u)
    rect(x+bw-12*u,y+4*u,x+bw-4*u,y+bh-4*u,bar,2*u)
    if alert then
      rect(x+19*u,y+4*u,x+bw-19*u,y+6*u,bar,1*u)
      rect(x+19*u,y+bh-6*u,x+bw-19*u,y+bh-4*u,bar,1*u)
    end
  end
  local font=(T.color=='green' and 22 or 25)*u
  local available=bw-(T.color=='chequered' and 2*bh*5/4+20*u or 55*u)
  while textWidth(T.text,font)>available and font>14*u do font=font-1*u end
  if T.key=='fcy' and T.detail then
    drawTextCenter(T.text,math.min(font,24*u),W/2,y+9*u,ink)
    local fs=15*u
    while textWidth(T.detail,fs)>available and fs>11*u do fs=fs-1*u end
    drawTextCenter(T.detail,fs,W/2,y+34*u,ink)
  else
    drawTextCenter(T.text,font,W/2,y+(bh-font)/2-2*u,ink)
  end

  -- Sectores grandes, con etiqueta y contraste; la lógica de banderas no se modifica.
  local ALL={
    yellow=rgbm(1,.82,0,1),red=rgbm(.85,.07,.07,1),orange=rgbm(1,.5,0,1)
  }
  local n=math.max(1,#(S.secStart or {}))
  local gap=5*u
  local sw=(bw-gap*(n-1))/n
  for k=1,n do
    local sx=x+(k-1)*(sw+gap)
    local hot=T.hz and T.hz[k]
    local c=hot and ALL.yellow or rgbm(.05,.46,.20,1)
    local txt=hot and dark or white
    if T.all and ALL[T.all] then c=ALL[T.all] txt=T.all=='red' and white or dark end
    if T.color=='chequered' then c=dark txt=white end
    rect(sx,y+bh+4*u,sx+sw,y+bh+14*u,c,2*u)
    drawTextCenter('S'..k,8*u,sx+sw/2,y+bh+4*u,txt)
  end
  if T.sc and T.sc.present then
    local cw,ch=162*u,21*u
    local cx,cy=(W-cw)/2,y+bh+19*u
    local on=T.sc.active
    rect(cx-2*u,cy-2*u,cx+cw+2*u,cy+ch+2*u,dark,4*u)
    rect(cx,cy,cx+cw,cy+ch,on and ALL.orange or dark,3*u)
    drawTextCenter(on and 'SC  ON TRACK' or 'SC  IN PIT',13*u,W/2,cy+3*u,on and dark or white)
  end
end

-- Cambiar el coche seguido (camara/HUD). Usa ac.focusCar con el indice de coche del cliente.
local function focusCarIndex(idx)
  if not ac.focusCar then
    logOnce('ac.focusCar no esta disponible en esta version de CSP')
    return
  end
  TV.next=S.now+CONFIG.autoSeconds
  PRO.lastCut=S.now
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
          if ui.mouseClicked(1) then clickBattleRow(rows,h.idx)
          elseif ui.mouseClicked(0) then TV.auto=false TV.target=nil if h.idx~=focusIdx then focusCarIndex(h.idx) end end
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
    TV.auto=false TV.target=nil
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

-- Seleccionar por puesto de carrera, no por cercanía visual (evita doblados
-- o coches de otra zona del circuito). El intervalo es relativo al enfocado.
local function selectNameTags(rows,focusIdx,kind,trackLen)
  local candidates,rank={},nil
  for k,r in ipairs(rows) do if r.i==focusIdx then rank=k break end end
  if not rank then return candidates end
  local focus=rows[rank]
  local lo,hi
  if kind~='race' then lo,hi=rank,rank
  elseif rank==1 then lo,hi=1,4
  elseif rank<=3 then lo,hi=1,5
  else lo,hi=rank-2,rank+2 end
  trackLen=tonumber(trackLen) or 0
  local threshold=math.max(0,tonumber(CONFIG.nameTagGapSeconds) or 3)
  for k=lo,math.min(hi,#rows) do
    local r=rows[k]
    local isFocus=k==rank
    local seconds
    if isFocus then seconds=0
    elseif not (r.car.isInPitlane or focus.car.isInPitlane or field(r.car,'isInPit') or field(focus.car,'isInPit')) then
      if kind=='race' then
        local a,b=focus,r
        if k<rank then a,b=r,focus end
        local sec,laps=raceGap(a,b,trackLen)
        if sec and (not laps or laps==0) then seconds=sec end
      end
    end
    if seconds and seconds>=0 and seconds<=threshold and r.car.position and r.info and field(r.car,'isInView')~=false then
      candidates[#candidates+1]={rank=k,r=r,focus=isFocus,d=seconds}
    end
  end
  -- Dibujar primero el enfocado; después los rivales con menor intervalo.
  table.sort(candidates,function(a,b)
    if a.focus~=b.focus then return a.focus end
    if a.d~=b.d then return a.d<b.d end
    return a.rank<b.rank
  end)
  return candidates
end

local function drawNameTags(rows,focusIdx,u,kind,trackLen)
  local tags,occupied={},{}
  local sc=ui.windowSize()
  local world=tagMode()=='3d' and S.renderHooked and type(render.debugText)=='function'
  local w,h=269*u,(kind=='qualy' and 94 or 75)*u
  local flagX,flagY,flagW,_,flagBottom=statusLayout(u,sc.x)
  if S.now<TV.untilT then flagBottom=flagBottom+25*u end
  local limit=math.max(0,math.min(5,math.floor(tonumber(CONFIG.nameTagLimit) or 5)))
  local candidates=selectNameTags(rows,focusIdx,kind,trackLen)
  local drawn=0
  for _,c in ipairs(candidates) do
    if drawn>=limit then break end
    local k,r,focus=c.rank,c.r,c.focus
    local pos,info=r.car.position,r.info
    if pos and info then
        local anchor=vec3(pos.x,pos.y+CONFIG.nameTagHeight,pos.z)
        local title='P'..k..'   #'..info.num..'   '..info.name
        local team=info.skinTeam or 'Equipo —'
        if world then
          tags[#tags+1]={pos=anchor,text=title..'\n'..team..'\n'..info.carName..(kind=='qualy' and '\n'..mini(r) or ''),col=COL.white(),scale=CONFIG.nameTagScale}
          drawn=drawn+1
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
              if ok and xx<(24+towerWidth(kind)+2)*u and yy< (TOWER_TOP+TOWER_HEAD+TOWER_ROW*math.min(#rows,CONFIG.maxRows)+4+(TV.fast and 34 or 0)+(PIP.pair and 175 or (#PIP.selected>0 and 30 or 0)))*u and yy+h>(TOWER_TOP-2)*u then ok=false end
              if ok and yy<flagBottom+5*u and yy+h>flagY-5*u and xx<flagX+flagW+8*u and xx+w>flagX-8*u then ok=false end
              if ok then
                for _,b in ipairs(occupied) do if math.abs(b.x-xx)<w+3*u and math.abs(b.y-yy)<h+3*u then ok=false break end end
              end
              if ok then x,y=xx,yy break end
            end
            if x then
              occupied[#occupied+1]={x=x,y=y}
              drawn=drawn+1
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

-- Registro independiente de visitas a boxes para el realizador (sin modificar
-- el contador de estrategia). La posición de entrada se conserva aunque el
-- piloto pierda puestos mientras está parado.
function PRO.trackAutoCar(r)
  return r and not (r.car.isInPitlane or field(r.car,'isInPit')) and (r.car.speedKmh or 0)>5
end
function PRO.pitCandidates(D,rows,permitted)
  D.pitTrack=D.pitTrack or {}
  local alive,best={},nil
  for k,r in ipairs(rows) do
    local id=rowWho(r) alive[id]=true
    local pit=r.car.isInPitlane or field(r.car,'isInPit') or false
    local p=D.pitTrack[id]
    if not p then p={wasPit=pit,rank=k} D.pitTrack[id]=p end
    if permitted then
      if pit and not p.wasPit then
        p.enterAt=S.now p.entryRank=p.rank or k
        p.stopAt=nil p.zeroAt=nil p.entryShown=false p.stopShown=false
      end
      if pit and p.enterAt then
        if (r.car.speedKmh or 0)<3 then
          p.zeroAt=p.zeroAt or S.now
          if not p.stopAt and S.now-p.zeroAt>=.3 then p.stopAt=S.now end
        else p.zeroAt=nil end
        local phase
        if p.stopAt and not p.stopShown and S.now-p.stopAt<7 then phase='stop'
        elseif not p.entryShown and not p.stopAt and S.now-p.enterAt<5 then phase='entry' end
        if phase then
          local rank=p.entryRank or k
          local score=100-rank*2+(phase=='stop' and 11 or -4)
          if not best or score>best.score then best={row=r,p=p,phase=phase,rank=rank,score=score,id=id} end
        end
      elseif not pit then p.enterAt=nil p.stopAt=nil p.zeroAt=nil end
    else p.enterAt=nil p.stopAt=nil p.zeroAt=nil end
    p.wasPit=pit p.rank=k
  end
  for id in pairs(D.pitTrack) do if not alive[id] then D.pitTrack[id]=nil end end
  if D.pitShot then
    local sh=D.pitShot local p=D.pitTrack[sh.id] local row
    for _,r in ipairs(rows) do if rowWho(r)==sh.id then row=r break end end
    if permitted and row and p and p.wasPit and S.now<sh.untilT then
      if p.stopAt and not p.stopShown then
        p.stopShown=true sh.phase='stop' sh.untilT=math.max(sh.untilT,p.stopAt+5)
      end
      local score=100-sh.rank*2+(sh.phase=='stop' and 11 or -4)
      if not best or score>=best.score then best={row=row,p=p,phase=sh.phase,rank=sh.rank,score=score,id=sh.id,holding=true} end
    else D.pitShot=nil end
  end
  return best
end
function PRO.battlePriority(pair,rows,finalLap)
  if not pair then return -math.huge end
  local rank=pair.front.pos
  for k,r in ipairs(rows) do if r.i==pair.front.i then rank=k break end end
  rank=rank or #rows
  -- Una lucha rueda con rueda o por victoria vale más que una entrada a boxes.
  return 100-rank*2+5+(pair.sec<.30 and 10 or pair.sec<.60 and 4 or 0)+(rank==1 and 5 or 0)+(finalLap and 7 or 0)
end

-- Realizador: un incidente nuevo interrumpe inmediatamente una batalla. No vuelve
-- a cortar por la misma amarilla mientras siga activa. Conserva el mando manual con Y.
local function updateDirector(rows,sim,kind,trackLen,focusIdx)
  local D=TV.director or {seen={},pending={}}
  TV.director=D
  local state=S.kcr.state
  local started=field(sim,'isSessionStarted')~=false and not KCR_FRESH[state] and state~='RollingStart'
  local permitted=started and state~='Finished' and state~='RedFlag' and state~='RedFlagFormation'
      and (not S.track or (S.track.key~='red' and S.track.key~='chequered'))
  local active=permitted and S.track and S.track.incidents or {}
  local connected={}
  for _,r in ipairs(rows) do connected[r.i]=r end
  for i,ev in pairs(active) do
    local r=connected[i]
    if r and not (r.car.isInPitlane or field(r.car,'isInPit')) and D.seen[i]~=ev.who then
      D.pending[i]={who=ev.who,exact=ev.exact,at=S.now}
      D.seen[i]=ev.who
    elseif r and D.pending[i] and ev.exact then D.pending[i].exact=true end
  end
  for i,who in pairs(D.seen) do
    if not active[i] or active[i].who~=who then D.seen[i]=nil end
  end
  for i,ev in pairs(D.pending) do
    local r=connected[i]
    if not permitted or not r or r.cs.who~=ev.who or r.car.isInPitlane or field(r.car,'isInPit')
       or S.now-ev.at>CONFIG.incidentQueueSeconds then D.pending[i]=nil end
  end
  local target
  TV.primaryPair=nil
  if D.incident then
    local r=connected[D.incident.i]
    if permitted and r and r.cs.who==D.incident.who and not r.car.isInPitlane and not field(r.car,'isInPit') and S.now<D.incident.untilT then
      target=D.incident.i
    else D.incident=nil end
  end
  if not target then
    -- Causa real de CSP antes de una deducción por coche parado. En empate, posición de carrera.
    local pick
    for _,r in ipairs(rows) do
      local e=D.pending[r.i]
      if e and (not pick or (e.exact and not pick.e.exact)) then pick={i=r.i,e=e} end
    end
    if pick then
      target=pick.i
      D.pending[target]=nil
      D.incident={i=target,who=pick.e.who,untilT=S.now+CONFIG.incidentSeconds}
      TV.hint=pick.e.exact and 'TV AUTO  /  INCIDENTE' or 'TV AUTO  /  POSIBLE INCIDENTE'
      TV.untilT=S.now+3
    end
  end
  local pitPick
  if kind=='race' then
    local pit=PRO.pitCandidates(D,rows,permitted)
    if not target and permitted then
      local allowBattle=state~='SafetyCar' and state~='FCY' and state~='Yellow'
        and (not S.track or (S.track.key~='red' and S.track.key~='chequered' and S.track.key~='sc' and S.track.key~='fcy'))
      local battle=allowBattle and bestBattle(rows,trackLen) or nil
      local finalLap=S.track and S.track.key=='white'
      if pit and pit.score>=PRO.battlePriority(battle,rows,finalLap) then
        pitPick=pit target=pit.row.i
      elseif battle then
        TV.primaryPair=battle target=battle.back.i
      elseif allowBattle then
        local closest=PRO.closestBattle(rows,trackLen)
        if closest then target=closest.back.i end
      end
    end
  end
  local polePick,launchPick,bestShot
  -- En libres/qualy los pilotos aún pueden cerrar una vuelta al caer la bandera
  -- a cuadros. No perder la última pole aunque el tiempo de sesión sea cero.
  local timingPermitted=kind~='race' and state~='RedFlag' and state~='RedFlagFormation' and state~='FCY' and state~='Yellow'
    and (not S.track or (S.track.key~='red' and S.track.key~='fcy'))
  if timingPermitted and PRO.firstFlying then
    if permitted then launchPick=PRO.firstFlying(D,rows) end
    bestShot=PRO.newBestShot(D,rows)
    if not target then
      if bestShot then target=bestShot.i launchPick=nil
      elseif launchPick then target=launchPick.i
      elseif PRO.qualyTarget then
        polePick=PRO.qualyTarget(rows,focusIdx)
        if polePick then target=polePick.row.i end
      end
    else launchPick=nil bestShot=nil end
  end
  if target then
    if pitPick and target==focusIdx and not pitPick.holding then
      pitPick.p.entryShown=true
      if pitPick.phase=='stop' then pitPick.p.stopShown=true end
      D.pitShot={id=pitPick.id,rank=pitPick.rank,phase=pitPick.phase,untilT=S.now+5}
      TV.hint='TV AUTO  /  BOXES P'..pitPick.rank TV.untilT=S.now+3
    end
    if bestShot and D.bestShot and not D.bestShot.announced then
      D.bestShot.announced=true
      TV.hint=(kind=='qualy' and 'NUEVA POLE PROVISIONAL  /  ' or 'NUEVA MEJOR VUELTA  /  ')..(bestShot.info.label or bestShot.info.name or 'PILOTO')..'  '..fmtLap(D.bestShot.ms)
      TV.untilT=S.now+4
    end
    if launchPick and target==focusIdx and D.launch and not D.launch.announced then
      D.launch.announced=true
      TV.hint='TV AUTO  /  INICIA VUELTA LANZADA' TV.untilT=S.now+3
    end
    if target~=focusIdx and (TV.target~=target or S.now>=(TV.retryFocus or 0)) then
      -- No retrasar un incidente. Las luchas esperan a que termine el plano anterior.
      local current=connected[focusIdx]
      local invalidQualy=polePick and current and not PRO.qualyActive(current)
      local urgentPit=pitPick and pitPick.phase=='stop' and not pitPick.holding
      local urgentPole=polePick and polePick.urgent
      local currentNotRolling=kind~='race' and not PRO.trackAutoCar(current)
      if D.incident or urgentPit or urgentPole or launchPick or bestShot or invalidQualy or currentNotRolling or not current or current.car.isInPitlane or field(current.car,'isInPit') or not PRO.lastCut or S.now-PRO.lastCut>=(kind=='race' and CONFIG.cameraMinHold or 2.5) then
        focusCarIndex(target)
        TV.retryFocus=S.now+.4
        if pitPick and not pitPick.holding then
          pitPick.p.entryShown=true
          if pitPick.phase=='stop' then pitPick.p.stopShown=true end
          D.pitShot={id=pitPick.id,rank=pitPick.rank,phase=pitPick.phase,untilT=S.now+5}
          TV.hint='TV AUTO  /  BOXES P'..pitPick.rank TV.untilT=S.now+3
        elseif bestShot then
          -- Aviso de mejor vuelta ya actualizado arriba.
        elseif launchPick then
          if D.launch then D.launch.announced=true end
          TV.hint='TV AUTO  /  INICIA VUELTA LANZADA' TV.untilT=S.now+3
        elseif polePick then
          local c=polePick
          TV.hint=c.tier==1 and (kind=='qualy' and 'TV AUTO  /  CANDIDATO A POLE' or 'TV AUTO  /  CANDIDATO A MEJOR VUELTA') or 'TV AUTO  /  VUELTA LANZADA'
          if c.s1 and c.delta then TV.hint=TV.hint..'  /  S1 '..fmtDelta(c.s1)..'   Δ '..fmtDelta(c.delta)
          elseif c.s1 then TV.hint=TV.hint..'  /  S1 '..fmtDelta(c.s1) end
          TV.untilT=S.now+3
        end
      end
    end
    TV.next=S.now+CONFIG.autoSeconds
  elseif #rows>0 and (S.now>=TV.next or not PRO.trackAutoCar(connected[focusIdx])) then
    -- En libres/qualy incluso la rotación de emergencia evita boxes y la parrilla.
    -- Si todos están en boxes, no seleccionar otro coche de boxes; esperar a pista.
    local n=0
    for j,r in ipairs(rows) do if r.i==focusIdx then n=j end end
    if permitted then
      local nextRow
      for j=1,#rows do
        local r=rows[(n+j-1)%#rows+1]
        if PRO.trackAutoCar(r) then nextRow=r break end
      end
      if nextRow and nextRow.i~=focusIdx then
        focusCarIndex(nextRow.i)
      end
    end
    TV.next=S.now+CONFIG.autoSeconds
  end
  TV.target=target
end

-- Una única ventana integrada en la torre con las dos orientaciones de techo.
-- Escena explícita de pista y coches individuales. Evita depender sólo de
-- la jerarquía agrupada de la cámara principal y solicita todos los LOD de pista.
local function sceneCars(rows)
  local ids={}
  local sim=try(ac.getSim)
  if sim then
    for i=0,(sim.carsCount or 0)-1 do
      local c=try(ac.getCar,i)
      if c and c.isConnected~=false then ids[#ids+1]=i end
    end
  else
    for _,r in ipairs(rows or {}) do ids[#ids+1]=r.i end
    table.sort(ids)
  end
  return ids,table.concat(ids,',')
end
local function makeScene(ids)
  local ok,ref=pcall(function()
    local track=ac.findNodes('trackRoot:yes')
    if not track or #track==0 then error('Sin trackRoot') end
    local n=0
    for _,i in ipairs(ids) do
      local node=ac.findNodes('carRoot:'..i)
      if node and #node>0 then track:append(node) n=n+1 end
    end
    if n<#ids or n==0 then error('Raíces de coches incompletas; usar escena completa') end
    return track
  end)
  if ok and ref then return ref end
  ref=ac.findNodes('sceneRoot:yes')
  if not ref or #ref==0 then error('Escena 3D no disponible') end
  return ref
end
local function makeRoofShot(which,ids)
  if not PIP.scene then PIP.scene=makeScene(ids) end
  local aa=render and render.AntialiasingMode
  local hdr=not PIP.neutral and aa and tonumber(aa.SimplifiedYEBIS)
  local shot
  local res=(PRO.eco or (PRO.hudRate and PRO.hudRate<35)) and vec2(256,144) or vec2(320,180)
  if hdr then shot=try(ac.GeometryShot,PIP.scene,res,1,false,hdr) end
  if not shot then
    hdr=nil
    shot=ac.GeometryShot(PIP.scene,res,1,false)
  end
  if not shot then error('No se pudo crear cámara CSP') end
  PIP.shots[which]=shot
  PIP.lightMode=hdr and 'HDR' or 'NEUTRO'
  pcall(function() shot:setName('KCR BATALLA '..which) end)
  -- SimplifiedYEBIS hace conversión HDR a LDR; evita el fotograma oscuro sin
  -- gastar el coste del postprocesado completo de la cámara principal.
  pcall(function() shot:setSky(true) end)
  pcall(function() shot:setOriginalLighting(hdr~=nil) end)
  pcall(function()
    shot:setShadersType(hdr and (render.ShadersType.SimplifiedWithLights or render.ShadersType.Simplified)
      or render.ShadersType.Simplified)
  end)
  if not hdr then pcall(function() shot:setAmbientColor(rgbm(3,3,3,1)) end) end
  pcall(function() shot:setTransparentPass(true) end)
  pcall(function() shot:setMaxLayer(5) end)
  pcall(function() shot:setFakeCarShadows(false) end)
  pcall(function() shot:setParticles(false) end)
  pcall(function() shot:setGrass(false) end)
  pcall(function() shot:setClippingPlanes(.05,450) end)
  pcall(function() shot:setOpaqueAlphaFix(true) end)
  return shot
end
local function roofCamera(r,reverse,opponent)
  local c=r.car
  if not (c.position and c.look and c.up) then error('Coche sin posición') end
  local h=CONFIG.battleRoofHeight
  local bounds=field(c,'aabbSize')
  local by=bounds and tonumber(field(bounds,'y'))
  if by and by>.5 and by<2.1 then h=math.max(h,by+.12) end
  local pos=c.position+c.up*h+c.look*.1
  local direction=reverse and c.look*(-1) or c.look
  -- Corrección horizontal suave hacia el rival: evita que desaparezca
  -- del encuadre en una curva cerrada, sin convertirlo en una cámara libre.
  if opponent and opponent.car and opponent.car.position then
    local q=opponent.car.position
    local dx,dz=q.x-pos.x,q.z-pos.z
    local len=math.sqrt(dx*dx+dz*dz)
    if len>.5 then
      local ax,az=dx/len,dz/len
      local dot=ax*direction.x+az*direction.z
      if dot>.12 then
        local x,y,z=direction.x*.65+ax*.35,direction.y*.65-.035,direction.z*.65+az*.35
        local n=math.sqrt(x*x+y*y+z*z)
        if n>0 then direction=vec3(x/n,y/n,z/n) end
      end
    end
  end
  return pos,direction,c.up
end
local function updateRoofShots(pair,rows)
  local who=rowWho(pair.front)..'|'..rowWho(pair.back)
  local ids,sig=sceneCars(rows)
  if PIP.sceneSig and sig~=PIP.sceneSig then releasePip() end
  if who~=PIP.who then PIP.who=who PIP.ready=false PIP.next=0 PIP.last={} PIP.turn=nil end
  if S.now<(PIP.next or 0) then return end
  local ok,err=pcall(function()
    PIP.sceneSig=sig
    local rear=PIP.shots.rear or makeRoofShot('rear',ids)
    local forward=PIP.shots.forward or makeRoofShot('forward',ids)
    PIP.last=PIP.last or {} PIP.rate=PIP.rate or {}
    local function capture(key,shot,r,reverse,opponent)
      local p,d,u=roofCamera(r,reverse,opponent)
      shot:update(p,d,u,64)
      local last=PIP.last[key]
      if last and S.now>last then
        local rate=1/(S.now-last)
        PIP.rate[key]=PIP.rate[key] and PIP.rate[key]*.8+rate*.2 or rate
      end
      PIP.last[key]=S.now
    end
    if not PIP.ready then
      -- Primera imagen y cambio de papeles sincronizados; posteriormente
      -- una sola cámara por frame evita picos de dos renderizados simultáneos.
      capture('rear',rear,pair.front,true,pair.back)
      capture('forward',forward,pair.back,false,pair.front)
      PIP.turn='rear'
    else
      local fps=CONFIG.battleRoofFPS
      if PRO.eco then fps=math.min(fps,12)
      elseif PRO.hudRate then
        if PRO.hudRate<25 then fps=math.min(fps,5)
        elseif PRO.hudRate<40 then fps=math.min(fps,12)
        elseif PRO.hudRate<55 then fps=math.min(fps,20) end
      end
      local interval=1/math.max(5,fps)
      local key=PIP.turn or 'rear'
      local other=key=='rear' and 'forward' or 'rear'
      if S.now-(PIP.last[key] or 0)+.002<interval then key=other end
      if S.now-(PIP.last[key] or 0)+.002>=interval then
        if key=='rear' then capture(key,rear,pair.front,true,pair.back)
        else capture(key,forward,pair.back,false,pair.front) end
        PIP.turn=key=='rear' and 'forward' or 'rear'
      end
    end
    PIP.ready=true PIP.error=nil
  end)
  if ok then PIP.next=0
  else
    releasePip() PIP.who=who PIP.next=S.now+2 PIP.error=tostring(err)
    -- Si la conversión HDR de esta versión falla, intentar luz neutra.
    if not PIP.neutral then PIP.neutral=true PIP.next=S.now+.2 end
    logOnce('Batalla TV: '..PIP.error)
  end
end
local function drawBattlePanel(rows,kind,u,H)
  local pair=PIP.pair
  if not pair and #PIP.selected==0 then
    if next(PIP.shots) then releasePip() end
    return
  end
  if not PIP.enabled then return end
  local x=24*u
  local w=towerWidth(kind)*u
  local y=(TOWER_TOP+TOWER_HEAD+TOWER_ROW*math.min(#rows,CONFIG.maxRows)+5)*u
  if TV.fast then y=y+34*u end
  if not pair then
    if next(PIP.shots) then releasePip() end
    box(x,y,w,25*u,night) box(x,y,3*u,25*u,gold)
    local msg=#PIP.selected==1 and 'BATALLA TV  /  ELIGE OTRO PILOTO' or 'BATALLA TV  /  ESPERANDO GAP <1 s'
    drawText(msg,12*u,x+9*u,y+6*u,gold)
    return
  end
  updateRoofShots(pair,rows)
  local iw=(w-12*u)/2
  local ih=iw*9/16
  local height=43*u+ih
  -- Evitar que el recuadro quede fuera de pantalla en parrillas largas.
  if y+height>H-8*u then
    ih=math.max(40*u,H-y-51*u)
    iw=math.min(iw,ih*16/9)
  end
  box(x,y,w,43*u+ih,night)
  box(x,y,w,3*u,gold)
  drawText('KCR / BATALLA TV',14*u,x+8*u,y+6*u,gold)
  local rr=PIP.rate or {}
  local fps=rr.rear and rr.forward and math.floor(math.min(rr.rear,rr.forward)+.5)
  local mode=(PIP.lightMode or '')..(fps and (' '..fps..' FPS') or '')
  drawTextCenter(mode,10*u,x+w*.68,y+9*u,COL.dim())
  drawTextRight(string.format('%.3f s',pair.sec),15*u,x+w-8*u,y+6*u,gold)
  local a,b=pair.front,pair.back
  local left=x+4*u
  local right=x+w-iw-4*u
  local imgY=y+42*u
  fit(a.info.label..'  /  ATRÁS',12*u,left,y+25*u,iw,COL.white())
  fit(b.info.label..'  /  ADELANTE',12*u,right,y+25*u,iw,COL.white())
  if PIP.ready then
    ui.drawImage(tostring(PIP.shots.rear),vec2(left,imgY),vec2(left+iw,imgY+ih))
    ui.drawImage(tostring(PIP.shots.forward),vec2(right,imgY),vec2(right+iw,imgY+ih))
  else
    drawTextCenter('SIN IMAGEN CSP',12*u,x+w/2,imgY+ih/2,COL.dim())
  end
end

-- Realización KCR 2.1: datos derivados con umbrales, sin escribir en la simulación.
PRO.reset=function()
  PRO.hist={} PRO.pits={} PRO.order={} PRO.pending={} PRO.events={} PRO.frames={}
  PRO.path={} PRO.next=0 PRO.nextPos=0 PRO.lastEvent=nil PRO.replay=nil PRO.capture=nil
  PRO.class=nil PRO.incidents={} PRO.lastKind=nil PRO.lastCut=nil PRO.lastFrame=nil
  PRO.noticeQueue={} PRO.noticeActive=nil PRO.noticeSerial=0 PRO.fastNoticeKey=nil
end
PRO.reset()
function PRO.classOf(r)
  local cfg=CONFIG.carClasses or {}
  local id=(r.info.carId or ''):lower()
  local s=(id..' '..(r.info.carName or '')..' '..(r.info.classTags or '')):lower()
  local override=cfg[r.info.carId]
  if override then return tostring(override) end
  if s:find('lmp2') or s:find('oreca 07') or s:find('oreca_07') then return 'LMP2' end
  if s:find('lmp3') then return 'LMP3' end
  if s:find('lmdh') or s:find('hypercar') or s:find('lmh') or s:find('v%-series%.r') or s:find('v_series_r') or s:find('gtp') then return 'HYPERCAR' end
  if s:find('gt3') or s:find('gtd') then return 'GT3' end
  if s:find('gte') or s:find('gtlm') then return 'GTE' end
  if s:find('gt4') then return 'GT4' end
  return 'OTROS'
end
function PRO.classRows(rows)
  local classes,seen={},{}
  for _,r in ipairs(rows) do
    r.class=PRO.classOf(r)
    if not seen[r.class] then seen[r.class]=0 classes[#classes+1]=r.class end
    seen[r.class]=seen[r.class]+1 r.classPos=seen[r.class]
  end
  table.sort(classes)
  PRO.classes=classes
  if not PRO.class or not seen[PRO.class] then PRO.class=nil return rows end
  local subset={}
  for _,r in ipairs(rows) do if r.class==PRO.class then subset[#subset+1]=r end end
  return subset
end
function PRO.cycleClass()
  if not PRO.class then PRO.class=(PRO.classes or {})[1] return end
  for i,c in ipairs(PRO.classes or {}) do if c==PRO.class then PRO.class=PRO.classes[i+1] return end end
  PRO.class=nil
end
function PRO.inPit(r) return r.car.isInPitlane or field(r.car,'isInPit') end
function PRO.liveRace(sim,kind)
  local k=S.track and S.track.key
  return kind=='race' and not field(sim,'isReplayActive') and field(sim,'isSessionStarted')~=false
    and not KCR_FRESH[S.kcr.state] and S.kcr.state~='RollingStart'
    and (not S.kcr.armed or S.kcr.started) and k~='grid' and k~='red' and k~='chequered'
end
function PRO.green(sim,kind)
  local k=S.track and S.track.key
  return PRO.liveRace(sim,kind) and k~='sc' and k~='fcy' and k~='yellow'
end
function PRO.emit(kind,a,b,extra)
  local e={kind=kind,t=S.now,a=a and a.info.name or '—',b=b and b.info.name or '',
    ai=a and rowWho(a),bi=b and rowWho(b),extra=extra or ''}
  PRO.events[#PRO.events+1]=e
  while #PRO.events>8 do table.remove(PRO.events,1) end
  if PRO.lastKind=='race' and PRO.noticeAdd then e.noticeClass='event' PRO.noticeAdd(e) end
  if kind=='ADELANTAMIENTO' or kind=='INCIDENTE' then
    local frames={}
    for _,f in ipairs(PRO.frames) do if S.now-f.t<=7 then frames[#frames+1]=f end end
    if #frames>=2 then PRO.capture={event=e,frames=frames,finish=S.now+3} end
  end
end
function PRO.profileAt(p,sp)
  if not p or not sp or sp<0 or sp>1 then return nil end
  local z=sp*N local c=math.floor(z)
  if c==N then return p[N] end
  local left,right=c,c+1
  while left>=0 and not p[left] and c-left<=8 do left=left-1 end
  while right<=N and not p[right] and right-c<=9 do right=right+1 end
  if left<0 or right>N or not p[left] or not p[right] or right-left>14 then return nil end
  return p[left]+(p[right]-p[left])*(z-left)/(right-left)
end
function PRO.pitLoss(cs,startSp,endSp,elapsed)
  local p=cs.bestProf
  local a,b=PRO.profileAt(p,startSp),PRO.profileAt(p,endSp)
  if not a or not b or not p[N] then return nil end
  local expected=(b-a+(endSp<startSp and p[N] or 0))/1000
  if expected<0 or expected>120 or elapsed<0 then return nil end
  return elapsed-expected
end
function PRO.sample(rows,sim,kind,len)
  if PRO.lastKind and PRO.lastKind~=kind then PRO.reset() end
  PRO.lastKind=kind
  if field(sim,'isReplayActive') then PRO.order={} PRO.pending={} return end
  if S.now<PRO.next then return end
  PRO.next=S.now+.18
  local race=PRO.liveRace(sim,kind)
  local green=PRO.green(sim,kind)
  local byId,newOrder,frame={},{},{t=S.now,cars={}}
  for k,r in ipairs(rows) do
    local id=rowWho(r) local c=r.car local cs=r.cs local sp=tonumber(c.splinePosition)
    byId[id]=r newOrder[k]=id
    local p=PRO.pits[id]
    local inPit=PRO.inPit(r) and true or false
    local lc=tonumber(c.lapCount) or 0
    local compound=tonumber(c.compoundIndex)
    if not p then p={count=0,lastPit=inPit,compound=compound,base=nil} PRO.pits[id]=p end
    if race and not p.racing then
      p.racing=true p.base=lc p.known=(lc==0 and raceProgress(cs)<.1) p.lastPit=inPit
    end
    if compound~=nil and p.compound~=nil and compound~=p.compound then p.base=lc p.known=true p.changedPit=true end
    p.compound=compound
    local telemetry=readings(r)
    local totalWear,nWear=0,0
    for j=1,4 do if telemetry.tyres[j]~=nil then totalWear=totalWear+telemetry.tyres[j] nWear=nWear+1 end end
    local avgWear=nWear==4 and totalWear/4 or nil
    if race then
      if inPit and not p.lastPit then
        p.enter=S.now p.entrySp=sp p.stopped=false p.entryWear=p.wear p.changedPit=false
        PRO.emit('ENTRADA BOXES',r,nil,'P'..k)
      elseif inPit and p.enter and (c.speedKmh or 0)<2 then p.stopped=true
      elseif not inPit and p.lastPit and p.enter then
        local elapsed=S.now-p.enter
        p.lastTime=elapsed p.loss=PRO.pitLoss(cs,p.entrySp,sp,elapsed)
        p.count=p.count+1
        if p.entryWear and avgWear and p.entryWear-avgWear>.025 then p.base=lc p.known=true
        elseif p.stopped and not p.changedPit then p.known=false end
        local msg=string.format('PIT %.1f s',elapsed)
        if p.loss then msg=msg..string.format('  /  PÉRDIDA ~%+.1f s',p.loss) end
        PRO.emit('SALIDA BOXES',r,nil,msg)
        p.enter=nil
      end
    else p.enter=nil end
    p.lastPit=inPit p.wear=avgWear p.age=p.known and math.max(0,lc-(p.base or lc)) or nil
    if sp and sp>=0 and sp<=1 then
      local pos=c.position
      local x,z=pos and tonumber(pos.x),pos and tonumber(pos.z)
      frame.cars[id]={sp=sp,x=x,z=z,k=k,name=r.info.label,pit=inPit,speed=c.speedKmh or 0}
      if x and z and not inPit and (c.speedKmh or 0)>35 then
        local idx=math.min(119,math.floor(sp*120))
        PRO.path[idx]={x=x,z=z,sp=sp}
      end
    end
    if S.now>=PRO.nextPos then
      local h=PRO.hist[id] or {} PRO.hist[id]=h
      h[#h+1]={t=S.now,pos=k,lap=math.floor(raceProgress(cs))}
      if #h>180 then table.remove(h,1) end
    end
  end
  if S.now>=PRO.nextPos then PRO.nextPos=S.now+5 end
  -- Solo intercambios adyacentes, ambos rodando, sin pits, sin neutralización
  -- y confirmados durante 0,7 s; no confundir abandonos/entrada de nuevos coches.
  if green and #PRO.order==#newOrder then
    for k=1,#newOrder-1 do
      local ai,bi=newOrder[k],newOrder[k+1]
      if PRO.order[k]==bi and PRO.order[k+1]==ai then
        local a,b=byId[ai],byId[bi]
        local d=math.abs(raceProgress(a.cs)-raceProgress(b.cs))
        -- La vuelta de formación no cuenta: raceProgress es relativo a la salida KCR.
        -- No guardar ni confirmar intercambios surgidos durante la primera vuelta.
        if raceProgress(a.cs)>=1 and raceProgress(b.cs)>=1
           and not PRO.inPit(a) and not PRO.inPit(b) and (a.car.speedKmh or 0)>25 and (b.car.speedKmh or 0)>25
           and d<.015 and len>0 and d*len<100 then
          PRO.pending[ai..'|'..bi]={a=ai,b=bi,at=S.now}
        end
      end
    end
    local idx={} for k,id in ipairs(newOrder) do idx[id]=k end
    for key,p in pairs(PRO.pending) do
      local a,b=byId[p.a],byId[p.b]
      if not a or not b or idx[p.a]+1~=idx[p.b] or raceProgress(a.cs)<1 or raceProgress(b.cs)<1 or PRO.inPit(a) or PRO.inPit(b) then PRO.pending[key]=nil
      elseif S.now-p.at>=.7 then
        PRO.emit('ADELANTAMIENTO',a,b,'P'..idx[p.a]..'  ▲')
        PRO.pending[key]=nil
      end
    end
  else PRO.pending={} end
  PRO.order=newOrder
  if race then
    for i,ev in pairs(S.track and S.track.incidents or {}) do
      local r
      for _,v in ipairs(rows) do if v.i==i then r=v break end end
      if r and PRO.incidents[i]~=ev.who then
        PRO.incidents[i]=ev.who or rowWho(r)
        PRO.emit('INCIDENTE',r,nil,ev.exact and 'CAUSA CSP' or 'POSIBLE COCHE PARADO')
      end
    end
    for i in pairs(PRO.incidents) do if not (S.track and S.track.incidents and S.track.incidents[i]) then PRO.incidents[i]=nil end end
    PRO.frames[#PRO.frames+1]=frame
    while #PRO.frames>70 do table.remove(PRO.frames,1) end
    if PRO.capture then
      PRO.capture.frames[#PRO.capture.frames+1]=frame
      if S.now>=PRO.capture.finish then PRO.lastEvent=PRO.capture PRO.capture=nil end
    end
  else PRO.capture=nil PRO.frames={} end
end
function PRO.captureOfficial(r)
  if not r or not r.best or not r.cs then return end
  local cs=r.cs local seen=cs.lastTiming
  if not seen or cs.reference==seen or math.abs(seen.ms-r.best)>100 then return end
  if cs.reference and cs.reference.ms<=seen.ms then return end
  local profile=seen.profile
  if profile then
    local count,prior=0,nil local bad=false
    for i=0,N-1 do
      local m=profile[i]
      if type(m)=='number' and m>=0 and m<=seen.ms then
        if prior and m+250<prior then bad=true break end
        prior=m count=count+1
      end
    end
    if not bad and count>=N*.72 then profile[0]=0 profile[N]=seen.ms else profile=nil end
  end
  cs.reference={ms=seen.ms,profile=profile,s=seen.s,source=seen}
end
function PRO.bestProfile(r)
  if not r then return nil end
  PRO.captureOfficial(r)
  local p=r.cs.reference and r.cs.reference.profile
  if p and p[N] and r.best and math.abs(p[N]-r.best)<100 then return p end
  p=r.cs.bestProf
  if p and p[N] and r.best and math.abs(p[N]-r.best)<100 then return p end
end
function PRO.referenceSplits(leader)
  local n=#(S.secStart or {})
  if not leader or not leader.best or n<2 then return nil end
  local cs=leader.cs
  PRO.captureOfficial(leader)
  local p=PRO.bestProfile(leader)
  local ref=cs.reference
  if ref and math.abs(ref.ms-leader.best)<100 then
    local copy={} local acc=0
    for k=1,n do
      local v=ref.s and ref.s[k]
      if type(v)=='number' and v>0 then copy[k]=v acc=acc+v end
    end
    if #copy==n and math.abs(acc-leader.best)<100 then return copy,'POLE' end
  end
  if cs.last and cs.last.lapMs and math.abs(cs.last.lapMs-leader.best)<100 and cs.last.s then return cs.last.s,'POLE' end
  if p then
    local splits={} local previous=0
    for k=1,n do
      local stop=k==n and leader.best or PRO.profileAt(p,S.secStart[k+1])
      if not stop or stop<=previous then return nil end
      splits[k]=stop-previous previous=stop
    end
    return splits,'POLE'
  end
end
-- Parciales acumulados, incluso si una vuelta de pole no tiene perfil completo.
-- No comparar un S1 aislado con la suma S1+S2 ni llamar "pole" al ideal absoluto.
function PRO.splitDelta(r,leader)
  local own=r.cs.cur and r.cs.cur.s
  if not own then return nil,nil,0 end
  local ref,src=PRO.referenceSplits(leader)
  if not ref then ref=S.bestSec or {} src='ABS' end
  local a,b,done=0,0,0
  local n=#(S.secStart or {})
  for k=1,n do
    local v,w=own[k],ref[k]
    if type(v)~='number' or v<=0 or type(w)~='number' or w<=0 then break end
    a=a+v b=b+w done=k
  end
  if done>0 then return a-b,src,done end
  return nil,nil,0
end
function PRO.predict(r,leader)
  local cs=r.cs
  if cs.cur.pit or cs.secPit or PRO.inPit(r) or field(r.car,'isLapValid')==false then return nil end
  local sp=tonumber(r.car.splinePosition)
  if not sp or sp<.04 or sp>.995 then return nil end
  local now=lapMs(cs,r.car)
  local ref=PRO.bestProfile(leader)
  if ref then
    local at=PRO.profileAt(ref,sp)
    if at then return now+ref[N]-at,now-at,'POLE' end
  end
  ref=cs.bestProf
  local at=PRO.profileAt(ref,sp)
  if at and ref[N] then
    local prediction=now+ref[N]-at
    return prediction,leader and leader.best and prediction-leader.best or nil,'PB' end
end
-- En qualy no se pincha una vuelta anulada, de salida de boxes o un coche parado.
function PRO.qualyActive(r)
  local c,cs=r.car,r.cs
  return not PRO.inPit(r) and (c.speedKmh or 0)>25 and field(c,'isLapValid')~=false
    and cs.cur and not cs.cur.pit and not cs.secPit and lapMs(cs,c)>0
end
-- Primer piloto de una tanda que cruza meta para empezar una vuelta lanzada.
-- No confundir la vuelta de salida, un coche de boxes o el AUTO habilitado
-- cuando ya hay pilotos a mitad de una vuelta. El corte es inmediato.
function PRO.firstFlying(D,rows)
  local active,first,firstMs=0,nil,nil
  local connected={}
  for _,r in ipairs(rows) do
    connected[rowWho(r)]=r
    if PRO.qualyActive(r) then
      active=active+1
      local ms=lapMs(r.cs,r.car)
      local sp=tonumber(r.car.splinePosition)
      if sp and sp>=0 and sp<.10 and ms>0 and ms<=3000 then
        -- A igual frame, la vuelta con más milisegundos empezó antes.
        if not first or ms>firstMs then first=r firstMs=ms end
      end
    end
  end
  if active==0 then
    D.noFlyingSince=D.noFlyingSince or S.now
    if S.now-D.noFlyingSince>=1 then D.flyingWave=false end
  else D.noFlyingSince=nil end
  if not D.flyingWave and active>0 then
    D.flyingWave=true
    if first then D.launch={id=rowWho(first),untilT=S.now+4,announced=false} end
  end
  if D.launch then
    local r=connected[D.launch.id]
    if r and PRO.qualyActive(r) and S.now<D.launch.untilT then return r end
    D.launch=nil
  end
end
function PRO.qualyEstimate(r,leader)
  local t,d,ref=PRO.predict(r,leader)
  if validTime(t) then return t,ref end
  -- Sin perfil completo, solo estimar con parciales medidos y referencias propias
  -- de todos los sectores restantes. No extrapolar un sector rápido a toda la vuelta.
  local cs=r.cs local n=#(S.secStart or {})
  local acc,done=0,0
  for k=1,n do
    local ms=cs.cur.s and cs.cur.s[k]
    if type(ms)=='number' and ms>0 then acc=acc+ms done=done+1
    elseif cs.pb and type(cs.pb[k])=='number' and cs.pb[k]>0 then acc=acc+cs.pb[k]
    else return nil end
  end
  if done>0 and validTime(acc) and acc>=lapMs(cs,r.car) then return acc,'SECTORES' end
end
-- Referencia S1: el parcial de la mejor vuelta provisional si se ha observado
-- su perfil de principio a fin; si no, el mejor S1 medido DE LA SESIÓN.
function PRO.firstSectorDelta(r,leader)
  local s1=r.cs.cur and r.cs.cur.s and r.cs.cur.s[1]
  if type(s1)~='number' or s1<=0 then return nil,nil,false end
  local reference,source
  local splits,src=PRO.referenceSplits(leader)
  if splits and type(splits[1])=='number' then reference=splits[1] source=src end
  if not reference and S.bestSec and type(S.bestSec[1])=='number' then reference=S.bestSec[1] source='ABS' end
  return reference and s1-reference or nil,source,true
end
function PRO.qualyCandidate(r,leader)
  if not PRO.qualyActive(r) then return nil end
  local t,ref=PRO.qualyEstimate(r,leader)
  local delta=t and leader and leader.best and t-leader.best or nil
  local s1,src,finished=PRO.firstSectorDelta(r,leader)
  local split,splitRef,completed=PRO.splitDelta(r,leader)
  local sp=tonumber(r.car.splinePosition) or 0
  local c={row=r,pred=t,ref=ref,delta=delta,s1=s1,s1ref=src,confirmed=finished,sp=sp,
    split=split,splitRef=splitRef,completed=completed}
  local measure=delta or split
  -- El delta vivo prevalece; sin él, S1+S2 acumulados siguen siendo comparables.
  -- Un candidato cerca de meta tiene prioridad adicional para no perder la pole.
  local bonus=completed*90
  if finished and measure and measure<=750 then
    c.tier=1 c.score=measure-bonus
  elseif not finished and delta and delta<=150 then c.tier=2 c.score=delta
  elseif finished and measure then c.tier=3 c.score=measure-bonus
  elseif delta then c.tier=4 c.score=delta
  elseif t then c.tier=5 c.score=t
  elseif finished then c.tier=6 c.score=r.best or (r.cs.cur.s[1] or math.huge)
  else c.tier=7 c.score=r.best or math.huge end
  return c
end
function PRO.qualyTarget(rows,focusIdx)
  local pick,current
  local function better(c,b)
    if not b or c.tier<b.tier then return true end
    if c.tier>b.tier then return false end
    if c.score~=b.score then return c.score<b.score end
    if c.completed~=b.completed then return c.completed>b.completed end
    if c.s1 and b.s1 and c.s1~=b.s1 then return c.s1<b.s1 end
    return c.sp>b.sp
  end
  for _,r in ipairs(rows) do
    local c=PRO.qualyCandidate(r,rows[1])
    if c then
      if r.i==focusIdx then current=c end
      if better(c,pick) then pick=c end
    end
  end
  -- Evitar cambios por ruido de cronómetro, pero no perder una candidatura clara
  -- ni la llegada a meta del piloto que viene más rápido en el último parcial.
  if pick and current and current.tier==pick.tier and current.score<=pick.score+65 then return current end
  if pick and current and pick.tier==1 and (current.tier>1 or
      current.score-pick.score>=180 or pick.completed>current.completed and (pick.delta or pick.split or math.huge)<0) then pick.urgent=true end
  return pick
end
-- El mejor tiempo oficial confirmado por el juego no depende de la proyección.
-- Avisar y enfocar si el nuevo líder cruza meta, aun sin perfil de referencia.
function PRO.newBestShot(D,rows)
  local r=rows[1]
  if not D.bestInitialized then D.bestInitialized=true D.bestObserved=r and r.best or nil
  elseif r and r.best and (not D.bestObserved or r.best<D.bestObserved-0.5) then
    D.bestObserved=r.best D.bestShot={id=rowWho(r),ms=r.best,untilT=S.now+5,announced=false}
  end
  if D.bestShot then
    if S.now>=D.bestShot.untilT then D.bestShot=nil return nil end
    for _,v in ipairs(rows) do
      if rowWho(v)==D.bestShot.id and PRO.trackAutoCar(v) then return v end
    end
  end
end
function PRO.toggleReplay()
  if PRO.replay then PRO.replay=nil return end
  if PRO.lastEvent and #PRO.lastEvent.frames>1 then PRO.replay={clip=PRO.lastEvent,start=S.now} end
end
function PRO.drawEvent(W,H,u)
  if not PRO.eventsOn then return end
  local e=PRO.events[#PRO.events]
  if not e then return end
  local age=S.now-e.t
  if age>6 or age<0 then return end
  if TV.fast and S.now-TV.fast.t<6 then return end
  local x,y,w=W/2-244*u,222*u,488*u
  local offset=(1-math.min(1,age*4,(6-age)*4))*18*u
  y=y-offset
  local accent=e.kind=='INCIDENTE' and COL.yellow() or gold
  box(x,y,w,70*u,night) box(x,y,w,3*u,accent)
  drawText(e.kind,14*u,x+10*u,y+7*u,accent)
  drawTextRight(e.extra,12*u,x+w-10*u,y+8*u,COL.white())
  fit(e.a..(e.b~='' and '  >  '..e.b or ''),20*u,x+10*u,y+31*u,w-20*u,COL.white())
end
function PRO.drawBattleInfo(rows,W,H,u,len)
  if not PRO.statsOn then return end
  local p=TV.primaryPair
  if not p then return end
  local a,b=p.front,p.back
  local x,y,w=W-395*u,H-320*u,371*u
  box(x,y,w,88*u,night) box(x,y,w,3*u,gold)
  drawText('KCR  /  LUCHA POR P'..tostring(a.pos>0 and a.pos or '—'),13*u,x+9*u,y+7*u,gold)
  drawTextRight(string.format('%.3f s',p.sec),18*u,x+w-9*u,y+5*u,COL.white())
  fit(a.info.label..'  /  '..b.info.label,17*u,x+9*u,y+29*u,w-18*u,COL.white())
  local metres=math.abs(raceProgress(a.cs)-raceProgress(b.cs))*len
  local speed=(b.car.speedKmh or 0)-(a.car.speedKmh or 0)
  local pa,pb=a.car.previousLapTimeMs,b.car.previousLapTimeMs
  local info=validTime(pa) and validTime(pb) and string.format('%.0f m  /  Δ ÚLTIMA VUELTA %+.3f s',metres,(pb-pa)/1000)
    or string.format('%.0f m  /  Δ VELOCIDAD %+.0f km/h',metres,speed)
  drawText(info,13*u,x+9*u,y+54*u,COL.dim())
end
function PRO.drawPit(r,x,y,w,u)
  if not PRO.statsOn then return end
  local p=PRO.pits[rowWho(r)]
  if not p then return end
  box(x,y,w,31*u,night) box(x,y,3*u,31*u,gold)
  local age=p.age and (p.age..' V') or '—'
  local left='GOMAS '..age..'   /   BOXES '..p.count
  drawText(left,13*u,x+9*u,y+8*u,gold)
  local right=p.enter and string.format('EN BOXES %.1f s',S.now-p.enter) or p.lastTime and string.format('ÚLTIMO PIT %.1f s',p.lastTime) or ''
  if p.loss and not p.enter then right=right..string.format('   /   PÉRDIDA ~%+.1f s',p.loss) end
  drawTextRight(right,13*u,x+w-9*u,y+8*u,COL.white())
end
function PRO.drawPrediction(r,leader,W,H,u,kind)
  if not PRO.statsOn then return end
  local t,d,ref=PRO.predict(r,leader)
  if not t and PRO.qualyActive(r) then
    t,ref=PRO.qualyEstimate(r,leader)
    if t and leader and leader.best then d=t-leader.best end
  end
  local x,y,w=W/2-395*u,H-257*u,790*u
  box(x,y,w,31*u,night) box(x,y,3*u,31*u,gold)
  local split,source,n=PRO.splitDelta(r,leader)
  if split then
    drawText((n==1 and 'S1 ' or 'S1–S'..n..' ')..(source or '')..'  '..fmtDelta(split),14*u,x+9*u,y+7*u,split<0 and COL.purple() or gold)
  else drawText('VUELTA PROYECTADA  /  '..(ref or 'SIN REFERENCIA'),13*u,x+9*u,y+8*u,gold) end
  if t then drawTextCenter('~ '..fmtLap(t),18*u,W/2,y+5*u,COL.white()) end
  if d then drawTextRight((kind=='practice' and 'Δ MEJOR  ' or 'Δ POLE  ')..fmtDelta(d),15*u,x+w-9*u,y+7*u,d<0 and COL.purple() or COL.white()) end
end
function PRO.drawHistory(row,rows,W,H,u)
  if not PRO.graph then return end
  local h=PRO.hist[rowWho(row)] or {}
  local x,y,w,hh=W-395*u,282*u,371*u,180*u
  box(x,y,w,hh,night) box(x,y,w,3*u,gold)
  drawText('EVOLUCIÓN  /  '..row.info.label,15*u,x+10*u,y+8*u,gold)
  if #h<2 then drawText('RECOPILANDO POSICIONES…',14*u,x+12*u,y+57*u,COL.dim()) return end
  local x1,x2=x+30*u,x+w-14*u local y1,y2=y+39*u,y+hh-28*u
  local max=math.max(2,#rows)
  for _,v in ipairs(h) do max=math.max(max,v.pos) end
  local function qp(v) return y1+(v.pos-1)/(max-1)*(y2-y1) end
  local ta,tb=h[1].t,h[#h].t
  local function qt(v) return x1+(v.t-ta)/math.max(1,tb-ta)*(x2-x1) end
  ui.drawLine(vec2(x1,y1),vec2(x2,y1),COL.dim(),1)
  ui.drawLine(vec2(x1,y2),vec2(x2,y2),COL.dim(),1)
  drawText('P1',11*u,x+4*u,y1-5*u,COL.dim())
  drawText('P'..max,11*u,x+4*u,y2-5*u,COL.dim())
  for i=2,#h do ui.drawLine(vec2(qt(h[i-1]),qp(h[i-1])),vec2(qt(h[i]),qp(h[i-1])),gold,2*u) ui.drawLine(vec2(qt(h[i]),qp(h[i-1])),vec2(qt(h[i]),qp(h[i])),gold,2*u) end
  drawText('P'..h[1].pos..' → P'..h[#h].pos,13*u,x+10*u,y+hh-20*u,COL.white())
  drawTextRight('ÚLTIMOS '..math.floor(tb-ta)..' s',11*u,x+w-10*u,y+hh-18*u,COL.dim())
end
function PRO.drawReplay(W,H,u)
  local r=PRO.replay
  if not r then return end
  local frames=r.clip.frames local start=frames[1].t local duration=frames[#frames].t-start
  local age=S.now-r.start
  if age>duration+1 then PRO.replay=nil return end
  local x,y,w,h=W/2-342*u,274*u,684*u,248*u
  box(x,y,w,h,night) box(x,y,w,4*u,gold)
  local e=r.clip.event
  drawText('KCR  /  REPETICIÓN TÁCTICA',18*u,x+12*u,y+10*u,gold)
  drawTextRight(e.kind,15*u,x+w-12*u,y+12*u,COL.white())
  fit(e.a..(e.b~='' and '  /  '..e.b or ''),18*u,x+12*u,y+38*u,w-24*u,COL.white())
  local t=start+math.max(0,math.min(duration,age-.5))
  local f=frames[1]
  for _,v in ipairs(frames) do if v.t<=t then f=v else break end end
  local bx,by,bw=x+18*u,y+75*u,w-36*u
  local m=S.map
  if m then
    local mw,mh=255*u,126*u local scale=math.min(mw/m.w,mh/m.h)
    local ox=bx+(mw-m.w*scale)/2 local oy=by+(mh-m.h*scale)/2
    pcall(ui.drawImage,m.img,vec2(ox,oy),vec2(ox+m.w*scale,oy+m.h*scale),rgbm(1,1,1,.75))
    for id,v in pairs(f.cars) do
      if v.x and v.z then
        local c=id==e.ai and gold or id==e.bi and COL.pit() or COL.dim()
        ui.drawCircleFilled(vec2(ox+(v.x+m.xo)/m.scale*scale,oy+(v.z+m.zo)/m.scale*scale),(id==e.ai or id==e.bi) and 5*u or 2*u,c,12)
      end
    end
  end
  for lane=1,2 do
    local id=lane==1 and e.ai or e.bi
    local v=id and f.cars[id]
    local yy=by+20*u+(lane-1)*49*u
    local sx=m and bx+270*u or bx
    local sw=m and bw-270*u or bw
    box(sx,yy,sw,24*u,slate)
    if v then
      local xx=sx+v.sp*(sw-10*u)
      box(xx,yy+3*u,10*u,18*u,lane==1 and gold or COL.pit())
      drawText('P'..v.k..' '..v.name..'  /  '..math.floor(v.speed)..' km/h',13*u,sx,yy-18*u,COL.white())
    end
  end
  box(bx,y+h-20*u,bw,5*u,slate) box(bx,y+h-20*u,bw*math.max(0,math.min(1,(t-start)/math.max(.01,duration))),5*u,gold)
  drawText('DATOS REGISTRADOS  ·  EL JUEGO SIGUE EN DIRECTO',11*u,bx,y+h-42*u,COL.dim())
  if age<.5 or age>duration+.5 then
    local p=age<.5 and 1-age/.5 or (age-duration-.5)/.5
    local cover=w*math.min(1,math.max(0,p))
    box(x,y,cover,h,gold)
    if p>.7 then drawTextCenter('KCR  /  TV',38*u,x+w/2,y+h/2-25*u,night) end
  end
end
function PRO.directorPanel(rows,focus,W,H,u)
  if not PRO.panel then return end
  local x,y,w=W-380*u,PRO.graph and 475*u or 278*u,356*u
  local buttons={
    {TV.auto and 'AUTO ON' or 'AUTO OFF',function() PRO.toggleAuto() end},
    {'FIJAR PILOTO',function() TV.auto=false TV.target=nil end},
    {'PILOTO ANT.',function() PRO.step(rows,focus,-1) end},
    {'PILOTO SIG.',function() PRO.step(rows,focus,1) end},
    {'CÁMARA TV',tvCamera},
    {PIP.enabled and 'BATALLA ON' or 'BATALLA OFF',function() PRO.togglePip() end},
    {PRO.eco and 'ECO ON' or 'ECO AUTO',function() PRO.eco=not PRO.eco releasePip() end},
    {PRO.eventsOn and 'AVISOS ON' or 'AVISOS OFF',function() PRO.eventsOn=not PRO.eventsOn end},
    {PRO.graph and 'GRÁFICO ON' or 'GRÁFICO OFF',function() PRO.graph=not PRO.graph end},
    {PRO.statsOn and 'DATOS ON' or 'DATOS OFF',function() PRO.statsOn=not PRO.statsOn end},
    {PRO.class or 'TODAS CLASES',PRO.cycleClass},
    {'REPETICIÓN  (R)',PRO.toggleReplay},
    {TV.compact and 'TEL. BÁSICA [M]' or 'TEL. COMPLETA [M]',function() TV.toggleTelemetry() end},
  }
  box(x,y,w,36*u+7*35*u+22*u,night) box(x,y,w,3*u,gold)
  drawText('KCR  /  REALIZADOR  [K]',17*u,x+10*u,y+8*u,gold)
  local mouse=try(ui.mousePos)
  for i,b in ipairs(buttons) do
    local xx=x+8*u+((i-1)%2)*171*u local yy=y+37*u+math.floor((i-1)/2)*35*u
    local hover=mouse and mouse.x>=xx and mouse.x<=xx+166*u and mouse.y>=yy and mouse.y<=yy+30*u
    box(xx,yy,166*u,30*u,hover and rgbm(.22,.19,.10,1) or slate)
    drawTextCenter(b[1],12*u,xx+83*u,yy+7*u,hover and gold or COL.white())
    if hover and ui.mouseClicked(0) then b[2]() end
  end
  drawText(TV.clockStatus or 'SIN RELOJ KCR',11*u,x+10*u,y+(36+7*35+4)*u,COL.dim())
end
function TV.toggleTelemetry()
  TV.compact=not TV.compact
  TV.full=true
end
function PRO.step(rows,focus,d)
  TV.auto=false
  if #rows==0 then return end
  local k=1 for i,r in ipairs(rows) do if r.i==focus then k=i break end end
  focusCarIndex(rows[(k-1+d)%#rows+1].i)
end
function PRO.toggleAuto()
  TV.auto=not TV.auto
  if TV.auto then tvCamera() TV.next=S.now end
  TV.director=nil TV.target=nil
  TV.hint=TV.auto and 'TV AUTO  /  BATALLAS + INCIDENTES' or 'TV MANUAL'
  TV.untilT=S.now+2
end
function PRO.togglePip()
  PIP.enabled=not PIP.enabled PIP.selected={}
  if not PIP.enabled then PIP.pair=nil releasePip() end
end

-- Feed de sanciones del monitor KCR (solo lectura) y offtracks AC en libres/qualy.
PRO.penaltyReset=function()
  PRO.penaltyQueue={} PRO.penaltySeen={} PRO.penaltyState={}
  PRO.penaltyActive=nil PRO.penaltyPoll=0 PRO.penaltySession=nil PRO.penaltySource=nil
  PRO.cutStates={}
end
PRO.penaltyReset()
function PRO.penaltyAdd(e)
  if not e or not e.name or e.name=='' or PRO.penaltySeen[e.id] then return end
  PRO.penaltySeen[e.id]=S.now
  local q=PRO.penaltyQueue
  -- Si un evento oficial de KCR duplica el offtrack de AC, prevalece KCR.
  local function equivalent(v)
    return v and e.kind=='OFFTRACK' and v.kind==e.kind and v.name==e.name and S.now-v.at<3 and e.source~=v.source
  end
  if equivalent(PRO.penaltyActive) then
    if e.source=='KCR' then
      e.at=PRO.penaltyActive.at e.untilT=PRO.penaltyActive.untilT PRO.penaltyActive=e
    end
    return
  end
  for i,v in ipairs(q) do
    if equivalent(v) then if e.source=='KCR' then q[i]=e end return end
  end
  e.at=S.now
  q[#q+1]=e
  while #q>24 do table.remove(q,1) end
end
function PRO.penaltyRead(kind)
  if S.now<(PRO.penaltyPoll or 0) then return end
  PRO.penaltyPoll=S.now+.2
  local files={'apps/lua/KCRTV/kcr_penalties.txt','kcr_penalties.txt'}
  pcall(function() table.insert(files,1,ac.getFolder(ac.FolderID.Root)..'/apps/lua/KCRTV/kcr_penalties.txt') end)
  pcall(function() table.insert(files,1,ac.getFolder(ac.FolderID.ScriptOrigin)..'/kcr_penalties.txt') end)
  local expected=kind=='race' and 'Race' or kind=='qualy' and 'Qualifying' or 'Practice'
  local now=wallNow()
  if not now then return end
  local sources={}
  local relayText=relayNow() and field(TV.monitorRelay,'penalties')
  if type(relayText)=='string' and relayText~='' then sources[#sources+1]=relayText end
  for _,p in ipairs(files) do local raw=readFile(p) if raw then sources[#sources+1]=raw end end
  for _,txt in ipairs(sources) do
    if txt and #txt<64000 then
      local stamp,session,serial=txt:match('^(%d+)\t([^\t\r\n]+)\t(%d+)')
      if stamp and session==expected and math.abs(now-tonumber(stamp)/1000)<3 then
        PRO.penaltySource='KCR'
        for line in txt:gmatch('[^\r\n]+') do
          local id,t,seq,cat,name,label,reason,lap=line:match('^([^\t]+)\t(%d+)\t(%d+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]*)\t(%d+)$')
          if id and seq==serial and math.abs(now-tonumber(t)/1000)<12 and ((kind=='race' and (cat=='SANCIÓN' or cat=='CUT' or cat=='INCIDENCIA' or cat=='REVISIÓN' or cat=='AVISO')) or (kind~='race' and cat=='OFFTRACK')) then
            local e={id='kcr:'..id,kind=cat,name=name,label=label,reason=reason,lap=tonumber(lap),source='KCR'}
            if kind=='race' then PRO.raceOfficial(e) else PRO.penaltyAdd(e) end
          end
        end
        return
      end
    end
  end
  PRO.penaltySource=nil
end
function PRO.penaltySample(rows,sim,kind)
  if field(sim,'isReplayActive') then return end
  PRO.penaltyRead(kind)
  if kind=='race' then return end -- Solo CUT oficiales KCR, no cada cut local de AC.
  for _,r in ipairs(rows) do
    local c=r.car local id=rowWho(r)
    local lc=tonumber(field(c,'lapCount')) or 0
    local cuts=tonumber(field(c,'lapCutsCount'))
    local wheels=tonumber(field(c,'wheelsOutside'))
    local out=wheels and wheels>=4 or false
    local pit=PRO.inPit(r)
    local state=PRO.cutStates[id]
    if state then
      local increased=cuts and state.cuts and lc==state.lap and cuts>state.cuts
      local off=not pit and not state.pit and (increased or out and not state.out) and (c.speedKmh or 0)>5
      if off and S.now-(state.last or -100)>2 then
        state.last=S.now
        PRO.penaltyAdd({id='ac:'..id..':'..tostring(S.now),kind='OFFTRACK',name=r.info.name,label='LÍMITES DE PISTA',reason='Detectado por Assetto Corsa',lap=lc+1,source='AC'})
      end
    else state={} PRO.cutStates[id]=state end
    state.cuts=cuts state.out=out state.lap=lc state.pit=pit
  end
end
function PRO.drawPenalty(W,H,u,kind)
  if not PRO.eventsOn then return false end
  local e=PRO.penaltyActive
  if e and S.now>=e.untilT then PRO.penaltyActive=nil e=nil end
  if not e then
    while #PRO.penaltyQueue>0 do
      local v=table.remove(PRO.penaltyQueue,1)
      if S.now-v.at<18 then e=v break end
    end
    if e then e.untilT=S.now+5 PRO.penaltyActive=e end
  end
  if not e then return false end
  local x,y,w=W/2-260*u,222*u,520*u
  local accent=e.kind=='OFFTRACK' and rgbm(1,.6,.08,1) or rgbm(1,.25,.16,1)
  box(x,y,w,88*u,night) box(x,y,w,4*u,accent)
  drawText('DIRECCIÓN DE CARRERA  /  '..e.kind,14*u,x+10*u,y+8*u,accent)
  drawTextRight(e.source..(e.lap and e.lap>0 and ('  V'..e.lap) or ''),12*u,x+w-10*u,y+9*u,COL.dim())
  fit(e.name,22*u,x+10*u,y+30*u,w-20*u,COL.white())
  fit(e.label..(e.reason and e.reason~='' and '  /  '..e.reason or ''),15*u,x+10*u,y+59*u,w-20*u,accent)
  if #PRO.penaltyQueue>0 then drawTextRight('+'..#PRO.penaltyQueue..' AVISOS',10*u,x+w-10*u,y+90*u,COL.dim()) end
  return true
end

-- One central race announcement every five seconds, independent of other HUD data.
-- Sports priorities: Stop & Go / DQ > DT > time sanctions > incidents/reviews > warnings > normal events > official CUT.
function PRO.noticeSeverity(e)
  if e.noticeClass=='record' then return 20 end
  if e.noticeClass=='event' then
    if e.kind=='INCIDENTE' then return 50 end
    return 20
  end
  local t=tostring(e.label or ''):upper()
  if e.kind=='CUT' or t:find('CUT',1,true) or t:find('VUELTA INVALIDADA',1,true) then return 10 end
  if e.kind=='SANCIÓN' then
    if t:find('STOP',1,true) or t:find('DESCALIFIC',1,true) or t:find('BANDERA NEGRA',1,true) or t:find('DQ',1,true) then return 100 end
    if t:find('DRIVE',1,true) or t:find('DT',1,true) then return 90 end
    local sec=tonumber(t:match('%+%s*(%d+)'))
    if sec then return 65+math.min(24,sec) end
    return 60
  end
  if e.kind=='INCIDENCIA' then return 50 end
  if e.kind=='REVISIÓN' then return 45 end
  if e.kind=='AVISO' then return 30 end
  return 20
end
function PRO.noticeRank(e,rows)
  local function norm(n) return tostring(n or ''):lower():gsub('^%s+',''):gsub('%s+$','') end
  local name=norm(e.name or e.a)
  local other=norm(e.b)
  local found=nil
  for k,r in ipairs(rows or {}) do
    local d=norm(r.info and r.info.name)
    local acname=norm(try(ac.getDriverName,r.i))
    if (e.ai and rowWho(r)==e.ai) or (e.bi and rowWho(r)==e.bi) or
        (name~='' and (name==d or name==acname)) or (other~='' and (other==d or other==acname)) then
      found=math.min(found or k,k)
    end
  end
  return found or e.rank or 10000
end
function PRO.noticeAdd(e)
  if not PRO.eventsOn then return end
  PRO.noticeSerial=(PRO.noticeSerial or 0)+1
  e.order=PRO.noticeSerial e.at=S.now
  e.severity=PRO.noticeSeverity(e)
  local q=PRO.noticeQueue
  q[#q+1]=e
  if #q>128 then
    -- Keep severe notices if the queue fills, rather than deleting the oldest major sanction.
    local worst=1
    for i=2,#q do
      if q[i].severity<q[worst].severity or (q[i].severity==q[worst].severity and q[i].order>q[worst].order) then worst=i end
    end
    table.remove(q,worst)
  end
end
function PRO.raceOfficial(e)
  if not e or not e.id or PRO.penaltySeen[e.id] then return end
  PRO.penaltySeen[e.id]=S.now
  e.noticeClass='official'
  PRO.noticeAdd(e)
end
function PRO.noticeFast(f)
  if not f then return end
  local key=tostring(f.who)..':'..tostring(f.ms)..':'..tostring(f.t)
  if key==PRO.fastNoticeKey then return end
  PRO.fastNoticeKey=key
  PRO.noticeAdd({noticeClass='record',kind='VUELTA RÁPIDA DE CARRERA',a=f.name,ai=f.who,num=f.num,ms=f.ms})
end
function PRO.nextNotice(rows)
  if not PRO.eventsOn then PRO.noticeActive=nil PRO.noticeQueue={} return nil end
  local active=PRO.noticeActive
  if active and S.now<active.untilT then return active end
  PRO.noticeActive=nil
  local q=PRO.noticeQueue
  if #q==0 then return nil end
  -- Small initial collection window: simultaneous monitor/game notices compete by severity.
  if not active and S.now-q[1].at<.25 then return nil end
  local best=1
  for i=2,#q do
    local a,b=q[i],q[best]
    local ar,br=PRO.noticeRank(a,rows),PRO.noticeRank(b,rows)
    if a.severity>b.severity or (a.severity==b.severity and (ar<br or (ar==br and a.order<b.order))) then best=i end
  end
  local e=table.remove(q,best)
  e.started=S.now e.untilT=S.now+5
  PRO.noticeActive=e
  return e
end
function PRO.drawRaceNotice(rows,W,H,u)
  local e=PRO.nextNotice(rows)
  if not e then return false end
  local x,y,w=W/2-260*u,222*u,520*u
  if e.noticeClass=='official' then
    local accent=(e.kind=='SANCIÓN') and rgbm(1,.25,.16,1) or rgbm(1,.6,.08,1)
    box(x,y,w,88*u,night) box(x,y,w,4*u,accent)
    drawText('DIRECCIÓN DE CARRERA  /  '..e.kind,14*u,x+10*u,y+8*u,accent)
    local rank=PRO.noticeRank(e,rows)
    drawTextRight((rank<10000 and 'P'..rank..'  /  ' or '')..(e.source or 'KCR')..(e.lap and e.lap>0 and (' V'..e.lap) or ''),12*u,x+w-10*u,y+9*u,COL.dim())
    fit(e.name,22*u,x+10*u,y+30*u,w-20*u,COL.white())
    fit((e.label or '')..(e.reason and e.reason~='' and '  /  '..e.reason or ''),15*u,x+10*u,y+59*u,w-20*u,accent)
  elseif e.noticeClass=='record' then
    local violet=rgbm(.48,.08,.77,1)
    box(x,y,w,70*u,night) box(x,y,w,3*u,violet)
    drawText(e.kind,14*u,x+10*u,y+7*u,COL.purple())
    fit('#'..tostring(e.num or '—')..'   '..tostring(e.a or '—'),21*u,x+12*u,y+31*u,w-150*u,COL.white())
    drawTextRight(fmtLap(e.ms),24*u,x+w-12*u,y+31*u,COL.purple())
  else
    local accent=e.kind=='INCIDENTE' and COL.yellow() or gold
    box(x,y,w,70*u,night) box(x,y,w,3*u,accent)
    drawText(e.kind,14*u,x+10*u,y+7*u,accent)
    drawTextRight(e.extra or '',12*u,x+w-10*u,y+8*u,COL.white())
    fit((e.a or '—')..(e.b and e.b~='' and '  >  '..e.b or ''),20*u,x+10*u,y+31*u,w-20*u,COL.white())
  end
  if #PRO.noticeQueue>0 then
    drawTextRight('+'..#PRO.noticeQueue..' AVISOS',10*u,x+w-10*u,y+(e.noticeClass=='official' and 90 or 72)*u,COL.dim())
  end
  return true
end

local function drawHud()
  local sim = ac.getSim()
  if not sim or not S.secStart then return end
  local screen = ui.windowSize()
  local W, H = screen.x, screen.y
  local u = math.min(H / 1080,W / 1920)
  local kind, laps, timed, sess = sessionInfo(sim)
  local rows = buildRows(sim, kind)
  if #rows == 0 then
    S.tags={} S.hit={} PIP.pair=nil releasePip()
    drawTrackStatus(u,W)
    if kind=='race' and not field(sim,'isReplayActive') then PRO.penaltyRead(kind) PRO.drawRaceNotice(rows,W,H,u) end
    box(24*u,60*u,410*u,64*u,night) box(24*u,60*u,410*u,3*u,gold)
    drawText('KCR  /  TV',18*u,34*u,69*u,gold)
    drawText('SIN PILOTOS VISIBLES',15*u,34*u,96*u,COL.white())
    return
  end
  local dt=PRO.lastFrame and S.now-PRO.lastFrame or 0
  if dt>0 and dt<1 then
    local rate=1/dt
    PRO.hudRate=PRO.hudRate and PRO.hudRate*.94+rate*.06 or rate
  end
  PRO.lastFrame=S.now
  local trackLen = (sim.trackLengthM and sim.trackLengthM > 0) and sim.trackLengthM or 0
  local focusIdx = sim.focusedCar
  PRO.sample(rows,sim,kind,trackLen)
  PRO.penaltySample(rows,sim,kind)
  local displayRows=PRO.classRows(rows)
  if TV.auto and not field(sim,'isReplayActive') then
    updateDirector(rows,sim,kind,trackLen,focusIdx)
    focusIdx=sim.focusedCar
  else TV.target=nil TV.director=nil TV.primaryPair=nil end
  PIP.pair=secondaryBattle(rows,sim,kind,trackLen)
  pcall(drawMap,W-235*u,96*u,208*u,152*u,rows,focusIdx,u)
  if S.names then drawNameTags(rows,focusIdx,u,kind,trackLen) end
  drawTrackStatus(u, W)
  if S.now<TV.untilT then local _,_,_,_,bottom=statusLayout(u,W) drawTextCenter(TV.hint,18*u,W/2,bottom+4*u,gold) end
  drawTower(displayRows, kind, sim, laps, timed, sess, u, focusIdx, trackLen)
  drawRecord(displayRows,W,u)
  local pipOK,pipErr=pcall(drawBattlePanel,displayRows,kind,u,H)
  if not pipOK then logOnce('Dibujo batalla: '..tostring(pipErr)) releasePip() end
  handleFocusInput(rows, focusIdx)
  if kind=='race' then
    if not field(sim,'isReplayActive') then PRO.noticeFast(TV.fast) PRO.drawRaceNotice(rows,W,H,u) end
  elseif not PRO.drawPenalty(W,H,u,kind) then PRO.drawEvent(W,H,u) end
  if kind=='race' then PRO.drawBattleInfo(rows,W,H,u,trackLen) end

  if S.toast and S.now - S.toast.t < 2.5 then
    local m = tagMode()
    local msg = 'NOMBRES ' .. (S.toast.on and 'ON' or 'OFF') .. '  (' .. m:upper() .. (m == '2d' and (' / ' .. tostring(S.projKind or 'sin proyeccion')) or '') .. ')'
    local sc = ui.windowSize()
    local size = 20 * u
    local w = textWidth(msg, size) + 24 * u
    local _,_,_,_,bottom=statusLayout(u,sc.x)
    local toastY=bottom+(S.now<TV.untilT and 30 or 8)*u
    ui.drawRectFilled(vec2(sc.x / 2 - w / 2, toastY), vec2(sc.x / 2 + w / 2, toastY + size + 14 * u), rgbm(0, 0, 0, 0.9), 4 * u)
    drawText(msg, size, sc.x / 2 - w / 2 + 12 * u, toastY + 7 * u, COL.white())
  end

  for k,r in ipairs(rows) do
    if r.i==focusIdx then
      if kind=='race' or TV.full then
        if TV.compact then TV.drawCompact(rows,k,W,H,u)
        else
          television(rows,k,kind,trackLen,W,H,u)
          if kind=='race' then PRO.drawPit(r,W/2-395*u,H-257*u,790*u,u) end
        end
      else
        drawTimingPanel(r,rows,u,W,H,k,kind)
        PRO.drawPrediction(r,rows[1],W,H,u,kind)
      end
      PRO.drawHistory(r,rows,W,H,u)
      break
    end
  end
  PRO.drawReplay(W,H,u)
  PRO.directorPanel(rows,focusIdx,W,H,u)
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

local function drawHudNotice()
  if not S.hudNoticeUntil or S.now>=S.hudNoticeUntil then return end
  local c=try(ac.getCar,0)
  local ss=ui.windowSize()
  local u=math.min(ss.x/1920,ss.y/1080)
  local x,y=ss.x/2-250*u,130*u
  box(x,y,500*u,79*u,night) box(x,y,500*u,3*u,gold)
  drawText('KCR TV 3.4.3  /  DIAGNÓSTICO J',16*u,x+10*u,y+8*u,gold)
  drawText('TU SLOT: CAR_'..tostring(c and slotOf(c,0) or '?')..'   /   HUD '..(S.hud and isHudClient() and 'VISIBLE' or (next(CONFIG.hudSlots) and not isHudClient() and 'NO AUTORIZADO' or 'OCULTO')),15*u,x+10*u,y+31*u,COL.white())
  fit('HUD SLOTS: '..slotsText(CONFIG.hudSlots),13*u,x+10*u,y+54*u,480*u,COL.dim())
end

if ac.log then pcall(ac.log,'KCR TV 3.4.3 cargado / J muestra u oculta HUD') end
function script.drawUI(dt)
  local ok, err = pcall(function()
    local k1 = ui.KeyIndex and ui.KeyIndex[CONFIG.keyToggleMode]
    local k2 = ui.KeyIndex and ui.KeyIndex[CONFIG.keyToggleHud]
    if k1 and ui.keyboardButtonPressed(k1, false) then
      S.mode = (S.mode == 'interval') and 'leader' or 'interval'
    end
    if k2 and ui.keyboardButtonPressed(k2, false) then S.manualHudOverride=true; S.hud = not S.hud; TV.auto=false; S.hudNoticeUntil=S.now+7 end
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
        TV.director=nil
        TV.hint=TV.auto and 'TV AUTO  /  BATALLAS + INCIDENTES' or 'TV MANUAL'
        TV.untilT=S.now+2
      end
      if pressed('B') then PIP.enabled=not PIP.enabled PIP.selected={} if not PIP.enabled then PIP.pair=nil releasePip() end end
      if pressed('N') then PIP.neutral=not PIP.neutral releasePip() end
      if pressed('U') then TV.full=not TV.full end
      if pressed(CONFIG.keyTelemetry) then TV.toggleTelemetry() end
      if pressed('K') then PRO.panel=not PRO.panel end
      if pressed('G') then PRO.graph=not PRO.graph end
      if pressed('C') then PRO.cycleClass() end
      if pressed('P') then PRO.eco=not PRO.eco releasePip() end
      if pressed('R') then PRO.toggleReplay() end
      local k3 = keyIndex(CONFIG.keyToggleNames)
      local k4 = keyIndex(CONFIG.keyOwnCar)
      if k3 and ui.keyboardButtonPressed(k3, false) then S.names = not S.names; S.toast = { t = S.now, on = S.names } end
      if k4 and ui.keyboardButtonPressed(k4, false) then goToOwnCar() end
    end
    if CONFIG.debugSlots then pcall(drawSlotDebug) end
    if S.hudNoticeUntil then pcall(drawHudNotice) end
    if not S.hud or not isHudClient() then S.tags = {} PIP.pair=nil releasePip() return end
    if not S.names then S.tags = {} end
    local fontPushed = pcall(ui.pushDWriteFont, 'Segoe UI;Weight=Bold')
    local ok2, err2 = pcall(drawHud)
    if fontPushed then pcall(ui.popDWriteFont) end
    if not ok2 then error(err2, 0) end
  end)
  if not ok then logOnce('drawUI: ' .. tostring(err)) end
end
