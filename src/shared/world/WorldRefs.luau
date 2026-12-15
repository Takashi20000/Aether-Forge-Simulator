--!strict
-- Resolve as pastas do mundo que mudam entre o modo híbrido e o clássico.
-- O servidor usa MapaFixo.Estacoes; o cliente precisa do mesmo caminho.
local Workspace = game:GetService("Workspace")

local WorldRefs = {}

-- Só devolve pasta: evita tratar Model/Part como container de estações.
local function pastaValida(inst: Instance?): Folder?
	if inst and inst:IsA("Folder") then
		return inst :: Folder
	end
	return nil
end

-- Ordem: mapa fixo primeiro; AetherForge é o fallback do caminho clássico.
function WorldRefs.estacoes(): Folder?
	local mapa = Workspace:FindFirstChild("MapaFixo")
	local doMapa = mapa and mapa:FindFirstChild("Estacoes")
	local achado = pastaValida(doMapa)
	if achado then
		return achado
	end
	local raiz = Workspace:FindFirstChild("AetherForge")
	local daRaiz = raiz and raiz:FindFirstChild("Estacoes")
	return pastaValida(daRaiz)
end

-- Espera a réplica do mapa no cliente sem depender de um caminho fixo.
function WorldRefs.esperarEstacoes(tempo: number?): Folder?
	local limite = os.clock() + (tempo or 30)
	while os.clock() < limite do
		local pasta = WorldRefs.estacoes()
		if pasta then
			return pasta
		end
		task.wait(0.1)
	end
	return WorldRefs.estacoes()
end

return WorldRefs
