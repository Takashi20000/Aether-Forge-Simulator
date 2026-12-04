--!strict
-- Controle local do admin: voo, noclip e estado para a UI (o servidor decide tudo).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local jogador = Players.LocalPlayer
local AetherNotify = ReplicatedStorage:WaitForChild("AetherNotify") :: RemoteEvent

local AdminController = {}

export type EstadoAdmin = {
	Admin: boolean,
	OP: boolean,
	Whitelist: { number },
	Fly: boolean,
	Noclip: boolean,
	Velocidade: number,
}

local estado: EstadoAdmin = {
	Admin = false,
	OP = false,
	Whitelist = {},
	Fly = false,
	Noclip = false,
	Velocidade = 100,
}

-- Corpos do voo e peças desativadas pelo noclip (restauradas ao desligar).
local corpoVelocidade: BodyVelocity? = nil
local corpoGiro: BodyGyro? = nil
local partesSemColisao: { [BasePart]: boolean } = {}
local conexaoVoo: RBXScriptConnection? = nil
local conexaoNoclip: RBXScriptConnection? = nil
local ultimoResultado: any = nil
local iniciado = false

-- Personagem atual, humanoide e raiz (podem faltar durante o respawn).
local function personagem(): (Model?, Humanoid?, BasePart?)
	local char = jogador.Character
	if not char then
		return nil, nil, nil
	end
	local h = char:FindFirstChildOfClass("Humanoid")
	local humanoide: Humanoid? = if h and h:IsA("Humanoid") then h else nil
	local r = char:FindFirstChild("HumanoidRootPart")
	local hrp: BasePart? = if r and r:IsA("BasePart") then r else nil
	return char, humanoide, hrp
end

local function limparVoo()
	if conexaoVoo then
		conexaoVoo:Disconnect()
		conexaoVoo = nil
	end
	if corpoVelocidade then
		corpoVelocidade:Destroy()
		corpoVelocidade = nil
	end
	if corpoGiro then
		corpoGiro:Destroy()
		corpoGiro = nil
	end
	local _, humanoide = personagem()
	if humanoide then
		humanoide.PlatformStand = false
	end
end

local function restaurarColisao()
	for parte in pairs(partesSemColisao) do
		if parte.Parent then
			parte.CanCollide = true
		end
	end
	table.clear(partesSemColisao)
end

-- Direção horizontal: WASD e, se disponível, o analógico do mobile.
local function direcaoMovimento(humanoide: Humanoid): Vector3
	local dir = Vector3.zero
	local camera = workspace.CurrentCamera
	if camera then
		local frente = camera.CFrame.LookVector
		frente = Vector3.new(frente.X, 0, frente.Z)
		if frente.Magnitude > 0.001 then
			frente = frente.Unit
			local direita = Vector3.new(-frente.Z, 0, frente.X)
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then
				dir += frente
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then
				dir -= frente
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then
				dir += direita
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then
				dir -= direita
			end
		end
	end
	-- Mobile/console: soma o vetor do próprio humanoide, se houver.
	local mover = humanoide.MoveDirection
	if mover.Magnitude > 0.001 then
		dir += mover
	end
	if dir.Magnitude > 0.001 then
		return dir.Unit
	end
	return Vector3.zero
end

-- Voo: BodyVelocity segue WASD e Espaço/Ctrl; limpo ao desligar ou respawnar.
local function iniciarVoo()
	limparVoo()
	local _, humanoide, hrp = personagem()
	if not (humanoide and hrp) then
		return
	end
	humanoide.PlatformStand = true

	local bv = Instance.new("BodyVelocity")
	bv.Name = "AdminVooVelocidade"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 1250
	bv.Velocity = Vector3.zero
	bv.Parent = hrp

	local bg = Instance.new("BodyGyro")
	bg.Name = "AdminVooGiro"
	bg.MaxTorque = Vector3.new(4e4, 4e4, 4e4)
	bg.P = 3000
	bg.CFrame = hrp.CFrame
	bg.Parent = hrp

	corpoVelocidade, corpoGiro = bv, bg

	conexaoVoo = RunService.Heartbeat:Connect(function()
		if not hrp.Parent or estado.Fly ~= true then
			return
		end
		local velocidade = estado.Velocidade
		local vertical = 0
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			vertical += 1
		elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			vertical -= 1
		end
		bv.Velocity = direcaoMovimento(humanoide) * velocidade + Vector3.new(0, vertical * velocidade, 0)
		local camera = workspace.CurrentCamera
		local yaw = 0
		if camera then
			local olhar = camera.CFrame.LookVector
			yaw = math.atan2(-olhar.X, -olhar.Z)
		end
		bg.CFrame = CFrame.new(hrp.Position) * CFrame.Angles(0, yaw, 0)
	end)
end

-- Noclip: desliga a colisão das peças do personagem e restaura ao desligar.
local function aplicarNoclip()
	if estado.Noclip then
		if conexaoNoclip then
			return
		end
		conexaoNoclip = RunService.Heartbeat:Connect(function()
			local char = jogador.Character
			if not char or estado.Noclip ~= true then
				return
			end
			for _, item in ipairs(char:GetDescendants()) do
				if item:IsA("BasePart") and item.CanCollide then
					item.CanCollide = false
					partesSemColisao[item] = true
				end
			end
		end)
	else
		if conexaoNoclip then
			conexaoNoclip:Disconnect()
			conexaoNoclip = nil
		end
		restaurarColisao()
	end
end

-- Lê os atributos gravados pelo servidor e aplica o efeito local.
local function lerAtributos()
	estado.Fly = jogador:GetAttribute("AdminFly") == true
	estado.Noclip = jogador:GetAttribute("AdminNoclip") == true
	local v = jogador:GetAttribute("AdminVelocidade")
	if type(v) == "number" then
		estado.Velocidade = v
	end
	if estado.Fly then
		iniciarVoo()
	else
		limparVoo()
	end
	aplicarNoclip()
end

AetherNotify.OnClientEvent:Connect(function(acao, carga)
	if acao == "AdminEstado" and type(carga) == "table" then
		estado.Admin = carga.EhAdmin == true
		estado.OP = carga.EhOP == true
		estado.Whitelist = if type(carga.Whitelist) == "table" then carga.Whitelist else {}
		lerAtributos()
	elseif acao == "AdminResultado" then
		ultimoResultado = carga
		lerAtributos()
	end
end)

function AdminController.iniciar()
	if iniciado then
		return
	end
	iniciado = true
	for _, nome in ipairs({ "AdminFly", "AdminNoclip", "AdminVelocidade" }) do
		jogador:GetAttributeChangedSignal(nome):Connect(lerAtributos)
	end
	jogador.CharacterAdded:Connect(function()
		-- Respawn limpa os corpos: reaplica no próximo frame.
		task.defer(lerAtributos)
	end)
	jogador.CharacterRemoving:Connect(function()
		limparVoo()
		restaurarColisao()
	end)
	lerAtributos()
end

function AdminController.estado(): EstadoAdmin
	return {
		Admin = estado.Admin,
		OP = estado.OP,
		Whitelist = estado.Whitelist,
		Fly = estado.Fly,
		Noclip = estado.Noclip,
		Velocidade = estado.Velocidade,
	}
end

function AdminController.resultado(): any
	return ultimoResultado
end

return AdminController
