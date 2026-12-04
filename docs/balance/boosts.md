# Boosts — Poções com Gemas (Fase 1)

> Consumíveis temporários comprados com **Gemas**. Nada aqui decide valor no cliente:
> a compra consome gemas e grava `ExpiresAt` no servidor; o cliente só desenha o timer.
> Números-base do pacote são fixos (multiplicador/duração). O que este doc fecha é **preço,
> empilhamento, teto e ordem de cálculo**.

## 1. Tabela de frascos

| id | tipo | multiplicador | duração | gemas |
|---|---|---|---|---|
| `dano_15` | Dano | ×1.50 (+50%) | 15 min | **7** |
| `dano_30` | Dano | ×2.00 (+100%) | 30 min | **20** |
| `ouro_15` | Ouro (Forja) | ×1.50 (+50%) | 15 min | **5** |
| `ouro_30` | Ouro (Forja) | ×2.00 (+100%) | 30 min | **14** |
| `vel_15` | Velocidade | ×1.25 (+25%) | 15 min | **4** |
| `vel_30` | Velocidade | ×1.50 (+50%) | 30 min | **10** |

**Por que esses preços:**
- Referência de renda: Baú VIP = 15 gemas/3 h (5/h), Rebirth = `10 + R*5`, quests = 1–2 gemas.
  Renda realista early ≈ 8–12 gemas/h, então 4–7 gemas é "compra de impulso" e 14–20 é "compra de sessão".
- Régua de valor = **bônus × minuto** (dan_15 = 7,5 · dan_30 = 30 · vel_15 = 3,75 · vel_30 = 15).
  Preço/gema-minuto: 0,93 (15 min de dano) → **0,67** (30 min) = desconto de volume de ~28%,
  que premia a compra única e evita microtransação repetida.
- **Dano é o eixo mais caro**: acelera a extração (mais nós quebrados → mais Ouro e XP).
  **Ouro é o mais barato** (é o gargalo do loop da Forja) e **velocidade é o mais barato de todos**
  porque tem teto de `WalkSpeed` e é conforto, não ganho direto.
- Runa de Velocidade = 8 gemas **permanente** (+25%) vs frasco +25% por 15 min = 4 gemas:
  a runa continua sendo a compra de longo prazo; o frasco é aluguel. Nenhum frasco aposenta a loja.

## 2. Empilhamento (mesmo tipo)

**Regra: substituição por tier (o maior multiplicador manda).**

| Situação | Efeito no `ExpiresAt` | Gasta gema? |
|---|---|---|
| Sem boost ativo do tipo | `ExpiresAt = now + duração` | sim |
| Frasco **igual ou mais forte** que o ativo | `ExpiresAt = min(now + 7200, now + duração)`; `Multiplier = max(ativo, novo)` | sim |
| Frasco **mais fraco** que o ativo | nada muda (renovação de tempo não é permitida) | **não** (bloqueia com aviso) |

Motivo: se o frasco fraco estendesse o tempo do forte, comprar `dano_15` (7) prolongaria `dano_30`
(20) e o preço por minuto de +100% cairia pela metade — exploit óbvio. Bloquear o downgrade
resolve isso sem punir o jogador (a gema não é consumida).

**Tipos diferentes não competem:** dano, ouro e velocidade incidem em grandezas distintas e valem
ao mesmo tempo, cada um no seu eixo.

## 3. Teto

- **2 h (7200 s) por tipo.** `ExpiresAt = min(now + 7200, ...)`.
- Motivo: 2 h cobre a sessão média (e o intervalo do Baú VIP de 3 h) sem permitir estoque infinito
  que transforme boost em buff permanente e esvazie a loja de runas.

## 4. Fórmulas finais (servidor)

```text
bônus(eixo)   = min(2.50, bônusBoost + bônusRuna + bônusVIP + bônusPasse)   -- aditivo, teto ×3.5
danoFinal     = floor(danoBase * (1 + bônusDano))
ouroFinal     = floor(ouroBase * (1 + bônusOuro))          -- ouroBase já tem pet/estágio/rebirth/VIP
WalkSpeed     = clamp(base * (1 + bônusVel), 16, 44)         -- base = WalkSpeed já calculado por nível
cooldown      = max(0.55, cooldown / (1 + bônusVel))         -- 0,90 / 0,80 / 0,70 / 0,62 / 0,55
```

- O boost entra **por último**, sobre a base já multiplicada por pets/estágio/rebirth — somar antes
  diluiria o efeito e o frasco pareceria não funcionar.
- `bônusBoost` só conta o tipo ativo com `ExpiresAt > os.time()`; expirado = 0.

**Aviso de balance (pendência de código):** com piso `0.55`, os dois melhores cooldowns
(0,62 e 0,55) **não ganham nada** com o boost (0,62/1,25 = 0,496 → 0,55). O jogador que comprou
o melhor equipamento é justamente quem recebe 0% de valor. Sugestão: piso `0.40`. Não alterei a
fórmula do pacote — fica registrado como decisão pendente.

## 5. Boost vs runas/passes: aditivo, nesta ordem

1. soma dos bônus do eixo: `boost + Runa + VIP + Passe` (tudo em fração, ex.: 0,50 + 0,25 = 0,75);
2. aplica o teto `2.50`;
3. multiplica pela base do eixo (dano/ouro) ou usa nas fórmulas de velocidade/cooldown.

Exemplo: VIP (+50% Ouro) + `ouro_30` (+100%) = bônus 1,50 → `ouroFinal = floor(ouroBase × 2,5)`.
Nunca elevar ao quadrado: bônus entre si são aditivos; a multiplicação acontece só **uma vez**
contra a base.

## 6. Persistência

```text
BoostInventory: { [boostId] = qtd }
ActiveBoosts:   { [tipo] = { Multiplier = number, ExpiresAt = number } }  -- os.time(), segundos
```

- `ExpiresAt` é gravado e **lido no servidor** a cada cálculo de recompensa; o cliente recebe só
  uma cópia para o HUD e não pode alterá-lo.
- Boost expirado é removido na leitura (sem job de limpeza) e o tipo fica livre.
- Rebirth **não** apaga `ActiveBoosts` (foi pago com gema e corre em tempo real), mas não dá
  vantagem no reset de nível além do próprio tempo restante.

## 7. Como testar (QA)

1. **Preço/teto:** comprar `dano_30` 5× seguido → `ExpiresAt` para em `now + 7200`; gemas caem 20 por compra aceita.
2. **Downgrade:** com `dano_30` ativo, tentar `dano_15` → bloqueado, gemas **não** caem.
3. **Expiração:** setar `ExpiresAt` no passado → próximo cálculo de dano/ouro volta ao valor sem boost (bônus 0).
