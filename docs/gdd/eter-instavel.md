# Cristal de Éter Instável — evento da Zona 2

- **Versão:** 2.2.0
- **Zona:** 2 — Vale Cristalino, Santuário de Éter (centro em `0, 1.6, 300`)
- **Tipo:** evento de mundo com HP compartilhado, prazo e buff pós-quebra
- **Status:** implementado e validado em Studio (Gate 2)

## 1. Fantasia e função no loop

Um cristal raro nasce no centro do Vale Cristalino, cercado por quatro pilares rúnicos.
Ele fica **instável por 75 s**: qualquer jogador com Extrator de tier 3+ pode atacá-lo.
Quando quebra, libera fragmentos, ouro e um buff temporário de extração para quem deu o golpe final.
Se ninguém quebrar, o cristal **colapsa** e some sem recompensa.

O evento existe para:

1. Dar um objetivo coletivo curto na Zona 2 (quebra de rotina entre jazidas).
2. Recompensar jogadores que já têm Extrator T3 sem criar uma nova moeda.
3. Testar picos de dano com o buff x1,5 antes do Rebirth.

## 2. Números

| Parâmetro | Valor | Racional |
|---|---|---|
| `MaxHP` | 1800 | T3 quebra em ~30 s; T4 em ~11 s; T5 em ~4 s |
| `Duracao` | 75 s | tempo para 1–2 jogadores chegarem e quebrarem |
| `PrimeiroAtraso` | 45 s | evento aparece depois do boot sem competir com o tutorial |
| `Intervalo` | 150 s | 2,5 min entre ciclos; não satura a economia |
| `AvisoQueda` | 15 s | aviso global antes do colapso |
| `Recompensa` | 300 fragmentos | ~6,7 cristais comuns de Z2 (45 base) |
| `OuroBonus` | 400 | paga a viagem e o tempo parado |
| `RequiredTier` | 3 | alinhado ao Extrator de Z2 raro/épico |
| `BuffDano` | 1,5 | multiplica **só** o dano de extração |
| `BuffDuracao` | 45 s | ~2 cristais lendários após a quebra |

**Sem Gemas.** Gemas ficam reservadas a missões, VIP e Rebirth para não inflacionar o passe.

A recompensa **não escala com Rebirth**; só recebe bônus de meteoro (`buffMeteoro`) e de passe,
como qualquer outra extração. Isso mantém o evento relevante em qualquer prestígio sem virar
fonte infinita de fragmentos para contas altas.

## 3. Fluxo

1. A cada 150 s o servidor verifica se não há cristal ativo e instancia o modelo no `AncoraEter`.
2. Um anúncio global avisa o surgimento (`AetherNotify "Anuncio"`).
3. O cristal ganha `ProximityPrompt "Extrair Éter"`, `ClickDetector` e billboard com HP e
   contagem `Instável · Ns`.
4. Cada golpe passa pelo mesmo `extrair` dos cristais comuns: valida distância (13 studs),
   Tool na mão, tier e cooldown.
5. Aos 15 s restantes, um segundo anúncio avisa o colapso.
6. Ao zerar o HP:
   - o golpe final recebe `300` fragmentos (limitado ao espaço livre da mochila),
   - `+400` de ouro é creditado direto,
   - o jogador ganha o buff `x1,5` por 45 s,
   - o cliente mostra o badge `ÉTER INSTÁVEL` com barra de tempo,
   - o modelo é destruído e o próximo ciclo é adiado em 150 s.
7. Se o tempo acabar, o cristal é destruído sem prêmio.

## 4. Regras de segurança

- HP, tempo, recompensa e buff vivem **só no servidor**.
- O cliente nunca envia dano: envia apenas o clique/prompt; o servidor recalcula.
- `quebrarEter` confere o dono do golpe final pelo `Player` do evento, não por parâmetro do cliente.
- O buff é um timestamp por `UserId`; não persiste entre sessões.
- A recompensa de fragmentos respeita `EspacoMochila` (o excedente é descartado), como nos cristais comuns.

## 5. Feedback visual

- Modelo procedural `ModelFactory.cristalEter()`: pedestal de pedra, torre de três anéis
  hexagonais, três estilhaços, núcleo `Neon` e luz teal; ~7,5 studs de altura.
- Santuário: dais de 28 studs, disco neon, quatro pilares com runas violeta e placa
  `SANTUÁRIO DE ÉTER / Cristal instável · Zona 2`.
- Badge no canto inferior esquerdo, longe da hotbar e da PlayerList.

## 6. Riscos e ajustes futuros

- **Grupo grande:** 1800 HP pode cair em <2 s com 4 jogadores T5. Se acontecer, subir para 2600
  ou aplicar resistência por jogador extra.
- **Economia:** 300 fragmentos a cada 150 s é ~2 cristais/min; monitorar `Fragmentos` por sessão.
- **Colisão:** o cristal é sólido; se atrapalhar o fluxo do santuário, reduzir o pedestal para 8 studs.
