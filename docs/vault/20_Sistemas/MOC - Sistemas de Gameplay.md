---
id: moc-sistemas
tipo: moc
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau, src/shared/Economy.luau, src/server/GameServer.luau]
tags: [sistema, indice]
---

# MOC - Sistemas de Gameplay

Mapa dos sistemas da **v263**. Números vivem em `src/shared/GameConfig.luau`, `Economy.luau`, `MonetizationConfig.luau` e `src/shared/config/*.luau`; servidor autoritativo em `src/server/GameServer.luau` + `core/*`.

- Voltar: [[000 - Home Aether Forge]] · [[001 - Context Router (Guia para Agentes)]]
- Notas legadas: [[docs/vault/02 - Economia e Balanceamento|02 - Economia e Balanceamento]] · [[docs/vault/05 - Pets e Mundo|05 - Pets e Mundo]]

## Filhos

- [[Mineracao e Extratores]] · [[Mochila e Venda (Forja)]]
- [[Pets e Raridades]] · [[Ovos e Probabilidades]] · [[Fusao de Pets]] · [[Diario e Colecao]]
- [[Roleta da Sorte]] · [[Pocoes e Buffs]] · [[Runas]] · [[Codigos Promocionais]] · [[Presentes e Tempo Jogado]]
- [[Rebirth]] · [[Santuario de Eter e Meteoro]]
- [[Loja e Monetizacao]] · [[Painel ADM]]

## Loop principal

```text
Minerar cristais -> Mochila (fragmentos) -> Vender na Forja (ouro)
   -> Upgrades / Gear / Ovos -> Pets (equipar, fundir) -> Diario/Missoes
   -> Rebirth (multiplicador) -> Zonas 2/3 -> Roleta / Pocoes / Runas
   -> Eventos: Santuario de Eter (Zona 2) e Meteoro (ciclo 180 s)
```

- Teto global anti-inf/NaN: `LimiteGlobal = 1.000.000` (`Economy.SanitizeNumber`).
- XP para subir de nível: `floor(100 * nivel^1.5)`; patentes: 1 Aprendiz, 3 Minerador, 6 Forjador, 10 Mestre Etéreo.
- Cliente só envia intenções via `AetherEvent`/`MonetizationCmd` (ver [[Contratos de Rede (Remotes)]]).
