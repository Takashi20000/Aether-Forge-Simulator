--!strict
-- Reprodutor central de SFX (ADR-006): no-op seguro enquanto o Id do evento estiver vazio.
-- Aplica pitch aleatório 0.92–1.08 em hit/footstep/pickup, cooldown por evento e teto de vozes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local SfxConfig = require(ReplicatedStorage.Shared.config.SfxConfig)
local Sons = require(script.Parent.Sons)

local SfxPlayer = {}

local canais: { [string]: { Sound } } = {}
local proximo: { [string]: number } = {}
local ultimoDisparo: { [string]: number } = {}
local vozesAtivas: { Sound } = {}

local categoriasPitch: { [string]: boolean } = {}
for _, categoria in ipairs(SfxConfig.CategoriasPitch) do
	categoriasPitch[categoria] = true
end

-- Cria (uma vez) dois canais reutilizáveis para o evento; só roda com Id real.
local function criarCanal(evento: string, def: SfxConfig.EventoSfx): { Sound }
	local lista: { Sound } = {}
	for i = 1, 2 do
		local som = Instance.new("Sound")
		som.Name = "Sfx_" .. evento .. i
		som.SoundId = def.Id
		som.Volume = def.Volume * Sons.volume()
		som.Parent = SoundService
		lista[i] = som
	end
	return lista
end

-- Remove da lista vozes que já terminaram de tocar.
local function limparVozes()
	for i = #vozesAtivas, 1, -1 do
		local som = vozesAtivas[i]
		if not som.IsPlaying then
			table.remove(vozesAtivas, i)
		end
	end
end

-- Retira um som específico da lista de vozes ativas (usado ao reaproveitar canal).
local function removerVoz(alvo: Sound)
	for i = #vozesAtivas, 1, -1 do
		if vozesAtivas[i] == alvo then
			table.remove(vozesAtivas, i)
		end
	end
end

-- Toca um evento do catálogo; devolve true quando o evento é tratado pelo SfxPlayer
-- (tocou agora ou está em cooldown). Devolve false quando o áudio está desligado,
-- o evento não existe ou ainda está sem Id real — aí o fallback legado pode agir.
function SfxPlayer.tocar(evento: string): boolean
	if not Sons.estaLigado() then
		return false
	end
	local def: SfxConfig.EventoSfx? = SfxConfig.Eventos[evento]
	if not def or def.Id == "" then
		return false
	end
	local agora = os.clock()
	local anterior = ultimoDisparo[evento]
	if anterior and agora - anterior < def.Cooldown then
		-- Em cooldown o evento pertence ao SfxPlayer: true evita sobrepor o som legado.
		return true
	end
	ultimoDisparo[evento] = agora

	local lista = canais[evento]
	if not lista then
		lista = criarCanal(evento, def)
		canais[evento] = lista
	end
	local indice = (proximo[evento] or 0) % #lista + 1
	proximo[evento] = indice
	local som = lista[indice]

	limparVozes()
	if som.IsPlaying then
		som:Stop()
		removerVoz(som)
	end
	if #vozesAtivas >= SfxConfig.MaxVozes then
		local maisAntigo = table.remove(vozesAtivas, 1)
		if maisAntigo then
			maisAntigo:Stop()
		end
	end

	local velocidade = 1
	if categoriasPitch[def.Categoria] then
		velocidade = SfxConfig.PitchMin + math.random() * (SfxConfig.PitchMax - SfxConfig.PitchMin)
	end
	som.PlaybackSpeed = velocidade
	som.Volume = def.Volume * Sons.volume()
	som.TimePosition = 0
	som:Play()
	table.insert(vozesAtivas, som)
	return true
end

-- Interrompe todos os SFX centralizados (ex.: ao trocar de tela ou desligar o som).
function SfxPlayer.pararTudo()
	for _, som in ipairs(vozesAtivas) do
		som:Stop()
	end
	table.clear(vozesAtivas)
end

return SfxPlayer
