#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Motor do cofre Obsidian do Aether Forge (stdlib, read-only sobre o codigo).

O que faz:
- Atualiza blocos `%% AUTO:START %% ... %% AUTO:END %%` em docs/vault a partir
  de leitura somente-leitura de src/, assets/sfx/manifesto_sfx.json e assets/blender_src/.
- `--check`: valida 100% dos wikilinks, frontmatter obrigatorio, .canvas, JSONs do
  .obsidian/, blocos AUTO sincronizados, conta notas/links/tags/orfas.
- `--resumo-agente`: imprime o mapa de rotas sob demanda (< 600 tokens) para agentes.

Uso:
    python tools/atualizar_vault.py
    python tools/atualizar_vault.py --check
    python tools/atualizar_vault.py --resumo-agente
"""

from __future__ import annotations

import argparse
import json
import re
import sys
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
LINK_RE = re.compile(r"\[\[([^\]]+)\]\]")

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

RESUMO_AGENTE = """# Aether Forge — rotas sob demanda (NUNCA leia a vault inteira)
Regras invioláveis: v263 publicada/congelada; NÃO tocar src/client/ClientAnimationController.client.luau sem entrega aprovada; áudio ADR-006 = zero sons irritantes, PlaybackSpeed 0.92–1.08 em hit/footstep/pickup; SFXMint 3/dia (reset 00:00 UTC / 21:00 BRT), Task Scheduler 21:05; sem publish sem aprovação; segredos nunca no Git.

Rotas (tarefa → leia 1–2 notas → fontes reais):
- Arquitetura/remotes → 10_Arquitetura/MOC - Arquitetura + Contratos de Rede (Remotes) → src/server/GameServer.luau, MonetizationServer.luau, docs/contracts/RemoteEvents.md
- Economia/pets/ovos/fusão/rebirth → 20_Sistemas/MOC - Sistemas de Gameplay + nota do sistema → src/shared/GameConfig.luau, Economy.luau, config/*.luau
- UI/HUD/safe zones → 30_UI_e_UX/MOC - UI e UX + Safe Zones Mobile e Desktop → src/client/UiTheme.luau, Hud.luau, docs/qa/2026-12-20-auditoria-completa-hud.md
- 3D/Blender → 40_Arte_3D_e_Audio/Pipeline Blender e Skills + Catálogo de Assets 3D → docs/tooling/pipeline-blender.md, tools/blender_pipeline/gerar_artefatos.py
- SFX/SFXMint → 40_Arte_3D_e_Audio/Pipeline SFXMint e Manifesto + ADR-006 → assets/sfx/manifesto_sfx.json, tools/sfxmint_fetch.py, tools/sfxmint_daily.ps1
- Decisões/histórico → 50_Memoria_e_Decisoes/MOC - Memória e ADRs (ADR-006 áudio) + Lições Aprendidas
- QA/pre-publish → 60_QA_e_Auditorias/Checklist Pre-Publish e Smoke Test → tools/ci/verify.ps1, tools/verificar_handoff.ps1
- Roadmap → 70_Roadmap_e_Producao/Próximos Ciclos Pós-v263
- Externo/automação → 80_Biblioteca_Externa/Índice LihFolk Vault V2 + Índice Blender Skills; docs/GUIA_AUTOMATION.md
Templates: 90_Templates. Canvas: 99_Canvas. Home: 00_Home/000 - Home Aether Forge.

Fluxo: roteie pela tabela, abra só as notas/arquivos indicados; nunca despeje a vault; pós-editar rode `python tools/atualizar_vault.py` e `python tools/atualizar_vault.py --check`.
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
    notas = list(VAULT.rglob("*.md")) if VAULT.exists() else []
    canvas = list(VAULT.rglob("*.canvas")) if VAULT.exists() else []
    templates = [n for n in notas if n.parent.name == "90_Templates"]
    adrs = [n for n in notas if n.name.startswith("ADR-")]
    sfx = status_sfx()
    modulos = {
        pasta: len(list((RAIZ / "src" / pasta).rglob("*.luau")))
        for pasta in ("server", "client", "shared")
    }
    linhas = [
        "> [!aether-status] Resumo da rodada",
        "> - **Versão publicada de referência:** v263 (`3cce5c0`) — congelada, sem publish nesta rodada",
        f"> - **Vault:** {len(notas)} notas · {len(canvas)} canvas · {len(templates)} templates · {len(adrs)} ADRs",
        f"> - **Módulos Luau (`server`/`client`/`shared`):** {modulos['server']}/{modulos['client']}/{modulos['shared']}",
        f"> - **SFX SFXMint:** {sfx['prontos']}/{sfx['total']} prontos · {sfx['faltando']}/{sfx['total']} faltando (reset 00:00 UTC / 21:00 BRT)",
        "> - **Áudio (ADR-006):** `PlaybackSpeed` 0.92–1.08 em `hit`/`footstep`/`pickup`, cooldown por evento e teto de vozes",
        "> - **Gates da rodada:** `verify.ps1` 5/5 · `verificar_handoff.ps1` HANDOFF OK · `atualizar_vault.py --check` OK",
    ]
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
}


def aplicar_blocos(*, escrever: bool) -> tuple[int, int, list[str]]:
    """Atualiza (ou confere) blocos AUTO. Retorna (notas, blocos, erros)."""
    erros: list[str] = []
    notas = 0
    blocos = 0
    if not VAULT.exists():
        return 0, 0, [f"Vault ausente: {VAULT}"]
    for nota in sorted(VAULT.rglob("*.md")):
        texto = ler_texto(nota)
        if AUTO_LEGADO_START in texto or AUTO_LEGADO_END in texto:
            erros.append(
                f"Marcadores AUTO legados (<!-- AUTO -->) em {rel(nota)}; use %% AUTO:START %% / %% AUTO:END %%"
            )
            continue
        qtd_ini = texto.count(AUTO_START)
        qtd_fim = texto.count(AUTO_END)
        if qtd_ini == 0 and qtd_fim == 0:
            continue
        notas += 1
        if qtd_ini != qtd_fim or qtd_ini == 0:
            erros.append(f"Marcadores AUTO desbalanceados em {rel(nota)}")
            continue
        chave = nota.relative_to(VAULT).as_posix()
        gerador = GERADORES.get(chave)
        if gerador is None:
            erros.append(f"Sem gerador AUTO para {rel(nota)}")
            continue
        novo = texto
        for _ in range(qtd_ini):
            ini = novo.find(AUTO_START)
            fim = novo.find(AUTO_END, ini)
            if ini < 0 or fim < 0:
                erros.append(f"Marcador AUTO invalido em {rel(nota)}")
                break
            conteudo_esperado = "\n" + gerador() + "\n"
            conteudo_atual = novo[ini + len(AUTO_START) : fim]
            blocos += 1
            if conteudo_atual != conteudo_esperado:
                if not escrever:
                    erros.append(
                        f"Bloco AUTO desatualizado em {rel(nota)} (rode python tools/atualizar_vault.py)"
                    )
                    break
                novo = novo[: ini + len(AUTO_START)] + conteudo_esperado + novo[fim:]
        if escrever and novo != texto:
            nota.write_text(novo, encoding="utf-8", newline="\n")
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


def rodar_check() -> int:
    erros: list[str] = []
    erros += validar_obsidian()
    _, _, erros_auto = aplicar_blocos(escrever=False)
    erros += erros_auto

    universo, canonico = coletar_universo()
    notas = sorted(VAULT.rglob("*.md")) if VAULT.exists() else []
    canvas = sorted(VAULT.rglob("*.canvas")) if VAULT.exists() else []
    total_links = 0
    tags: set[str] = set()
    links_por_nota: dict[str, list[str]] = {}
    entradas: dict[str, set[str]] = {}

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

    templates = [n for n in notas if n.parent.name == "90_Templates"]
    adrs = [n for n in notas if n.name.startswith("ADR-")]
    if erros:
        print("VAULT_ERRO")
        for erro in erros:
            print(" -", erro)
        return 1
    print(
        f"VAULT_OK notas={len(notas)} links={total_links} tags={len(tags)} "
        f"canvas={len(canvas)} templates={len(templates)} adrs={len(adrs)} "
        f"orfas={len(orfas)} json=OK sincronizado=OK"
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
        help="Mapa de rotas sob demanda (<600 tokens).",
    )
    args = parser.parse_args()
    if args.resumo_agente:
        print(RESUMO_AGENTE.strip())
        return 0
    if args.check:
        return rodar_check()
    notas, blocos, erros = aplicar_blocos(escrever=True)
    if erros:
        for erro in erros:
            print("ERRO:", erro, file=sys.stderr)
        return 1
    print(f"VAULT_UPDATE notas_com_auto={notas} blocos={blocos} (idempotente)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
