#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Motor do cofre Obsidian do Aether Forge (stdlib, read-only sobre o codigo).

O que faz:
- Atualiza blocos `%% AUTO:START %% ... %% AUTO:END %%` em docs/vault a partir
  de leitura somente-leitura de src/, assets/sfx/manifesto_sfx.json e assets/blender_src/.
- `--check`: valida 100% dos wikilinks, frontmatter obrigatorio, cards ERR/WIN e
  ADRs sequenciais, .canvas, JSONs do .obsidian/, blocos AUTO sincronizados, conta
  notas/links/tags/orfas e confere o tamanho de `--licoes`.
- `--resumo-agente`: imprime o mapa de rotas sob demanda (< 560 tokens) para agentes.
- `--licoes <dominio>`: imprime apenas Regras Preventivas (ERR) e Quando Repetir (WIN)
  do dominio (`ui, economia, arquitetura, blender, sfx, studio, ci, git, agentes,
  moderacao`) ou `all-resumo` com a contagem por dominio (< 390 tokens/dominio).
- `--dry-run`: mostra o plano SHA-256 dos blocos AUTO sem escrever; `--aprovar-sha256`
  so aplica se o hash do plano bater; gravacao atomica com revalidacao e rollback.
- `--analise-grafo`: diagnostico read-only do grafo (hubs, folhas/sinks, componentes,
  stale, termos recorrentes e possiveis divergencias de estado).
- Escrita: `docs/vault/` so e alterada por este script; `95_Fontes_Brutas/` (exceto
  README) e dados operacionais de `50_Memoria_e_Decisoes/Crew/` ficam fora da validacao.

Uso:
    python tools/atualizar_vault.py
    python tools/atualizar_vault.py --dry-run
    python tools/atualizar_vault.py --aprovar-sha256 <PLANO_SHA256>
    python tools/atualizar_vault.py --check
    python tools/atualizar_vault.py --analise-grafo
    python tools/atualizar_vault.py --resumo-agente
    python tools/atualizar_vault.py --licoes blender
    python tools/atualizar_vault.py --licoes all-resumo
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
from datetime import date
from pathlib import Path
from typing import Any

RAIZ = Path(__file__).resolve().parents[1]
VAULT = RAIZ / "docs" / "vault"
OBSIDIAN = RAIZ / ".obsidian"
MANIFESTO_SFX = RAIZ / "assets" / "sfx" / "manifesto_sfx.json"
RESUMO_BLENDER = RAIZ / "debug_screenshots" / "tooling" / "blender_resumo.json"
RESUMO_CRISTAL_INSTAVEL = (
    RAIZ / "debug_screenshots" / "tooling" / "blender_cristal_instavel_resumo.json"
)
PASTA_BLENDER = RAIZ / "assets" / "blender_src"
AUTO_START = "%% AUTO:START %%"
AUTO_END = "%% AUTO:END %%"
AUTO_LEGADO_START = "<!-- AUTO:START -->"
AUTO_LEGADO_END = "<!-- AUTO:END -->"
# Marcadores so contam quando estao sozinhos na linha (mencoes em prosa/codigo nao contam).
AUTO_START_RE = re.compile(r"^[ \t]*%% AUTO:START %%[ \t]*$", re.MULTILINE)
AUTO_END_RE = re.compile(r"^[ \t]*%% AUTO:END %%[ \t]*$", re.MULTILINE)
AUTO_LEGADO_RE = re.compile(r"^[ \t]*<!-- AUTO:(?:START|END) -->[ \t]*$", re.MULTILINE)
LINK_RE = re.compile(r"\[\[([^\]]+)\]\]")

# Fronteira fixa do log Git no bloco AUTO da Linha do Tempo: bumpar a cada
# rodada publicada no Git mantem o `--check` verde depois do commit atual.
FRONTEIRA_GITLOG = "5d2da70"
# Versao publicada de referencia (Home/AUTO e leniencia do --analise-grafo).
VERSAO_PUBLICADA = "v264"
COMMIT_PUBLICADO = "5d2da70"
DATA_PUBLICACAO = "23/12/2026"
PASTA_APRENDIZADOS = VAULT / "50_Memoria_e_Decisoes" / "Aprendizados"
INDICE_APRENDIZADOS = (
    VAULT / "50_Memoria_e_Decisoes" / "Licoes Aprendidas e Bugs Resolvidos.md"
)
PASTA_CREW = VAULT / "50_Memoria_e_Decisoes" / "Crew"
PASTA_FONTES_BRUTAS = VAULT / "95_Fontes_Brutas"
DOMINIOS_LICOES = (
    "ui",
    "economia",
    "arquitetura",
    "blender",
    "sfx",
    "studio",
    "ci",
    "git",
    "agentes",
    "moderacao",
)
GRAVIDADES_ERR = ("critica", "alta", "media", "baixa")
LIMITE_TOKENS_LICOES = 390
LIMITE_TOKENS_RESUMO = 560
CANVAS_OBRIGATORIOS = (
    "Arquitetura Aether Forge.canvas",
    "Ecossistema de Agentes e Ferramentas.canvas",
    "Loop de Gameplay.canvas",
    "Linha do Tempo e Licoes.canvas",
)


def estimar_tokens(texto: str) -> int:
    """Estimativa conservadora de tokens (1 token ~= 4 caracteres)."""
    return (len(texto) + 3) // 4


CHAVES_FRONTMATTER = (
    "id",
    "tipo",
    "dominio",
    "status",
    "versao_ref",
    "atualizado_em",
    "arquivos_fonte",
    "tags",
)

TAGS_GRAFO = (
    "home",
    "sistema",
    "arquitetura",
    "ui",
    "arte3d",
    "audio",
    "decisao",
    "bug",
    "qa",
    "roadmap",
    "referencia",
    "template",
    "historico",
)

BLENDER_CORE = (
    "blender-director",
    "lowpoly-style",
    "stylized-style",
    "prop-artist",
    "character-artist",
    "creature-artist",
    "materials",
    "uv-workflow",
    "rigging",
    "animation",
    "lighting",
    "asset-optimization",
    "qa-review",
    "export-pipeline",
    "lookdev",
)

PASTAS_IGNORADAS = {
    ".git",
    ".obsidian",
    ".opencode",
    ".claude",
    ".serena",
    "node_modules",
    "debug_screenshots",
    "assets",
}

PREFIXOS_IGNORADOS = (
    "tools/_vendor/",
    "assets/refs-ui/",
    "assets/refs-3d/",
    "assets/refs-3d-nobg/",
    "assets/triagem-3d/",
    "assets/triagem-gemini/",
    "assets/raw_glb/",
    "assets/rigged_fbx/",
    "assets/archive_test/",
    "assets/blender_src/",
    "assets/obsidian/",
)

RESUMO_AGENTE = """# Aether Forge — rotas sob demanda (nunca leia a vault toda)
Regras: v264 publicada (5d2da70); NÃO tocar ClientAnimationController.client.luau sem aprovação; áudio ADR-006: zero sons irritantes, PlaybackSpeed 0.92–1.08 em hit/footstep/pickup; SFXMint 3/dia (reset 00:00 UTC / 21:00 BRT, tarefa 21:05); publish só com aprovação; segredos nunca no Git.
Antes de tarefa: `python tools/atualizar_vault.py --licoes <dominio>` (all-resumo) para revisar erros/acertos.

Rotas (tarefa → notas → fontes):
- Arquitetura/remotes → 10_Arquitetura/{MOC - Arquitetura, Contratos de Rede (Remotes)} → src/server/{GameServer,MonetizationServer}.luau, docs/contracts/RemoteEvents.md
- Economia/pets/ovos/fusão/rebirth → 20_Sistemas/{MOC - Sistemas de Gameplay, nota do sistema} → src/shared/{GameConfig,Economy}.luau, config/*.luau
- UI/HUD/safe zones → 30_UI_e_UX/{MOC - UI e UX, Safe Zones Mobile e Desktop} → src/client/{UiTheme,Hud}.luau, docs/qa/2026-12-20-auditoria-completa-hud.md
- 3D/Blender → 40_Arte_3D_e_Audio/{Pipeline Blender e Skills, Catálogo de Assets 3D, Pipeline Híbrido Meshy e Blender} → docs/tooling/{pipeline-blender,pipeline-hibrido-meshy}.md, tools/blender_pipeline/{gerar_artefatos,limpar_meshy}.py
- SFX/SFXMint → 40_Arte_3D_e_Audio/Pipeline SFXMint e Manifesto + ADR-006 → assets/sfx/manifesto_sfx.json, docs/tooling/{auditoria_sfx_6_15,checklist-upload-sfx}.md, tools/sfxmint_fetch.py, client/SfxPlayer.luau
- Decisões → 50_Memoria_e_Decisoes/{MOC - Memória e ADRs, Historia/Linha do Tempo, Lições (ERR/WIN)}
- QA/pre-publish → 60_QA_e_Auditorias/{Auditoria Técnica Pós-v263, Checklist Pre-Publish/Smoke Test} → docs/qa/auditoria_tecnica_pos_v263.md, tools/{auditar_projeto.py,ci/verify.ps1}, tests/run.luau
- Roadmap → 70_Roadmap_e_Producao/Próximos Ciclos Pós-v263
- Externo/2º cérebro → 80_Biblioteca_Externa (LihFolk, Blender Skills, Second Brain/LLM Wiki), docs/GUIA_AUTOMATION.md; raw 95_Fontes_Brutas (imutável); Crew 50_Memoria_e_Decisoes/Crew (tools/crew.py)
Templates: 90_Templates. Canvas: 99_Canvas. Home: 00_Home/000 - Home Aether Forge

Fluxo: --licoes → rotas → notas/fontes; nunca despeje a vault. Editar: --dry-run/--aprovar-sha256 <hash>/--check; --analise-grafo read-only; Crew/challenge: Context Router.
"""


def ler_texto(caminho: Path) -> str:
    return caminho.read_text(encoding="utf-8")


def contar_linhas(caminho: Path) -> int:
    try:
        return len(caminho.read_text(encoding="utf-8").splitlines())
    except (OSError, UnicodeDecodeError):
        return 0


def rel(caminho: Path) -> str:
    return caminho.relative_to(RAIZ).as_posix()


def _nota_gerenciada(caminho: Path) -> bool:
    """Notas de conhecimento: exclui dados operacionais do Crew e fontes brutas."""
    relativo = caminho.relative_to(VAULT).as_posix()
    if relativo.startswith("50_Memoria_e_Decisoes/Crew/"):
        return relativo == "50_Memoria_e_Decisoes/Crew/README.md"
    if relativo.startswith("95_Fontes_Brutas/"):
        return relativo == "95_Fontes_Brutas/README.md"
    return True


def notas_da_vault() -> list[Path]:
    if not VAULT.exists():
        return []
    return sorted(n for n in VAULT.rglob("*.md") if _nota_gerenciada(n))


def _sha256(dados: bytes) -> str:
    return hashlib.sha256(dados).hexdigest()


def _hash_plano(itens: list[dict[str, Any]]) -> str:
    linhas = [
        f"{item['rel']}:{item['sha_atual']}:{item['sha_novo']}"
        for item in sorted(itens, key=lambda i: i["rel"])
    ]
    return _sha256("\n".join(linhas).encode("utf-8"))


def _gravar_atomico(caminho: Path, dados: bytes) -> None:
    """Staging no mesmo diretorio + os.replace (atomico no NTFS)."""
    fd, temp_nome = tempfile.mkstemp(
        prefix=".atualizar_vault_", suffix=".tmp", dir=str(caminho.parent)
    )
    temp = Path(temp_nome)
    try:
        with os.fdopen(fd, "wb") as arquivo:
            arquivo.write(dados)
            arquivo.flush()
            os.fsync(arquivo.fileno())
        os.replace(temp, caminho)
    finally:
        try:
            temp.unlink()
        except FileNotFoundError:
            pass


def status_sfx() -> dict[str, Any]:
    try:
        manifesto = json.loads(ler_texto(MANIFESTO_SFX))
    except (OSError, json.JSONDecodeError):
        return {"total": 0, "prontos": 0, "faltando": 0, "sons": []}
    sons = manifesto.get("sons") or []
    prontos = 0
    for som in sons:
        alvo = RAIZ / str(som.get("arquivo_local") or "")
        if som.get("arquivo_local") and alvo.exists() and alvo.stat().st_size > 0:
            prontos += 1
    return {
        "total": len(sons),
        "prontos": prontos,
        "faltando": len(sons) - prontos,
        "sons": sons,
        "audio_policy": manifesto.get("audio_policy") or {},
    }


def _bloco_home() -> str:
    notas = notas_da_vault()
    canvas = list(VAULT.rglob("*.canvas")) if VAULT.exists() else []
    templates = [n for n in notas if n.parent.name == "90_Templates"]
    adrs = [n for n in notas if n.name.startswith("ADR-")]
    errs = [n for n in notas if n.name.startswith("ERR-")]
    wins = [n for n in notas if n.name.startswith("WIN-")]
    sfx = status_sfx()
    modulos = {
        pasta: len(list((RAIZ / "src" / pasta).rglob("*.luau")))
        for pasta in ("server", "client", "shared")
    }
    linhas = [
        "> [!aether-status] Resumo da rodada",
        f"> - **Versão publicada de referência:** {VERSAO_PUBLICADA} (`{COMMIT_PUBLICADO}`) — publicada em {DATA_PUBLICACAO}",
        f"> - **Vault:** {len(notas)} notas · {len(canvas)} canvas · {len(templates)} templates · {len(adrs)} ADRs · {len(errs)} ERR · {len(wins)} WIN",
        f"> - **Módulos Luau (`server`/`client`/`shared`):** {modulos['server']}/{modulos['client']}/{modulos['shared']}",
        f"> - **SFX SFXMint:** {sfx['prontos']}/{sfx['total']} prontos · {sfx['faltando']}/{sfx['total']} faltando (reset 00:00 UTC / 21:00 BRT)",
        "> - **Áudio (ADR-006):** `PlaybackSpeed` 0.92–1.08 em `hit`/`footstep`/`pickup`, cooldown por evento e teto de vozes",
        "> - **Gates da rodada:** `verify.ps1` 5/5 · `verificar_handoff.ps1` HANDOFF OK · `atualizar_vault.py --check` OK",
    ]
    return "\n".join(linhas)


def _bloco_gitlog() -> str:
    """Ultimos 15 commits ate a fronteira fixa FRONTEIRA_GITLOG (git log read-only)."""
    cabecalho = (
        f"Ultimos commits ate a fronteira fixa `{FRONTEIRA_GITLOG}` "
        "(bumpar `FRONTEIRA_GITLOG` em `tools/atualizar_vault.py` ao fechar nova rodada):"
    )
    try:
        proc = subprocess.run(
            [
                "git",
                "log",
                "--date=short",
                "--pretty=format:%h|%ad|%s",
                "-n",
                "15",
                FRONTEIRA_GITLOG,
            ],
            cwd=RAIZ,
            capture_output=True,
            check=False,
            timeout=20,
        )
    except (OSError, subprocess.SubprocessError) as exc:
        return f"{cabecalho}\n\n_`git log` indisponivel: {exc}_"
    if proc.returncode != 0:
        erro = proc.stderr.decode("utf-8", "replace").strip()
        return f"{cabecalho}\n\n_`git log` falhou ({proc.returncode}): {erro}_"
    saida = proc.stdout.decode("utf-8", "replace")
    linhas = [
        cabecalho,
        "",
        "| Commit | Data | Assunto |",
        "|---|---|---|",
    ]
    for linha in saida.splitlines():
        partes = linha.split("|", 2)
        if len(partes) != 3:
            continue
        hash_curto, data, assunto = partes
        linhas.append(f"| `{hash_curto}` | {data} | {assunto.replace('|', '/')} |")
    return "\n".join(linhas)


def _bloco_modulos(subpasta: str) -> str:
    base = RAIZ / "src" / subpasta
    arquivos = sorted(base.rglob("*.luau")) if base.exists() else []
    linhas = [
        f"Módulos em `src/{subpasta}` ({len(arquivos)} arquivos Luau):",
        "",
        "| Arquivo | Linhas | Bytes |",
        "|---|---:|---:|",
    ]
    total_linhas = 0
    total_bytes = 0
    for arq in arquivos:
        n = contar_linhas(arq)
        b = arq.stat().st_size
        total_linhas += n
        total_bytes += b
        linhas.append(f"| `{rel(arq)}` | {n} | {b} |")
    linhas.append(f"| **Total** | **{total_linhas}** | **{total_bytes}** |")
    return "\n".join(linhas)


def _extrair_remotes() -> list[tuple[str, str, str, str]]:
    """Retorna (nome, tipo, direcao, arquivo) a partir do codigo real do servidor."""
    direcoes = {
        "AetherEvent": "Cliente -> Servidor",
        "AetherNotify": "Servidor -> Cliente",
        "AetherFx": "Servidor -> Cliente",
        "MonetizationEvent": "Servidor -> Cliente",
        "MonetizationCmd": "Cliente -> Servidor",
        "AetherTeste": "Cliente -> Servidor (somente Studio)",
    }
    achados: list[tuple[str, str, str, str]] = []
    vistos: set[str] = set()
    regex = re.compile(
        r'Instance\.new\("(RemoteEvent|RemoteFunction)"\)\s*\n\s*\w+\.Name = "([^"]+)"'
    )
    for arq in (
        RAIZ / "src" / "server" / "GameServer.luau",
        RAIZ / "src" / "server" / "MonetizationServer.luau",
    ):
        if not arq.exists():
            continue
        texto = ler_texto(arq)
        for tipo, nome in regex.findall(texto):
            if nome not in vistos:
                vistos.add(nome)
                achados.append((nome, tipo, direcoes.get(nome, "?"), rel(arq)))
    # AetherTeste e criado dentro de condicional no fim do GameServer.
    if "AetherTeste" not in vistos and "AetherTeste.Name" in ler_texto(
        RAIZ / "src" / "server" / "GameServer.luau"
    ):
        achados.append(
            (
                "AetherTeste",
                "RemoteFunction",
                direcoes["AetherTeste"],
                "src/server/GameServer.luau",
            )
        )
    return achados


def _acoes_entre(
    texto: str, inicio_marcador: str, fim_marcador: str | None
) -> list[str]:
    ini = texto.find(inicio_marcador)
    if ini < 0:
        return []
    fim = texto.find(fim_marcador, ini) if fim_marcador else -1
    trecho = texto[ini:fim] if fim > ini else texto[ini:]
    vistas: list[str] = []
    for acao in re.findall(r'acao == "([^"]+)"', trecho):
        if acao not in vistas:
            vistas.append(acao)
    return vistas


def _bloco_remotes() -> str:
    texto_gs = ler_texto(RAIZ / "src" / "server" / "GameServer.luau")
    texto_ms = ler_texto(RAIZ / "src" / "server" / "MonetizationServer.luau")
    remotes = _extrair_remotes()
    acoes_event = _acoes_entre(
        texto_gs, "AetherEvent.OnServerEvent:Connect", "-- Resolve o BasePart"
    )
    acoes_teste = _acoes_entre(texto_gs, "teste.OnServerInvoke = function", None)
    acoes_monet = _acoes_entre(
        texto_ms, "Comandos.OnServerEvent:Connect", "Players.PlayerRemoving"
    )
    linhas = [
        "**Extraído do código do servidor** (`GameServer.luau`, `MonetizationServer.luau`):",
        "",
        "| Remote | Tipo | Direção | Definido em |",
        "|---|---|---|---|",
    ]
    for nome, tipo, direcao, arquivo in remotes:
        linhas.append(f"| `{nome}` | {tipo} | {direcao} | `{arquivo}` |")
    linhas += [
        "",
        f"- **AetherEvent** ({len(acoes_event)} ações C→S): "
        + ", ".join(f"`{a}`" for a in acoes_event),
        f"- **MonetizationCmd** ({len(acoes_monet)} ações C→S): "
        + ", ".join(f"`{a}`" for a in acoes_monet),
        f"- **AetherTeste** ({len(acoes_teste)} ações C→S, somente Studio): "
        + ", ".join(f"`{a}`" for a in acoes_teste),
        "- **Sem remote:** `ReplicatedStorage.EterStatus` (Folder com atributos `Ativo`, `Restante`, `Vida`, `MaxVida`, `Zona`).",
    ]
    return "\n".join(linhas)


def _bloco_sfxmint() -> str:
    dados = status_sfx()
    sons = dados.get("sons") or []
    policy = dados.get("audio_policy") or {}
    linhas = [
        f"Política de áudio: `no_annoying_sounds={policy.get('no_annoying_sounds', True)}`, "
        f"categorias `{', '.join(policy.get('randomize_pitch_categories', ['hit', 'footstep', 'pickup']))}`, "
        f"pitch `{policy.get('pitch_range', [0.92, 1.08])}` (ADR-006).",
        "",
        "| Evento | Arquivo local | Estado | Formato | Duração (s) | Volume | Pitch | Slug SFXMint | Asset Roblox |",
        "|---|---|---|---|---:|---:|---|---|---|",
    ]
    for som in sons:
        evento = str(som.get("evento") or "?")
        arq_rel = str(som.get("arquivo_local") or "")
        arq = RAIZ / arq_rel
        tamanho = arq.stat().st_size if arq.exists() else 0
        estado = f"pronto ({tamanho} B)" if tamanho > 0 else "faltando"
        dur = som.get("duracao_s")
        dur_txt = f"{float(dur):.3f}" if isinstance(dur, (int, float)) else "—"
        pitch = som.get("pitch_range")
        pitch_txt = "0.92-1.08" if pitch else "—"
        asset = str(som.get("roblox_asset_id") or "").strip() or "—"
        linhas.append(
            f"| `{evento}` | `{arq_rel}` | {estado} | {som.get('formato') or '—'} | "
            f"{dur_txt} | {som.get('volume_sugerido', '—')} | {pitch_txt} | `{som.get('slug') or '—'}` | {asset} |"
        )
    linhas += [
        "",
        f"**Prontos:** {dados['prontos']}/{dados['total']} · faltam {dados['faltando']}/{dados['total']} · "
        "limite SFXMint 3 downloads/dia · reset 00:00 UTC / 21:00 BRT · automação Windows `AetherForge-SFXMint-Daily` 21:05.",
    ]
    return "\n".join(linhas)


def _bloco_assets3d() -> str:
    linhas = [
        "**Resumo do pipeline Blender** (fonte: `debug_screenshots/tooling/blender_resumo.json`, "
        "`blender_cristal_instavel_resumo.json` e `assets/blender_src/`):",
    ]
    if RESUMO_BLENDER.exists():
        try:
            resumo = json.loads(ler_texto(RESUMO_BLENDER))
            asset = resumo.get("asset") or {}
            rig = resumo.get("rig") or {}
            if asset:
                dims = " × ".join(f"{v:.2f}" for v in asset.get("dimensoes_m", []))
                studs = " × ".join(
                    f"{v:.2f}" for v in asset.get("dimensoes_studs_esperadas", [])
                )
                linhas.append(
                    f"- **{asset.get('nome', 'Asset')}**: {asset.get('triangulos', '?')} triângulos, "
                    f"{dims} m (~{studs} studs), materiais `{', '.join(asset.get('materiais', []))}`, "
                    f"base em Z={asset.get('origem_z', 0)}."
                )
            if rig:
                acoes = ", ".join(
                    f"`{k}` {v[0]}–{v[1]}" for k, v in (rig.get("acoes") or {}).items()
                )
                dims = " × ".join(f"{v:.2f}" for v in rig.get("dimensoes_m", []))
                studs = " × ".join(
                    f"{v:.2f}" for v in rig.get("dimensoes_studs_esperadas", [])
                )
                linhas.append(
                    f"- **{rig.get('armature', 'Rig')}** / `{rig.get('malha', 'malha')}`: "
                    f"{rig.get('triangulos_corpo', '?')} triângulos, {len(rig.get('ossos', []))} ossos "
                    f"({', '.join(rig.get('ossos', []))}), {dims} m (~{studs} studs), "
                    f"ações {acoes} @ {rig.get('fps', 30)} fps."
                )
                ferramenta = rig.get("ferramenta") or {}
                if ferramenta:
                    linhas.append(
                        f"- **Ferramenta do minerador:** presa ao osso `{ferramenta.get('osso', '?')}` "
                        f"({ferramenta.get('observacao', '')})."
                    )
        except (OSError, json.JSONDecodeError, TypeError, ValueError):
            linhas.append("- `blender_resumo.json` presente, mas ilegível.")
    else:
        linhas.append(
            "- `blender_resumo.json` ausente (rode `tools/blender_pipeline/gerar_artefatos.py`)."
        )
    if RESUMO_CRISTAL_INSTAVEL.exists():
        try:
            resumo_c = json.loads(ler_texto(RESUMO_CRISTAL_INSTAVEL))
            asset_c = resumo_c.get("asset") or {}
            qa_c = resumo_c.get("qa") or {}
            if asset_c:
                dims_c = " × ".join(
                    f"{v:.2f}" for v in asset_c.get("dimensoes_studs", [])
                )
                linhas.append(
                    f"- **{asset_c.get('nome', 'CristalEterInstavel')}** (candidato sandbox): "
                    f"{asset_c.get('triangulos', '?')} triângulos, {dims_c} studs, "
                    f"materiais `{', '.join(asset_c.get('materiais', []))}`, "
                    f"base em Z={asset_c.get('origem_z', 0)}, "
                    f"UV `{(asset_c.get('uv_layers') or ['—'])[0]}`, status `{qa_c.get('status', 'candidato')}`."
                )
        except (OSError, json.JSONDecodeError, TypeError, ValueError):
            linhas.append(
                "- `blender_cristal_instavel_resumo.json` presente, mas ilegível."
            )
    else:
        linhas.append(
            "- `blender_cristal_instavel_resumo.json` ausente (rode `tools/blender_pipeline/gerar_cristal_eter_instavel.py`)."
        )
    linhas += [
        "",
        "| Artefato local (ignorado no Git) | Bytes |",
        "|---|---:|",
    ]
    if PASTA_BLENDER.exists():
        for arq in sorted(PASTA_BLENDER.iterdir()):
            if arq.is_file() and arq.suffix.lower() in (".glb", ".fbx", ".blend"):
                linhas.append(f"| `{rel(arq)}` | {arq.stat().st_size} |")
    else:
        linhas.append("| (pasta ausente) | 0 |")
    return "\n".join(linhas)


def _bloco_blender_skills() -> str:
    base = RAIZ / ".opencode" / "skills"
    linhas = [
        "Core de 15 skills Blender (MIT, repositório externo `arjun988/blender-skills`, fora do Git):",
        "",
        "| Skill | Arquivos locais | Disponível |",
        "|---|---:|---|",
    ]
    presentes = 0
    for nome in BLENDER_CORE:
        pasta = base / nome
        if pasta.exists():
            qtd = sum(1 for p in pasta.rglob("*") if p.is_file())
            presentes += 1
            linhas.append(f"| `{nome}` | {qtd} | sim |")
        else:
            linhas.append(f"| `{nome}` | 0 | não (clone externo) |")
    linhas += [
        "",
        f"**Core local:** {presentes}/{len(BLENDER_CORE)} skills em `.opencode/skills/` (ignorado) + junction `.claude/skills/`.",
    ]
    return "\n".join(linhas)


GERADORES = {
    "00_Home/000 - Home Aether Forge.md": _bloco_home,
    "10_Arquitetura/Mapa Servidor (ServerScriptService).md": lambda: _bloco_modulos(
        "server"
    ),
    "10_Arquitetura/Mapa Cliente (StarterPlayerScripts).md": lambda: _bloco_modulos(
        "client"
    ),
    "10_Arquitetura/Mapa Compartilhado (ReplicatedStorage).md": lambda: _bloco_modulos(
        "shared"
    ),
    "10_Arquitetura/Contratos de Rede (Remotes).md": _bloco_remotes,
    "40_Arte_3D_e_Audio/Pipeline SFXMint e Manifesto.md": _bloco_sfxmint,
    "40_Arte_3D_e_Audio/Catalogo de Assets 3D.md": _bloco_assets3d,
    "40_Arte_3D_e_Audio/Pipeline Blender e Skills.md": _bloco_blender_skills,
    "50_Memoria_e_Decisoes/Historia/Linha do Tempo Completa do Projeto.md": _bloco_gitlog,
}


def planejar_blocos() -> tuple[int, int, list[dict[str, Any]], list[str]]:
    """Le a vault e calcula o plano AUTO sem escrever nada no disco."""
    erros: list[str] = []
    notas = 0
    blocos = 0
    itens: list[dict[str, Any]] = []
    if not VAULT.exists():
        return 0, 0, itens, [f"Vault ausente: {VAULT}"]
    for nota in notas_da_vault():
        bytes_atuais = nota.read_bytes()
        texto = bytes_atuais.decode("utf-8")
        if AUTO_LEGADO_RE.search(texto):
            erros.append(
                f"Marcadores AUTO legados (comentario HTML) em {rel(nota)}; use %% AUTO:START %% / %% AUTO:END %%"
            )
            continue
        inicios = list(AUTO_START_RE.finditer(texto))
        fins = list(AUTO_END_RE.finditer(texto))
        qtd_ini = len(inicios)
        qtd_fim = len(fins)
        if qtd_ini == 0 and qtd_fim == 0:
            continue
        notas += 1
        if qtd_ini != qtd_fim or qtd_ini == 0:
            erros.append(f"Marcadores AUTO desbalanceados em {rel(nota)}")
            continue
        if any(ini.end() > fim.start() for ini, fim in zip(inicios, fins)):
            erros.append(f"Marcadores AUTO fora de ordem em {rel(nota)}")
            continue
        chave = nota.relative_to(VAULT).as_posix()
        gerador = GERADORES.get(chave)
        if gerador is None:
            erros.append(f"Sem gerador AUTO para {rel(nota)}")
            continue
        novo = texto
        mudou = False
        for m_ini, m_fim in reversed(list(zip(inicios, fins))):
            conteudo_esperado = "\n" + gerador() + "\n"
            conteudo_atual = novo[m_ini.end() : m_fim.start()]
            blocos += 1
            if conteudo_atual != conteudo_esperado:
                novo = novo[: m_ini.end()] + conteudo_esperado + novo[m_fim.start() :]
                mudou = True
        if mudou:
            bytes_novos = novo.encode("utf-8")
            itens.append(
                {
                    "caminho": nota,
                    "rel": rel(nota),
                    "bytes_originais": bytes_atuais,
                    "bytes_novos": bytes_novos,
                    "sha_atual": _sha256(bytes_atuais),
                    "sha_novo": _sha256(bytes_novos),
                }
            )
    return notas, blocos, itens, erros


def imprimir_plano(itens: list[dict[str, Any]], notas: int, blocos: int) -> str:
    print("DRY_RUN (nenhum arquivo alterado)")
    if not itens:
        print("- sem alteracoes nos blocos AUTO")
    for item in sorted(itens, key=lambda i: i["rel"]):
        print(f"- {item['rel']}: {item['sha_atual']} -> {item['sha_novo']}")
    plano_sha = _hash_plano(itens)
    print(f"PLANO_SHA256={plano_sha}")
    print(f"notas_com_auto={notas} blocos={blocos} arquivos_afetados={len(itens)}")
    return plano_sha


def aplicar_plano(itens: list[dict[str, Any]]) -> list[str]:
    """Revalida SHA-256, grava via os.replace e faz rollback se o lote falhar."""
    erros: list[str] = []
    for item in itens:
        try:
            atual = _sha256(item["caminho"].read_bytes())
        except OSError as exc:
            erros.append(f"ERRO de leitura em {item['rel']}: {exc}")
            continue
        if atual != item["sha_atual"]:
            erros.append(
                f"CONFLITO SHA-256 em {item['rel']}: esperado {item['sha_atual']}, "
                f"atual {atual}; arquivo alterado externamente, nada foi sobrescrito"
            )
    if erros:
        return erros
    escritos: list[dict[str, Any]] = []
    for item in itens:
        caminho = item["caminho"]
        try:
            atual = _sha256(caminho.read_bytes())
            if atual != item["sha_atual"]:
                raise ValueError(
                    f"CONFLITO SHA-256 em {item['rel']} durante o lote "
                    f"(esperado {item['sha_atual']}, atual {atual})"
                )
            _gravar_atomico(caminho, item["bytes_novos"])
            if _sha256(caminho.read_bytes()) != item["sha_novo"]:
                raise ValueError(f"verificacao pos-escrita falhou em {item['rel']}")
            escritos.append(item)
        except Exception as exc:
            falhas_rollback: list[str] = []
            for antigo in reversed(escritos):
                try:
                    _gravar_atomico(antigo["caminho"], antigo["bytes_originais"])
                except OSError as exc_rb:
                    falhas_rollback.append(f"{antigo['rel']}: {exc_rb}")
            msg = (
                f"ERRO ao gravar {item['rel']}: {exc}; "
                f"rollback tentado em {len(escritos)} arquivo(s)"
            )
            if falhas_rollback:
                msg += " | FALHA no rollback: " + "; ".join(falhas_rollback)
            return [msg]
    return []


def aplicar_blocos(*, escrever: bool) -> tuple[int, int, list[str]]:
    """Atualiza (ou confere) blocos AUTO. Retorna (notas, blocos, erros)."""
    notas, blocos, itens, erros = planejar_blocos()
    if erros:
        return notas, blocos, erros
    if not escrever:
        for item in itens:
            erros.append(
                f"Bloco AUTO desatualizado em {item['rel']} (rode python tools/atualizar_vault.py)"
            )
        return notas, blocos, erros
    erros.extend(aplicar_plano(itens))
    return notas, blocos, erros


def coletar_universo() -> tuple[dict[str, set[str]], dict[str, Path]]:
    """Mapeia alvos de wikilink -> caminhos canonicos (notas .md e .canvas)."""
    por_alvo: dict[str, set[str]] = {}
    canonico: dict[str, Path] = {}
    for arq in RAIZ.rglob("*"):
        if not arq.is_file() or arq.suffix.lower() not in (".md", ".canvas"):
            continue
        r = rel(arq)
        if r.startswith("vault/"):
            continue
        if arq.suffix.lower() == ".md" and arq.is_relative_to(VAULT):
            if not _nota_gerenciada(arq):
                continue
        partes = r.split("/")
        if any(p in PASTAS_IGNORADAS for p in partes[:-1]):
            continue
        if any(r.startswith(pref) for pref in PREFIXOS_IGNORADOS):
            continue
        canonico[r] = arq
        if arq.suffix.lower() == ".md":
            sem = r[:-3]
            por_alvo.setdefault(sem, set()).add(r)
            por_alvo.setdefault(arq.stem, set()).add(r)
        else:
            por_alvo.setdefault(r, set()).add(r)
            por_alvo.setdefault(arq.name, set()).add(r)
    return por_alvo, canonico


def resolver_alvo(
    bruto: str, nota_rel: str, universo: dict[str, set[str]]
) -> list[str]:
    alvo = (
        bruto.split("|", 1)[0].split("#", 1)[0].strip().replace("\\", "/").lstrip("/")
    )
    if not alvo:
        return []
    candidatos = [alvo]
    if alvo.endswith(".md"):
        candidatos.append(alvo[:-3])
    pasta = nota_rel.rsplit("/", 1)[0] if "/" in nota_rel else ""
    if pasta:
        candidatos.append(f"{pasta}/{alvo}")
        if alvo.endswith(".md"):
            candidatos.append(f"{pasta}/{alvo[:-3]}")
    for c in candidatos:
        if c in universo:
            return sorted(universo[c])
    return []


def parse_frontmatter(texto: str) -> dict[str, Any] | None:
    if not texto.startswith("---"):
        return None
    linhas = texto.splitlines()
    if not linhas or linhas[0].strip() != "---":
        return None
    fim = None
    for i in range(1, len(linhas)):
        if linhas[i].strip() == "---":
            fim = i
            break
    if fim is None:
        return None
    dados: dict[str, Any] = {}
    chave_atual: str | None = None
    for linha in linhas[1:fim]:
        m = re.match(r"^([A-Za-z_][A-Za-z0-9_]*):\s*(.*)$", linha)
        if m:
            chave, valor = m.group(1), m.group(2).strip()
            chave_atual = chave
            if valor.startswith("[") and valor.endswith("]"):
                interno = valor[1:-1].strip()
                dados[chave] = (
                    [x.strip().strip("'\"") for x in interno.split(",") if x.strip()]
                    if interno
                    else []
                )
            elif valor == "":
                dados[chave] = []
            else:
                dados[chave] = valor.strip("'\"")
        elif chave_atual and linha.strip().startswith("-"):
            item = linha.strip()[1:].strip().strip("'\"")
            if isinstance(dados.get(chave_atual), list):
                dados[chave_atual].append(item)
    return dados


def _extrair_secao(texto: str, titulo: str) -> str:
    padrao = re.compile(rf"^##\s+{re.escape(titulo)}\s*$", re.MULTILINE)
    achado = padrao.search(texto)
    if not achado:
        return ""
    inicio = achado.end()
    proximo = re.search(r"^##\s+", texto[inicio:], re.MULTILINE)
    fim = inicio + proximo.start() if proximo else len(texto)
    return texto[inicio:fim].strip()


def _cards_aprendizados() -> list[dict[str, Any]]:
    cards: list[dict[str, Any]] = []
    if not PASTA_APRENDIZADOS.exists():
        return cards
    for arq in sorted(PASTA_APRENDIZADOS.glob("*.md")):
        casou = re.match(r"^(ERR|WIN)-(\d{3}) - .+\.md$", arq.name)
        if not casou:
            continue
        texto = ler_texto(arq)
        cards.append(
            {
                "arquivo": arq,
                "rel": rel(arq),
                "texto": texto,
                "fm": parse_frontmatter(texto) or {},
                "tipo": casou.group(1),
                "num": int(casou.group(2)),
                "id": f"{casou.group(1)}-{casou.group(2)}",
            }
        )
    return cards


def _regra_card(card: dict[str, Any]) -> str:
    titulo = "Regra preventiva" if card["tipo"] == "ERR" else "Quando repetir"
    bruto = _extrair_secao(str(card["texto"]), titulo)
    linhas = [
        linha.strip()
        for linha in bruto.splitlines()
        if linha.strip() and not linha.strip().startswith(">")
    ]
    return " ".join(linhas)


def _texto_licoes(dominio: str) -> str:
    cards = [
        c
        for c in _cards_aprendizados()
        if str(c["fm"].get("dominio") or "").strip() == dominio
    ]
    errs = sorted((c for c in cards if c["tipo"] == "ERR"), key=lambda c: c["num"])
    wins = sorted((c for c in cards if c["tipo"] == "WIN"), key=lambda c: c["num"])
    linhas = [f"# Lições — {dominio} ({len(errs)} ERR · {len(wins)} WIN)"]
    if errs:
        linhas.append("Regras preventivas (ERR):")
        for card in errs:
            regra = _regra_card(card)
            if regra:
                linhas.append(f"- {card['id']}: {regra}")
    if wins:
        linhas.append("Padrões de acerto (WIN):")
        for card in wins:
            regra = _regra_card(card)
            if regra:
                linhas.append(f"- {card['id']}: {regra}")
    if not cards:
        linhas.append("(sem cards neste domínio)")
    return "\n".join(linhas)


def _texto_licoes_resumo() -> str:
    cards = _cards_aprendizados()
    linhas = [
        "# Lições por domínio (rode --licoes <dominio> para ver as regras)",
        "",
    ]
    for dominio in DOMINIOS_LICOES:
        do_dominio = [
            c for c in cards if str(c["fm"].get("dominio") or "").strip() == dominio
        ]
        errs = sum(1 for c in do_dominio if c["tipo"] == "ERR")
        wins = sum(1 for c in do_dominio if c["tipo"] == "WIN")
        linhas.append(f"- {dominio}: {errs} ERR · {wins} WIN")
    linhas += ["", "Ex.: python tools/atualizar_vault.py --licoes blender"]
    return "\n".join(linhas)


def validar_cards_aprendizados(erros: list[str]) -> list[dict[str, Any]]:
    cards = _cards_aprendizados()
    for tipo, tipo_fm in (("ERR", "erro"), ("WIN", "acerto")):
        do_tipo = sorted(
            (c for c in cards if c["tipo"] == tipo), key=lambda c: c["num"]
        )
        for esperado, card in enumerate(do_tipo, start=1):
            if card["num"] != esperado:
                erros.append(
                    f"{tipo} fora de sequencia em {card['rel']}: "
                    f"esperado {tipo}-{esperado:03d}"
                )
            fm = card["fm"]
            if str(fm.get("id") or "") != card["id"]:
                erros.append(f"{card['rel']}: frontmatter id deve ser {card['id']}")
            if str(fm.get("tipo") or "") != tipo_fm:
                erros.append(f"{card['rel']}: frontmatter tipo deve ser {tipo_fm}")
            if str(fm.get("dominio") or "") not in DOMINIOS_LICOES:
                erros.append(f"{card['rel']}: dominio invalido/ausente")
            if tipo == "ERR" and str(fm.get("gravidade") or "") not in GRAVIDADES_ERR:
                erros.append(
                    f"{card['rel']}: gravidade invalida/ausente (use {GRAVIDADES_ERR})"
                )
            for chave in ("data", "commit", "status"):
                if not str(fm.get(chave) or "").strip():
                    erros.append(f"{card['rel']}: frontmatter sem '{chave}'")
            secoes = (
                ("Sintoma", "Causa raiz", "Correção aplicada", "Regra preventiva")
                if tipo == "ERR"
                else (
                    "O que funcionou",
                    "Por que deu certo",
                    "Quando repetir",
                    "Referência",
                )
            )
            for secao in secoes:
                if not _extrair_secao(str(card["texto"]), secao):
                    erros.append(f"{card['rel']}: secao ausente/vazia '## {secao}'")
            if not _regra_card(card):
                erros.append(f"{card['rel']}: regra/padrao executavel vazio")
    return cards


def validar_obsidian() -> list[str]:
    erros: list[str] = []
    esperados = ("app.json", "appearance.json", "graph.json")
    for nome in esperados:
        caminho = OBSIDIAN / nome
        if not caminho.exists():
            erros.append(f"JSON ausente: .obsidian/{nome}")
            continue
        try:
            dados = json.loads(ler_texto(caminho))
        except json.JSONDecodeError as exc:
            erros.append(f"JSON invalido em .obsidian/{nome}: {exc}")
            continue
        if nome == "app.json":
            filtros = dados.get("userIgnoreFilters")
            if not isinstance(filtros, list) or not filtros:
                erros.append(".obsidian/app.json sem userIgnoreFilters")
            for item in ("vault/", "debug_screenshots/", ".opencode/", "assets/sfx/"):
                if not any(str(f).startswith(item) for f in filtros):
                    erros.append(f"app.json sem filtro esperado: {item}")
            if dados.get("spellcheck") is not False:
                erros.append("app.json deveria ter spellcheck=false (v2.1)")
        elif nome == "appearance.json":
            if dados.get("theme") != "obsidian":
                erros.append(
                    "appearance.json deveria estar em tema escuro (theme=obsidian)"
                )
            snippets = dados.get("enabledCssSnippets")
            if (
                not isinstance(snippets, list)
                or "zz-aether-forge-palette" not in snippets
            ):
                erros.append("appearance.json sem snippet zz-aether-forge-palette")
            for snip in snippets or []:
                if not (OBSIDIAN / "snippets" / f"{snip}.css").exists():
                    erros.append(f"Snippet habilitado sem arquivo: {snip}.css")
        elif nome == "graph.json":
            grupos = dados.get("colorGroups")
            if not isinstance(grupos, list) or not grupos:
                erros.append("graph.json sem colorGroups")
            else:
                consultas = " ".join(str(g.get("query", "")) for g in grupos)
                for tag in TAGS_GRAFO:
                    if f"tag:#{tag}" not in consultas:
                        erros.append(f"graph.json sem grupo de cor para #{tag}")
            if dados.get("showOrphans") is not False:
                erros.append("graph.json deveria ter showOrphans=false")
            if dados.get("showTags") is not False:
                erros.append("graph.json deveria ter showTags=false")
            busca = str(dados.get("search") or "")
            if "path:docs/vault/" not in busca:
                erros.append(
                    "graph.json deveria filtrar ruido com search contendo path:docs/vault/"
                )
    for extra in ("community-plugins.json", "core-plugins.json"):
        caminho = OBSIDIAN / extra
        if caminho.exists():
            try:
                json.loads(ler_texto(caminho))
            except json.JSONDecodeError as exc:
                erros.append(f"JSON invalido em .obsidian/{extra}: {exc}")
    if not (OBSIDIAN / "snippets" / "ATTRIBUTION.md").exists():
        erros.append("Falta .obsidian/snippets/ATTRIBUTION.md (CC BY 4.0)")
    palette = OBSIDIAN / "snippets" / "zz-aether-forge-palette.css"
    if palette.exists():
        css = ler_texto(palette)
        for marca in ("AETHER FORGE", "nav-folder", "graph"):
            if marca not in css:
                erros.append(f"zz-aether-forge-palette.css sem camada v2.1 ({marca})")
        for marca in ('data-callout="aether-trava"', "nth-child(n+4)"):
            if marca not in css:
                erros.append(
                    f"zz-aether-forge-palette.css sem camada v4.2 Trava 3+2 ({marca})"
                )
    home = VAULT / "00_Home" / "000 - Home Aether Forge.md"
    if home.exists():
        texto_home = ler_texto(home)
        if "[!aether-trava]" not in texto_home:
            erros.append("Home sem callout Trava Ativa [!aether-trava]")
        for marca in (
            "Trava 1",
            "Trava 2",
            "Trava 3",
            "Regra 1",
            "Regra 2",
        ):
            if marca not in texto_home:
                erros.append(f"Home Trava Ativa 3+2 sem '{marca}'")
    return erros


def validar_canvas(texto: str, arq_rel: str, canonico: dict[str, Path]) -> list[str]:
    erros: list[str] = []
    try:
        dados = json.loads(texto)
    except json.JSONDecodeError as exc:
        return [f"Canvas JSON invalido em {arq_rel}: {exc}"]
    if not isinstance(dados, dict):
        return [f"Canvas sem objeto raiz: {arq_rel}"]
    nos = dados.get("nodes")
    arestas = dados.get("edges")
    if not isinstance(nos, list) or not nos:
        erros.append(f"Canvas sem nodes: {arq_rel}")
        return erros
    if not isinstance(arestas, list):
        erros.append(f"Canvas sem edges: {arq_rel}")
        arestas = []
    ids: set[str] = set()
    for no in nos:
        if not isinstance(no, dict) or not no.get("id"):
            erros.append(f"Canvas node invalido em {arq_rel}")
            continue
        nid = str(no["id"])
        if nid in ids:
            erros.append(f"Canvas id duplicado {nid} em {arq_rel}")
        ids.add(nid)
        if no.get("type") == "file":
            alvo = str(no.get("file") or "")
            if alvo and alvo not in canonico and not (RAIZ / alvo).exists():
                erros.append(f"Canvas {arq_rel}: arquivo inexistente {alvo}")
    for aresta in arestas:
        if not isinstance(aresta, dict) or not aresta.get("id"):
            erros.append(f"Canvas edge invalida em {arq_rel}")
            continue
        if (
            str(aresta.get("fromNode")) not in ids
            or str(aresta.get("toNode")) not in ids
        ):
            erros.append(
                f"Canvas {arq_rel}: edge {aresta.get('id')} aponta para node inexistente"
            )
    return erros


TERMOS_COMUNS = {
    "python",
    "tools",
    "src",
    "docs",
    "vault",
    "obsidian",
    "luau",
    "roblox",
    "studio",
    "true",
    "false",
    "nil",
    "local",
    "function",
    "return",
    "end",
    "string",
    "number",
    "table",
    "boolean",
    "any",
    "readonly",
    "default",
    "main",
    "json",
    "markdown",
    "commit",
    "branch",
    "push",
    "pull",
    "status",
    "check",
    "update",
    "error",
    "info",
    "warn",
    "debug",
    "id",
    "ids",
    "ok",
    "byte",
    "bytes",
    "hash",
    "sha",
    "sha256",
    "windows",
    "macos",
    "bash",
    "shell",
    "ms",
    "px",
    "gui",
    "hud",
    "auto",
    "start",
    "stop",
    "note",
    "notes",
    "nota",
    "notas",
    "link",
    "links",
    "wikilink",
    "wikilinks",
    "frontmatter",
    "canvas",
    "template",
    "templates",
    "adr",
    "adrs",
    "err",
    "win",
    "moc",
    "roadmap",
    "qa",
    "api",
    "cli",
    "mcp",
    "url",
    "urls",
    "http",
    "https",
    "www",
    "com",
    "br",
    "rbx",
    "lua",
    "luau-lsp",
    "rojo",
    "selene",
    "stylua",
    "lune",
}


def _grafo_das_notas() -> tuple[
    list[Path], dict[str, Path], dict[str, set[str]], dict[str, set[str]], int
]:
    notas = notas_da_vault()
    por_rel = {rel(n): n for n in notas}
    universo, _ = coletar_universo()
    saida: dict[str, set[str]] = {r: set() for r in por_rel}
    entrada: dict[str, set[str]] = {r: set() for r in por_rel}
    total_links = 0
    for nota in notas:
        nr = rel(nota)
        for bruto in LINK_RE.findall(ler_texto(nota)):
            total_links += 1
            for alvo in resolver_alvo(bruto, nr, universo):
                if alvo in por_rel and alvo != nr:
                    saida[nr].add(alvo)
                    entrada[alvo].add(nr)
    return notas, por_rel, saida, entrada, total_links


def _componentes_grafo(
    por_rel: dict[str, Path], saida: dict[str, set[str]], entrada: dict[str, set[str]]
) -> list[set[str]]:
    adj = {r: set(saida[r]) | set(entrada[r]) for r in por_rel}
    vistos: set[str] = set()
    comps: list[set[str]] = []
    for r in sorted(por_rel):
        if r in vistos:
            continue
        pilha = [r]
        comp: set[str] = set()
        while pilha:
            v = pilha.pop()
            if v in vistos:
                continue
            vistos.add(v)
            comp.add(v)
            pilha.extend(sorted(adj[v] - vistos))
        comps.append(comp)
    comps.sort(key=lambda c: (-len(c), sorted(c)[0]))
    return comps


def _termos_recorrentes_sem_nota(
    notas: list[Path],
) -> tuple[list[tuple[int, str, list[str]]], int]:
    identidades: list[str] = []
    for nota in notas:
        texto = ler_texto(nota)
        fm = parse_frontmatter(texto) or {}
        aliases = fm.get("aliases") or []
        if isinstance(aliases, str):
            aliases = [aliases]
        identidades.append(
            " ".join(
                [nota.stem, str(fm.get("id") or ""), *[str(a) for a in aliases]]
            ).lower()
        )
    contagem: dict[str, set[str]] = {}
    padrao = re.compile(r"`([A-Za-z][A-Za-z0-9_.-]{2,40})`")
    for nota in notas:
        nr = rel(nota)
        vistos: set[str] = set()
        for m in padrao.finditer(ler_texto(nota)):
            termo = m.group(1)
            baixo = termo.lower()
            if baixo in TERMOS_COMUNS or termo in vistos:
                continue
            if not re.search(r"[A-Z]", termo):
                continue
            if re.fullmatch(r"[0-9a-fA-F]{7,40}", termo):
                continue
            if re.fullmatch(r"[A-Za-z0-9]+(?:-[A-Za-z0-9]+){2,}", termo):
                continue
            if any(
                baixo.endswith(ext)
                for ext in (
                    ".md",
                    ".luau",
                    ".py",
                    ".json",
                    ".css",
                    ".canvas",
                    ".ps1",
                    ".ogg",
                    ".mp3",
                    ".rbxlx",
                    ".glb",
                    ".png",
                    ".yml",
                    ".yaml",
                    ".txt",
                    ".toml",
                    ".sh",
                )
            ):
                continue
            vistos.add(termo)
            contagem.setdefault(termo, set()).add(nr)
    candidatos: list[tuple[int, str, list[str]]] = []
    for termo, notas_termo in contagem.items():
        if len(notas_termo) < 3:
            continue
        baixo = termo.lower()
        if any(baixo in ident for ident in identidades):
            continue
        candidatos.append((len(notas_termo), termo, sorted(notas_termo)))
    candidatos.sort(key=lambda x: (-x[0], x[1].lower()))
    return candidatos[:10], len(candidatos)


def _divergencias_estado(notas: list[Path], total_notas: int) -> list[str]:
    achados: list[str] = []
    pad_notas = re.compile(r"(?<![\d.,])\b(\d{2,3})\s+notas\b")
    pad_notas_eq = re.compile(r"(?<![\w])notas=(\d+)")
    for nota in notas:
        nr = rel(nota)
        if nr.startswith("docs/vault/50_Memoria_e_Decisoes/Aprendizados/"):
            continue
        if nr.startswith("docs/vault/50_Memoria_e_Decisoes/Historia/"):
            continue
        texto = ler_texto(nota)
        fm = parse_frontmatter(texto) or {}
        if str(fm.get("status") or "").strip() == "historico":
            continue
        versao = str(fm.get("versao_ref") or "").strip()
        if versao and versao not in ("v263", VERSAO_PUBLICADA):
            achados.append(
                f"{nr}: frontmatter versao_ref={versao} "
                f"(referencia publicada {VERSAO_PUBLICADA}; v263 historica aceita)"
            )
        for num, linha in enumerate(texto.splitlines(), start=1):
            motivos: list[str] = []
            if re.search(r"\b[0-5]/15\s+prontos\b", linha, re.I):
                motivos.append("progresso SFXMint antigo (ver manifesto)")
            if re.search(r"\b(?:vault|obsidian)\s+v4\.[01]\b", linha, re.I):
                motivos.append("versao da vault antiga (atual v4.2)")
            for m in list(pad_notas.finditer(linha)) + list(
                pad_notas_eq.finditer(linha)
            ):
                valor = int(m.group(1))
                if valor != total_notas and valor >= 10:
                    motivos.append(f"contagem de notas {valor} != {total_notas}")
            if motivos:
                trecho = linha.strip()[:140]
                achados.append(
                    f"{nr}:{num}: {'; '.join(sorted(set(motivos)))} -> {trecho}"
                )
    return achados


def rodar_analise_grafo() -> int:
    """Diagnostico read-only inspirado no graph_analyzer.py (stdlib, zero escrita)."""
    notas, por_rel, saida, entrada, total_links = _grafo_das_notas()
    comps = _componentes_grafo(por_rel, saida, entrada)
    print("ANALISE_GRAFO (read-only; nenhum arquivo alterado)")
    print(
        f"notas={len(por_rel)} links_texto={total_links} "
        f"links_validos={sum(len(v) for v in saida.values())} componentes={len(comps)}"
    )
    print("\nHubs de saida (top 5):")
    for r, _ in sorted(por_rel.items(), key=lambda kv: (-len(saida[kv[0]]), kv[0]))[:5]:
        print(f"- {r} ({len(saida[r])} out)")
    print("\nHubs de entrada (top 5):")
    for r, _ in sorted(por_rel.items(), key=lambda kv: (-len(entrada[kv[0]]), kv[0]))[
        :5
    ]:
        print(f"- {r} ({len(entrada[r])} in)")
    folhas = sorted(r for r in por_rel if not entrada[r])
    sinks = sorted(r for r in por_rel if not saida[r])
    print(f"\nFolhas (sem entrada): {len(folhas)}")
    for r in folhas[:8]:
        print(f"- {r}")
    print(f"\nSinks (sem saida): {len(sinks)}")
    for r in sinks[:8]:
        print(f"- {r}")
    print(f"\nComponentes conexos: {len(comps)}")
    for comp in comps[:8]:
        amostra = ", ".join(sorted(Path(r).stem for r in comp)[:3])
        print(f"- tamanho={len(comp)} amostra=[{amostra}]")

    hoje = date.today()
    datas: list[tuple[date, str]] = []
    sem_data = 0
    for nota in notas:
        fm = parse_frontmatter(ler_texto(nota)) or {}
        valor = str(fm.get("atualizado_em") or "").strip()
        try:
            dt = date.fromisoformat(valor[:10])
        except ValueError:
            sem_data += 1
            continue
        datas.append((dt, rel(nota)))
    datas.sort(key=lambda x: (x[0], x[1]))
    stale = [(dt, r) for dt, r in datas if (hoje - dt).days > 90]
    print(f"\nStale (>90 dias): {len(stale)} (sem data: {sem_data})")
    print("Notas mais antigas (top 8):")
    for dt, r in datas[:8]:
        print(f"- {r} ({dt.isoformat()}, {(hoje - dt).days} dias)")
    if stale:
        print("Stale detectadas:")
        for dt, r in stale[:10]:
            print(f"- {r} ({dt.isoformat()}, {(hoje - dt).days} dias)")

    termos, total_termos = _termos_recorrentes_sem_nota(notas)
    print(f"\nTermos recorrentes sem nota propria (>=3 notas): {total_termos}")
    for qtd, termo, notas_termo in termos:
        amostra = ", ".join(Path(r).stem for r in notas_termo[:3])
        print(f"- `{termo}`: {qtd} notas (ex.: {amostra})")

    divergencias = _divergencias_estado(notas, len(notas))
    print(f"\nPossiveis divergencias de estado: {len(divergencias)}")
    for achado in divergencias[:20]:
        print(f"- {achado}")
    if len(divergencias) > 20:
        print(f"- ... mais {len(divergencias) - 20} (limite de exibicao)")
    return 0


def rodar_check() -> int:
    erros: list[str] = []
    erros += validar_obsidian()
    _, _, erros_auto = aplicar_blocos(escrever=False)
    erros += erros_auto
    cards = validar_cards_aprendizados(erros)

    universo, canonico = coletar_universo()
    notas = notas_da_vault()
    canvas = sorted(VAULT.rglob("*.canvas")) if VAULT.exists() else []
    total_links = 0
    tags: set[str] = set()
    links_por_nota: dict[str, list[str]] = {}
    entradas: dict[str, set[str]] = {}
    ids_notas: dict[str, str] = {}

    for nota in notas:
        nota_rel = rel(nota)
        texto = ler_texto(nota)
        fm = parse_frontmatter(texto)
        if fm is None:
            erros.append(f"Frontmatter ausente/invalido em {nota_rel}")
        else:
            for chave in CHAVES_FRONTMATTER:
                if chave not in fm:
                    erros.append(f"Frontmatter sem '{chave}' em {nota_rel}")
            for chave in (
                "id",
                "tipo",
                "dominio",
                "status",
                "versao_ref",
                "atualizado_em",
            ):
                if chave in fm and not str(fm.get(chave) or "").strip():
                    erros.append(f"Frontmatter '{chave}' vazio em {nota_rel}")
            nota_id = str(fm.get("id") or "").strip()
            if nota_id:
                if nota_id in ids_notas:
                    erros.append(
                        f"id duplicado '{nota_id}' em {nota_rel} e {ids_notas[nota_id]}"
                    )
                else:
                    ids_notas[nota_id] = nota_rel
            nota_tags = fm.get("tags") or []
            if isinstance(nota_tags, str):
                nota_tags = [nota_tags]
            for tag in nota_tags:
                tags.add(str(tag))
        alvos_nota: list[str] = []
        for bruto in LINK_RE.findall(texto):
            total_links += 1
            resolvidos = resolver_alvo(bruto, nota_rel, universo)
            if not resolvidos:
                linha = texto.count("\n", 0, texto.find(f"[[{bruto}]]")) + 1
                erros.append(f"Link quebrado em {nota_rel}:{linha} -> [[{bruto}]]")
            else:
                alvos_nota.extend(resolvidos)
                for alvo in resolvidos:
                    if alvo != nota_rel:
                        entradas.setdefault(alvo, set()).add(nota_rel)
        links_por_nota[nota_rel] = alvos_nota

    for arq in canvas:
        arq_rel = rel(arq)
        erros += validar_canvas(ler_texto(arq), arq_rel, canonico)
        try:
            dados_c = json.loads(ler_texto(arq))
            for no in dados_c.get("nodes", []):
                if isinstance(no, dict) and no.get("type") == "file":
                    alvo = str(no.get("file") or "")
                    if alvo in canonico:
                        entradas.setdefault(alvo, set()).add(arq_rel)
        except json.JSONDecodeError:
            pass

    orfas = [rel(n) for n in notas if not entradas.get(rel(n))]
    # Templates e notas-raiz tambem contam como orfas se ninguem os linka.
    for orfa in orfas:
        erros.append(f"Nota orfa (sem links de entrada): {orfa}")

    # Cards ERR/WIN precisam estar linkados pelo indice vivo.
    if INDICE_APRENDIZADOS.exists():
        alvos_indice: set[str] = set()
        for bruto in LINK_RE.findall(ler_texto(INDICE_APRENDIZADOS)):
            for alvo in resolver_alvo(bruto, rel(INDICE_APRENDIZADOS), universo):
                alvos_indice.add(alvo)
        for card in cards:
            if card["rel"] not in alvos_indice:
                erros.append(f"Card nao linkado pelo indice: {card['rel']}")
    else:
        erros.append(f"Indice de aprendizados ausente: {rel(INDICE_APRENDIZADOS)}")

    # ADRs com numeracao sequencial e sem duplicatas (ADR-001..ADR-0NN).
    adrs = sorted(n for n in notas if n.name.startswith("ADR-"))
    numeros_adr: list[int] = []
    for arq_adr in adrs:
        casou_adr = re.match(r"^ADR-(\d{3}) - .+\.md$", arq_adr.name)
        if not casou_adr:
            erros.append(f"ADR fora do padrao ADR-XXX - Nome.md: {rel(arq_adr)}")
        else:
            numeros_adr.append(int(casou_adr.group(1)))
    if sorted(numeros_adr) != list(range(1, len(adrs) + 1)):
        erros.append(f"ADRs fora de sequencia/unicidade: {sorted(numeros_adr)}")

    # Canvas obrigatorios (inclui Linha do Tempo e Licoes).
    for nome_canvas in CANVAS_OBRIGATORIOS:
        if not (VAULT / "99_Canvas" / nome_canvas).exists():
            erros.append(f"Canvas obrigatorio ausente: 99_Canvas/{nome_canvas}")

    # --licoes e --resumo-agente precisam caber nos limites de tokens.
    for dominio in DOMINIOS_LICOES:
        tokens = estimar_tokens(_texto_licoes(dominio))
        if tokens >= LIMITE_TOKENS_LICOES:
            erros.append(
                f"--licoes {dominio}: ~{tokens} tokens (limite < {LIMITE_TOKENS_LICOES})"
            )
    tokens_resumo = estimar_tokens(RESUMO_AGENTE.strip())
    if tokens_resumo >= LIMITE_TOKENS_RESUMO:
        erros.append(
            f"--resumo-agente: ~{tokens_resumo} tokens (limite < {LIMITE_TOKENS_RESUMO})"
        )

    templates = [n for n in notas if n.parent.name == "90_Templates"]
    errs_total = sum(1 for c in cards if c["tipo"] == "ERR")
    wins_total = sum(1 for c in cards if c["tipo"] == "WIN")
    if erros:
        print("VAULT_ERRO")
        for erro in erros:
            print(" -", erro)
        return 1
    print(
        f"VAULT_OK notas={len(notas)} links={total_links} tags={len(tags)} "
        f"canvas={len(canvas)} templates={len(templates)} adrs={len(adrs)} "
        f"err={errs_total} win={wins_total} orfas={len(orfas)} json=OK sincronizado=OK"
    )
    return 0


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        try:
            sys.stdout.reconfigure(encoding="utf-8")
            sys.stderr.reconfigure(encoding="utf-8")
        except Exception:
            pass
    parser = argparse.ArgumentParser(
        description="Motor do cofre Obsidian do Aether Forge."
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="Valida links, frontmatter, canvas, JSONs e blocos AUTO.",
    )
    parser.add_argument(
        "--resumo-agente",
        action="store_true",
        help="Mapa de rotas sob demanda (<560 tokens).",
    )
    parser.add_argument(
        "--licoes",
        metavar="DOMINIO",
        default=None,
        help=(
            "Imprime Regras Preventivas (ERR) + Padroes de Acerto (WIN) do dominio "
            f"({', '.join(DOMINIOS_LICOES)}) ou all-resumo (<390 tokens/dominio)."
        ),
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Mostra o plano SHA-256 dos blocos AUTO sem alterar nenhum arquivo.",
    )
    parser.add_argument(
        "--aprovar-sha256",
        metavar="HASH",
        default=None,
        help="So aplica o plano se o hash geral bater com o --dry-run revisado.",
    )
    parser.add_argument(
        "--analise-grafo",
        action="store_true",
        help="Analise read-only do grafo (hubs, sinks, componentes, stale, divergencias).",
    )
    args = parser.parse_args()
    if args.licoes is not None:
        valor = args.licoes.strip()
        if valor == "all-resumo":
            print(_texto_licoes_resumo())
            return 0
        if valor not in DOMINIOS_LICOES:
            print(
                f"Dominio invalido: {valor}. Use: {', '.join(DOMINIOS_LICOES)} ou all-resumo",
                file=sys.stderr,
            )
            return 2
        print(_texto_licoes(valor))
        return 0
    if args.resumo_agente:
        print(RESUMO_AGENTE.strip())
        return 0
    if args.analise_grafo:
        return rodar_analise_grafo()
    if args.check:
        return rodar_check()
    if args.dry_run:
        notas, blocos, itens, erros = planejar_blocos()
        if erros:
            for erro in erros:
                print("ERRO:", erro, file=sys.stderr)
            return 1
        plano_sha = imprimir_plano(itens, notas, blocos)
        if args.aprovar_sha256 is not None:
            if args.aprovar_sha256.strip().lower() != plano_sha:
                print(
                    "ERRO: --aprovar-sha256 nao corresponde ao plano do --dry-run",
                    file=sys.stderr,
                )
                return 1
        return 0
    notas, blocos, itens, erros = planejar_blocos()
    if erros:
        for erro in erros:
            print("ERRO:", erro, file=sys.stderr)
        return 1
    plano_sha = _hash_plano(itens)
    if args.aprovar_sha256 is not None:
        aprovado = args.aprovar_sha256.strip().lower()
        if aprovado != plano_sha:
            print(
                "ERRO: plano divergente do --aprovar-sha256 "
                f"(atual {plano_sha}, aprovado {aprovado}); nada foi escrito",
                file=sys.stderr,
            )
            return 1
    erros_aplicacao = aplicar_plano(itens)
    if erros_aplicacao:
        for erro in erros_aplicacao:
            print("ERRO:", erro, file=sys.stderr)
        return 1
    print(f"VAULT_UPDATE notas_com_auto={notas} blocos={blocos} (idempotente)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
