---
id: contratos-de-rede
tipo: referencia
dominio: arquitetura
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/server/GameServer.luau, src/server/MonetizationServer.luau, docs/contracts/RemoteEvents.md, docs/contracts/DataSchema.md]
tags: [arquitetura, sistema]
---

# Contratos de Rede (Remotes)

Remotes criados em `ReplicatedStorage` pelo servidor. O bloco abaixo e extraido por `tools/atualizar_vault.py` direto do código (`GameServer.luau`, `MonetizationServer.luau`). Contrato detalhado: `docs/contracts/RemoteEvents.md`.

## Bloco automático

%% AUTO:START %%
**Extraído do código do servidor** (`GameServer.luau`, `MonetizationServer.luau`):

| Remote | Tipo | Direção | Definido em |
|---|---|---|---|
| `AetherEvent` | RemoteEvent | Cliente -> Servidor | `src/server/GameServer.luau` |
| `AetherNotify` | RemoteEvent | Servidor -> Cliente | `src/server/GameServer.luau` |
| `AetherFx` | RemoteEvent | Servidor -> Cliente | `src/server/GameServer.luau` |
| `AetherTeste` | RemoteFunction | Cliente -> Servidor (somente Studio) | `src/server/GameServer.luau` |
| `MonetizationEvent` | RemoteEvent | Servidor -> Cliente | `src/server/MonetizationServer.luau` |
| `MonetizationCmd` | RemoteEvent | Cliente -> Servidor | `src/server/MonetizationServer.luau` |

- **AetherEvent** (24 ações C→S): `Extrair`, `Vender`, `EvoluirGear`, `ComprarOvo`, `Pet`, `Fusao`, `Rebirth`, `Runa`, `Codigo`, `Presente`, `Roleta`, `Preferencias`, `ResgatarMissao`, `ResgatarMarcoDiario`, `IrSantuarioEter`, `VIPComprado`, `Upgrade`, `LojaAberta`, `LojaAba`, `DispararMeteoro`, `Frenesi`, `BuyBoostPotion`, `ActivateBoostPotion`, `AdminComando`
- **MonetizationCmd** (2 ações C→S): `Simular`, `Comprar`
- **AetherTeste** (28 ações C→S, somente Studio): `seed`, `meteoro`, `pet`, `irPara`, `extrair`, `eter`, `eterQuebrar`, `cristalBase`, `ovo`, `cristais`, `gear`, `evoluir`, `rebirth`, `vip`, `fundir`, `comprarBoost`, `ativarBoost`, `boosts`, `passe`, `estado`, `zonas`, `missoes`, `resgatarMissao`, `liberarZona`, `questSeed`, `questReset`, `adminCheck`, `vipEstado`
- **Sem remote:** `ReplicatedStorage.EterStatus` (Folder com atributos `Ativo`, `Restante`, `Vida`, `MaxVida`, `Zona`).
%% AUTO:END %%

## Regras de uso

- **`AetherEvent` (C->S):** exige `type(acao) == "string"` e jogador carregado; cada ação valida tipos e limites. Alguns handlers usam `extra` (ex.: `Extrair ... extra == true`, `AdminComando`).
- **`AetherNotify` (S->C):** notificações de estado, avisos, anúncios, nível, aberturas, missões, códigos, roleta, combo e admin. Consumido em `src/client/init.client.luau`.
- **`AetherFx` (S->C):** efeitos pontuais (`FloatText`, `Critico`, `Eclosao`, `Evolucao`, `Popup3D`, `EterBuff`, `Alerta`).
- **`MonetizationEvent` / `MonetizationCmd`:** estado de passes/multiplicadores e comandos (`Simular` só em Studio; `Comprar` exige `GamePassId > 0` e não-Studio; handlers `VenderAgora`, `Abrir3x`, `BauVIP` registrados no `GameServer`).
- **`AetherTeste` (RemoteFunction, somente Studio):** API de QA com ações de seed/inspecao; **não exige admin** no handler (risco registrado em [[Seguranca e Anti-Exploit]]).
- **Sem remote:** `ReplicatedStorage.EterStatus` (Folder com atributos `Ativo`, `Restante`, `Vida`, `MaxVida`, `Zona`). Não existem `UnreliableRemoteEvent` nem `BindableEvent` no servidor; há `BindableFunction` local no cliente (`EggHatchController`).

## Ligações

- [[Mapa Servidor (ServerScriptService)]] · [[Seguranca e Anti-Exploit]] · [[DataStore e Persistencia]] · [[MOC - Arquitetura]]
- Contratos: `docs/contracts/RemoteEvents.md`, `docs/contracts/GameLoop.md`, `docs/contracts/Admin.md`, `docs/contracts/MCP.md`.
