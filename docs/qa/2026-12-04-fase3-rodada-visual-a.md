# Rodada Visual A — Fase 3/4 (2026-12-04)

Agente: 08-revisor-qa · Studio em Play por ~2 min · encerrado em **Edit**.
Ferramenta de captura: `Roblox_Studio_screen_capture` (viewport 1600×864).
**Limitação:** `shell` negado neste subagente (`permission.rejected`), então o wrapper
`tools/handoffs/shot.ps1` **não pôde rodar** e o estado F11 **não é verificável**.
MODO DAS 4 FOTOS: `screen_capture-nativo / F11-nao-verificavel` (não é AVISO-studio-sem-F11 comprovado).

## Foto 1 — fase31_planta
- GUI MapaBlueprint desenhado no cliente (302 linhas do handoff).
- Contornos: Z1 circular (24 lados), Z2 hexagonal, Z3 octogonal — ok.
- Anexo VIP ao sul com colo, pontes, 8 satélites (S1–S8), 3 meteoros — ok.
- Rodapé: `[PLANTA OK] 69 pontos · estacoes_separacao_min=39.69 · pontos_separacao_min=19.70 (FusaoZ3 x ObeliscoZ3_2) · jazida_raio=54 · cristais=36 · meteoros=3 · satelites=8 · limites=215 · anexo_vip=ok · validacao=ok`
- Defeito: rótulo `Z1 — Clareira Inicial (circular)` encosta no `Z2 — Vale Esmeralda`.

## Foto 2 — fase32_z1
- Octógono VIP ao sul + colo: ok. Ponte/plataforma ao norte e satélites: ok.
- Defeitos: câmera distante — “arco cívico com 5 estações” e “anel de cristais” não são
  contáveis/legíveis (só se vê a ilha verde com peças pequenas); rótulos de HUD à direita
  ocupam o canto, sem invasão da Hotbar.

## Foto 3 — fase41_altar
- 3 degraus, 4 pilares com capitel, obelisco flutuante e 2 anéis rosa: ok.
- Placa `ALTAR DE REBIRTH` legível (pequena); subtítulo “Rebirth #5 / +400% ouro” minúsculo.
- Defeito: cristal verde em primeiro plano cobre o centro-baixo e o texto “Total Z1”;
  placa encosta na barra de nível superior.

## Foto 4 — fase21_cristal
- Seed `GearTier=1, Nivel=20, Ouro=100000`; 1 golpe: `Cristal_Z1_1` HP `67→51/67`, escala 0.75.
- Billboard: título `Cristal Z1 1 · Comum` legível; `Tier 1+` minúsculo; `HP: 51 / 67` **ilegível**
  (fica atrás da geometria; `AlwaysOnTop=false`, fill 0.76).
- Defeito: barra/HP não legível na foto; enquadramento de 10 studs/6 de altura confirmado.

## HUD
- [HUD OK] sem colisão matemática aparente; CoreGui não aparece na captura (topbar também
  ausente), então a Hotbar não é evidência válida. PlayerList não renderiza em sessão solo.

## Gate
- `selene`/`stylua`/`luau-lsp`/`rojo`: **NÃO EXECUTADOS** (shell bloqueado). BLOQUEADO.

## Output
- `[PLANTA OK] pontos=69 validar=true`
- `[QA] extrair: Cristal_Z1_1 HP 51/67 rar Comum tier 1 escala 0.75`
- `[HP] titulo=Cristal Z1 1 · Comum | tier=Tier 1+ | hp=HP: 51 / 67`
- Sem erro de módulo no Output. Aviso alheio: `ContentId rbxassetid://203785492` (asset externo, não nosso).
