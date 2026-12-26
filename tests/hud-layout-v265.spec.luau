--!strict
-- Testes dos helpers puros do HUD v265: faixas sem colisão, mochila, badges e escala.
return function(H: any)
	local HudLayout = H.carregar("HudLayout")

	H.teste("HudLayout.colide: AABB com e sem folga", function()
		local a = HudLayout.retangulo(0, 0, 100, 40)
		local b = HudLayout.retangulo(50, 20, 100, 40)
		H.verdadeiro(HudLayout.colide(a, b))
		H.verdadeiro(not HudLayout.colide(a, HudLayout.retangulo(100, 0, 50, 40)))
		H.verdadeiro(HudLayout.colide(a, HudLayout.retangulo(100, 0, 50, 40), 4))
		H.verdadeiro(not HudLayout.colide(a, HudLayout.retangulo(0, 40, 100, 10)))
	end)

	H.teste("HudLayout.distribuirTopo: banner desvia do prompt [E] sem colisão", function()
		local prompt = HudLayout.retangulo(300, 120, 180, 36)
		local r = HudLayout.distribuirTopo({
			topoFundo = 104,
			larguraTela = 844,
			prompt = prompt,
			banner = { visivel = true, largura = 420, altura = 42 },
			chips = { visivel = true, largura = 220, altura = 22 },
			alerta = { visivel = true, largura = 330, altura = 42 },
		})
		H.verdadeiro(r.bannerY ~= nil and r.bannerRect ~= nil)
		H.verdadeiro(not HudLayout.colide(r.bannerRect :: any, prompt, 5))
		H.verdadeiro(not HudLayout.colide(r.chipsRect :: any, prompt, 5))
		H.verdadeiro(not HudLayout.colide(r.alertaRect, r.bannerRect :: any, 5))
		H.igual(r.colisoes > 0, true)
	end)

	H.teste("HudLayout.distribuirTopo: pilha padrão sem prompt mantém ordem", function()
		local r = HudLayout.distribuirTopo({
			topoFundo = 104,
			larguraTela = 1280,
			banner = { visivel = true, largura = 420, altura = 42 },
			chips = { visivel = true, largura = 220, altura = 22 },
			alerta = { visivel = true, largura = 330, altura = 42 },
		})
		H.igual(r.colisoes, 0)
		H.verdadeiro((r.bannerY :: number) >= 112)
		H.verdadeiro(r.chipsY > (r.bannerY :: number))
		H.verdadeiro(r.alertaY > r.chipsY)
		-- Banner e toast compartilham a faixa central, empilhados sem colisão.
		H.igual((r.bannerRect :: any).x, (1280 - 420) / 2)
		H.igual(r.alertaRect.x, (1280 - 330) / 2)
	end)

	H.teste("HudLayout.distribuirTopo: sem banner nem chips mantém alerta visível", function()
		local r = HudLayout.distribuirTopo({
			topoFundo = 104,
			larguraTela = 667,
			alerta = { visivel = true, largura = 300, altura = 42 },
		})
		H.igual(r.bannerY, nil)
		H.igual(r.colisoes, 0)
		H.verdadeiro(r.alertaRect.x >= 0)
		H.igual(r.alertaRect.y, 114)
	end)

	H.teste("HudLayout.distribuirRodape: guia e aviso ficam acima da mochila", function()
		local r = HudLayout.distribuirRodape({
			alturaTela = 390,
			larguraTela = 844,
			margemBaixo = 104,
			mochila = { largura = 240, altura = 34 },
			guia = { visivel = true, emBaixo = true, largura = 380, altura = 28 },
			aviso = { visivel = true, largura = 300, altura = 26 },
		})
		H.verdadeiro(not HudLayout.colide(r.mochilaRect, r.guiaRect :: any))
		H.verdadeiro(not HudLayout.colide(r.guiaRect :: any, r.avisoRect :: any))
		H.verdadeiro(not HudLayout.colide(r.mochilaRect, r.avisoRect :: any))
		H.verdadeiro((r.avisoRect :: any).y < (r.guiaRect :: any).y)
		H.verdadeiro((r.guiaRect :: any).y < r.mochilaRect.y)
	end)

	H.teste("HudLayout.distribuirRodape: guia no topo não desloca o aviso extra", function()
		local r = HudLayout.distribuirRodape({
			alturaTela = 720,
			larguraTela = 1280,
			margemBaixo = 92,
			mochila = { largura = 300, altura = 34 },
			guia = { visivel = true, emBaixo = false, largura = 420, altura = 28 },
			aviso = { visivel = true, largura = 300, altura = 26 },
		})
		H.igual(r.guiaRect, nil)
		H.verdadeiro(r.avisoRect ~= nil)
		H.igual((r.avisoRect :: any).y + (r.avisoRect :: any).h + 10, r.mochilaRect.y)
	end)

	H.teste("HudLayout.estadoMochila: cor progressiva por faixa", function()
		local normal = HudLayout.estadoMochila(50, 200)
		H.igual(normal.nivel, "normal")
		H.igual(normal.ratio, 0.25)
		H.igual(normal.pulsar, false)
		H.igual(normal.alerta, false)

		local atencao = HudLayout.estadoMochila(150, 200)
		H.igual(atencao.nivel, "atencao")
		H.igual(atencao.cor[1], 255)
		H.igual(atencao.pulsar, false)
		H.igual(atencao.alerta, false)

		local alerta = HudLayout.estadoMochila(180, 200)
		H.igual(alerta.nivel, "alerta")
		H.igual(alerta.pulsar, true)
		H.igual(alerta.alerta, true)

		local cheia = HudLayout.estadoMochila(260, 200)
		H.igual(cheia.nivel, "cheia")
		H.igual(cheia.ratio, 1)
		H.igual(cheia.pulsar, true)
		-- Limites exatos.
		H.igual(HudLayout.estadoMochila(149, 200).nivel, "normal")
		H.igual(HudLayout.estadoMochila(150, 200).nivel, "atencao")
		H.igual(HudLayout.estadoMochila(179, 200).nivel, "atencao")
		H.igual(HudLayout.estadoMochila(180, 200).nivel, "alerta")
		H.igual(HudLayout.estadoMochila(0, 0).nivel, "normal")
	end)

	H.teste("HudLayout.regraBadge: pulsa só CTA acionável", function()
		local presentes = HudLayout.regraBadge("presentes", { prontos = 2 })
		H.igual(presentes.visivel, true)
		H.igual(presentes.texto, "RESGATAR!")
		H.igual(presentes.pulsar, true)
		H.igual(HudLayout.regraBadge("presentes", { prontos = 0 }).visivel, false)

		local diario = HudLayout.regraBadge("diario", { qtd = 3 })
		H.igual(diario.visivel, true)
		H.igual(diario.texto, "3")
		H.igual(diario.pulsar, true)
		H.igual(HudLayout.regraBadge("diario", { qtd = 0 }).visivel, false)

		local pocoes = HudLayout.regraBadge("pocoes", { qtd = 1 })
		H.igual(pocoes.visivel, true)
		H.igual(pocoes.pulsar, false)

		local roleta = HudLayout.regraBadge("roleta", { gratis = true })
		H.igual(roleta.visivel, true)
		H.igual(roleta.texto, "GRÁTIS!")
		H.igual(roleta.pulsar, true)
		H.igual(HudLayout.regraBadge("roleta", { gratis = false }).visivel, false)

		local venderNormal = HudLayout.regraBadge("vender", { ocupacao = 0.5, mestreForja = true })
		H.igual(venderNormal.destacar, false)
		H.igual(venderNormal.pulsar, false)
		local venderSemMestre = HudLayout.regraBadge("vender", { ocupacao = 0.96, mestreForja = false })
		H.igual(venderSemMestre.destacar, false)
		local venderQuase = HudLayout.regraBadge("vender", { ocupacao = 0.9, mestreForja = true })
		H.igual(venderQuase.destacar, true)
		H.igual(venderQuase.pulsar, true)
		H.igual(venderQuase.visivel, false)
	end)

	H.teste("HudLayout.escalaGlobal: desktop, mobile e tablet", function()
		H.aproximado(HudLayout.escalaGlobal(1280, 720, false), 1280 / 1366)
		H.aproximado(HudLayout.escalaGlobal(1366, 768, false), 1)
		H.igual(HudLayout.escalaGlobal(844, 390, true), 0.68)
		H.igual(HudLayout.escalaGlobal(667, 375, true), 0.68)
		H.aproximado(HudLayout.escalaGlobal(1024, 768, true), 1024 / 1366)
		H.igual(HudLayout.escalaGlobal(400, 200, false), 0.68)
	end)

	H.teste("HudLayout.geometriaTopo: largura cabe no viewport e texto não achata", function()
		local desk = HudLayout.geometriaTopo(1280, 720)
		H.igual(desk.largura, 620)
		H.igual(desk.altura, 104)
		H.igual(desk.escala, 1)

		local mobile = HudLayout.geometriaTopo(844, 390)
		H.igual(mobile.largura, 380)
		H.igual(mobile.altura, 100)
		H.verdadeiro(mobile.escala > 1)

		local pequeno = HudLayout.geometriaTopo(667, 375)
		H.igual(pequeno.largura, 360)
		H.igual(pequeno.altura, 100)
		H.verdadeiro(pequeno.largura <= 667 - 24)
		H.verdadeiro(pequeno.escala > 1)

		local minimo = HudLayout.geometriaTopo(320, 320)
		H.verdadeiro(minimo.largura <= 320 - 24)
	end)

	H.teste("HudLayout.textoEfetivo: tamanho físico pós-escala", function()
		H.aproximado(HudLayout.textoEfetivo(14, 0.68, 1.05), 14 * 0.68 * 1.05)
		H.igual(HudLayout.textoEfetivo(12, 1, 1), 12)
		-- Piso prático: 12 px no mobile só é legível com escala de componente >= 1.
		H.verdadeiro(HudLayout.textoEfetivo(12, 0.68, 1.0) >= 8)
	end)

	H.teste("HudLayout.deslocamentoPrompt: balao desce so o necessario para sair da BarraTopo", function()
		local topo = HudLayout.retangulo(281, 5, 279, 73)
		local prompt = HudLayout.retangulo(289, 65, 106, 32)
		local studs = HudLayout.deslocamentoPrompt(prompt, topo, 12, 4)
		H.verdadeiro(studs > 0)
		local movido = HudLayout.retangulo(prompt.x, prompt.y + studs * 12, prompt.w, prompt.h)
		H.verdadeiro(not HudLayout.colide(movido, topo, 4))
		H.igual(HudLayout.deslocamentoPrompt(movido, topo, 12, 4), 0)
		H.igual(HudLayout.deslocamentoPrompt(prompt, topo, 0, 4), 0)
		local acima = HudLayout.retangulo(289, -60, 106, 32)
		H.igual(HudLayout.deslocamentoPrompt(acima, topo, 12, 4), 0)
		local p667 = HudLayout.retangulo(203, 59, 106, 32)
		local t667 = HudLayout.retangulo(163, 5, 264, 73)
		local s667 = HudLayout.deslocamentoPrompt(p667, t667, 11, 4)
		H.verdadeiro(s667 > 2 and s667 < 3)
	end)

	H.teste("HudLayout.deslocamentoPromptBaixo: balao sobe para nao cobrir guia e mochila", function()
		local guia = HudLayout.retangulo(341, 284, 414, 22)
		local mochila = HudLayout.retangulo(410, 314, 276, 20)
		local prompt = HudLayout.retangulo(349, 302, 90, 32)
		local subida = HudLayout.deslocamentoPromptBaixo(prompt, { guia, mochila }, 12, 6)
		H.verdadeiro(subida > 4 and subida < 6)
		local movido = HudLayout.retangulo(prompt.x, prompt.y - subida * 12, prompt.w, prompt.h)
		H.verdadeiro(not HudLayout.colide(movido, guia, 6))
		H.verdadeiro(not HudLayout.colide(movido, mochila, 6))
		H.igual(HudLayout.deslocamentoPromptBaixo(movido, { guia, mochila }, 12, 6), 0)
		-- Sem obstáculos ou sem projeção válida não mexe.
		H.igual(HudLayout.deslocamentoPromptBaixo(prompt, {}, 12, 6), 0)
		H.igual(HudLayout.deslocamentoPromptBaixo(prompt, { guia, mochila }, 0, 6), 0)
		-- Longe no eixo X não colide mesmo abaixo no eixo Y.
		local lateral = HudLayout.retangulo(20, 302, 90, 32)
		H.igual(HudLayout.deslocamentoPromptBaixo(lateral, { guia, mochila }, 12, 6), 0)
	end)

	H.teste("HudLayout.larguraBanner: encurta entre clusters sem invadir laterais", function()
		-- 667x375: centro 333, Lateral termina em 162, Botoes comeca em 440.
		local largura667 = HudLayout.larguraBanner(333, 162, 440, 285.6, 10)
		H.aproximado(largura667, 194)
		local rect = HudLayout.retangulo(333 - largura667 / 2, 110, largura667, 32)
		local lateral667 = HudLayout.retangulo(8, 106, 154, 81)
		local botoes667 = HudLayout.retangulo(440, 25, 214, 110)
		H.verdadeiro(not HudLayout.colide(rect, lateral667))
		H.verdadeiro(not HudLayout.colide(rect, botoes667))
		-- 844x390 e desktop: espaco sobrando, mantem a largura maxima.
		H.aproximado(HudLayout.larguraBanner(421.5, 162.8, 590.3, 285.6, 10), 285.6)
		H.aproximado(HudLayout.larguraBanner(548, 179.5, 863.7, 285.6, 10), 285.6)
		-- Sem espaco valido devolve o maximo (nunca zero).
		H.aproximado(HudLayout.larguraBanner(100, 120, 80, 285.6, 10), 285.6)
	end)

	H.teste("HudLayout.guiaAcimaDaMochila: alerta com banner no 667x375 invade a faixa do guia", function()
		-- Unidades de design (0,68): mochila 241,8x24,1 em y 308,5; guia 600x28 acima dela.
		local mochila = HudLayout.retangulo(368.8, 308.5, 241.8, 24.1)
		local guia = HudLayout.guiaAcimaDaMochila(mochila, 979.4, 600, 28)
		H.aproximado(guia.y, 270.5)
		H.verdadeiro(not HudLayout.colide(guia, mochila))
		-- Com banner o toast desce para y 267,9 (colide); sem banner fica em 218,7 (livre).
		local alertaComBanner = HudLayout.retangulo(299.7, 267.9, 380, 46)
		local alertaSemBanner = HudLayout.retangulo(299.7, 218.7, 380, 46)
		H.verdadeiro(HudLayout.colide(alertaComBanner, guia, 4))
		H.verdadeiro(not HudLayout.colide(alertaSemBanner, guia, 4))
		-- O toast com banner + chips tambem ultrapassa o topo da mochila (308,5): chips cedem a faixa.
		H.verdadeiro(alertaComBanner.y + alertaComBanner.h > mochila.y - 4)
		H.verdadeiro(alertaSemBanner.y + alertaSemBanner.h <= mochila.y - 4)
	end)
end
