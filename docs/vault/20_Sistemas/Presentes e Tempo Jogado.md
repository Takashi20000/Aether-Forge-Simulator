---
id: presentes-tempo-jogado
tipo: sistema
dominio: gameplay
status: ativo
versao_ref: v263
atualizado_em: 2026-12-22
arquivos_fonte: [src/shared/GameConfig.luau:329-336, src/server/GameServer.luau:1827-1847,3239]
tags: [sistema, gameplay]
---

# Presentes e Tempo Jogado

Fontes: `src/shared/GameConfig.luau:329-336`, `src/server/GameServer.luau:1827-1847,3239`, campo `GiftsColetados` e `sessaoInicio`.

| Tempo de sessao | Recompensa |
|---:|---|
| 60 s | 100 Ouro |
| 180 s | 250 Ouro + 1 Gema |
| 360 s | 500 Ouro + 2 Gemas |
| 600 s | 800 Ouro + 3 Gemas |
| 900 s | 1.200 Ouro + 5 Gemas |
| 1.200 s | 2.000 Ouro + 8 Gemas |

- Sao **6 marcos** por tempo de sessao (relogio comeca no join; nao e tempo total de conta).
- Cada marco pode ser resgatado **1x por conta** (`GiftsColetados` no save).
- Acao de rede: `AetherEvent {acao="Presente", carga=<indice do marco>}`; servidor valida tempo e indice.
- O resgate conta para a missao diaria "resgatar 1 presente" ([[Diario e Colecao]]).

## Ligacoes

- [[Codigos Promocionais]] · [[Diario e Colecao]] · [[MOC - Sistemas de Gameplay]]
