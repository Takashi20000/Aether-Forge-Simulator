--!strict
-- Anima os modelos 3D do catálogo no cliente: ossos dos pets, giro da moeda,
-- tremor dos cristais/meteorito, eclosão dos ovos e abertura dos baús.
-- O servidor continua sendo a autoridade de posição, HP e recompensas.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

type Dados = {
	modelo: Model,
	tipo: string,
	base: CFrame,
	fase: number,
	bones: { [string]: Bone },
	mesh: BasePart?,
	ultimoHp: number?,
	impacto: number,
	escalaBase: number,
}

local ativos: { [Model]: Dados } = {}
local lista: { Dados } = {}
local contador = 0

local function modeloDe(inst: Instance): Model?
	if inst:IsA("Model") then
		return inst
	end
	local pai = inst.Parent
	if pai and pai:IsA("Model") then
		return pai
	end
	return nil
end

local function registrar(inst: Instance, tipo: string)
	local modelo = modeloDe(inst)
	if not modelo or ativos[modelo] then
		return
	end
	contador += 1
	local dados: Dados = {
		modelo = modelo,
		tipo = tipo,
		base = modelo:GetPivot(),
		fase = contador * 0.7,
		bones = {},
		mesh = modelo.PrimaryPart,
		ultimoHp = nil,
		impacto = 0,
		escalaBase = modelo:GetScale(),
	}
	for _, d in ipairs(modelo:GetDescendants()) do
		if d:IsA("Bone") then
			dados.bones[d.Name] = d
		end
	end
	ativos[modelo] = dados
	table.insert(lista, dados)
	modelo.Destroying:Connect(function()
		ativos[modelo] = nil
		for i, item in ipairs(lista) do
			if item.modelo == modelo then
				table.remove(lista, i)
				break
			end
		end
	end)
end

local function escutar(tag: string, tipo: string)
	for _, inst in ipairs(CollectionService:GetTagged(tag)) do
		registrar(inst, tipo)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
		registrar(inst, tipo)
	end)
end

escutar("PetTerrestre", "terrestre")
escutar("PetVoador", "voador")
escutar("MoedaGigante", "moeda")
escutar("Cristal3D", "cristal")
escutar("Meteorito3D", "meteorito")
escutar("Ovo3D", "ovo")
escutar("Bau3D", "bau")

-- Aplica uma rotação local no osso, se ele existir.
local function girarOsso(dados: Dados, nome: string, x: number, y: number, z: number)
	local osso = dados.bones[nome]
	if osso then
		osso.Transform = CFrame.Angles(x, y, z)
	end
end

RunService.RenderStepped:Connect(function(dt: number)
	local t = os.clock()
	for _, dados in ipairs(lista) do
		local modelo = dados.modelo
		if not modelo.Parent then
			continue
		end
		local tipo = dados.tipo

		if tipo == "terrestre" then
			-- Passo: patas alternadas e tronco com leve balanço.
			local passo = math.sin(t * 8 + dados.fase)
			girarOsso(dados, "Foot_L", passo * 0.35, 0, 0)
			girarOsso(dados, "Foot_R", -passo * 0.35, 0, 0)
			girarOsso(dados, "Arm_L", -passo * 0.25, 0, 0)
			girarOsso(dados, "Arm_R", passo * 0.25, 0, 0)
			girarOsso(dados, "Spine", 0, 0, math.sin(t * 2 + dados.fase) * 0.05)
			girarOsso(dados, "Head", math.sin(t * 1.7 + dados.fase) * 0.08, 0, 0)
			girarOsso(dados, "Tail", 0, math.sin(t * 3 + dados.fase) * 0.2, 0)
		elseif tipo == "voador" then
			-- Asas abrem e fecham; o corpo acompanha com respiração curta.
			local flap = math.sin(t * 6 + dados.fase)
			girarOsso(dados, "Wing_L", 0, 0, flap * 0.55)
			girarOsso(dados, "Wing_R", 0, 0, -flap * 0.55)
			girarOsso(dados, "Spine", math.sin(t * 2 + dados.fase) * 0.05, 0, 0)
			girarOsso(dados, "Head", math.sin(t * 1.6 + dados.fase) * 0.06, 0, 0)
			girarOsso(dados, "Tail", 0, math.sin(t * 2.4 + dados.fase) * 0.18, 0)
		elseif tipo == "moeda" then
			modelo:PivotTo(dados.base * CFrame.Angles(0, t * 1.8, 0))
		elseif tipo == "cristal" then
			-- Impacto: o HP fica no Nucleo, irmao do visual.
			local nucleo = modelo.Parent and modelo.Parent:FindFirstChild("Nucleo")
			if nucleo and nucleo:IsA("BasePart") then
				local hp = nucleo:GetAttribute("HP")
				if type(hp) == "number" and dados.ultimoHp and hp < dados.ultimoHp then
					dados.impacto = t
				end
				dados.ultimoHp = if type(hp) == "number" then hp else nil
			end
			-- Cristal parado/firme em idle (sem breathing/bobbing/pulso).
			-- Animacao apenas no hit/quebra: shake curto e volta para pose base.
			local tremor = if t - dados.impacto < 0.22 then math.sin(t * 60) * 0.08 else 0
			if tremor ~= 0 then
				modelo:PivotTo(dados.base * CFrame.new(tremor * 0.08, 0, 0) * CFrame.Angles(0, 0, tremor))
			else
				-- Mantem pose base sem drift.
				local atual = modelo:GetPivot()
				if
					(atual.Position - dados.base.Position).Magnitude > 0.02
					or math.abs(atual.LookVector:Dot(dados.base.LookVector) - 1) > 0.001
				then
					modelo:PivotTo(dados.base)
				end
			end
		elseif tipo == "meteorito" then
			local mesh = dados.mesh
			local hp = mesh and mesh:GetAttribute("HP")
			if type(hp) == "number" and dados.ultimoHp and hp < dados.ultimoHp then
				dados.impacto = t
			end
			dados.ultimoHp = if type(hp) == "number" then hp else nil
			if t - dados.impacto < 0.25 then
				local tremor = math.sin(t * 50) * 0.08
				modelo:PivotTo(dados.base * CFrame.Angles(tremor, 0, tremor))
			end
		elseif tipo == "ovo" then
			local eclodindo = modelo:GetAttribute("Eclodindo")
			local fator = 1
			-- Hora do servidor: os.clock() de VMs diferentes não é comparável.
			local agora = workspace:GetServerTimeNow()
			if type(eclodindo) == "number" and agora - eclodindo < 0.9 then
				local fase = (agora - eclodindo) / 0.9
				local forca = 1 - fase
				-- ±8° de inclinação, chacoalhada e pulso de escala no meio da eclosão.
				local inclinacao = math.rad(8) * math.sin(t * 26) * forca
				local balanco = math.rad(8) * math.sin(t * 19 + 1.1) * forca
				fator = 1 + 0.14 * math.sin(math.pi * fase)
				modelo:PivotTo(dados.base * CFrame.Angles(inclinacao, 0, balanco))
			else
				modelo:PivotTo(dados.base * CFrame.Angles(0, math.sin(t * 0.8 + dados.fase) * 0.06, 0))
			end
			local escala = dados.escalaBase * fator
			if math.abs(escala - modelo:GetScale()) > 1e-3 then
				modelo:ScaleTo(escala)
			end
		elseif tipo == "bau" then
			local aberto = modelo:GetAttribute("Aberto")
			local osso = dados.bones.Lid
			if osso then
				local alvo = if type(aberto) == "number" and t - aberto < 2.5 then -math.rad(65) else 0
				osso.Transform = osso.Transform:Lerp(CFrame.Angles(alvo, 0, 0), math.min(dt * 12, 1))
			end
		end
	end
end)
