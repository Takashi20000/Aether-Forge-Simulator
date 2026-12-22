#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Busca, cura e baixa efeitos sonoros CC0 do SFXMint para o Aether Forge.

Ferramentas oficiais usadas (nenhuma URL inventada):
- MCP remoto (Streamable HTTP): https://sfxmint.com/mcp
- API REST de download: https://sfxmint.com/api/v1/sounds/{slug}
- Arquivo direto: https://sfxmint.com/dl/{slug}.{ogg|wav|mp3}

A busca funciona sem chave (20 consultas/dia por rede). O download exige a
chave gratuita da conta, lida de SFXMINT_API_KEY (ambiente do processo ou
variavel de usuario do Windows). A chave nunca e impressa nem gravada.

Exemplos:
    python tools/sfxmint_fetch.py --testar-mcp
    python tools/sfxmint_fetch.py --curar
    python tools/sfxmint_fetch.py --estado
    python tools/sfxmint_fetch.py --baixar --formato ogg
    python tools/sfxmint_fetch.py --buscar "coin pickup" --limite 3
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

RAIZ = Path(__file__).resolve().parents[1]
MANIFESTO = RAIZ / "assets" / "sfx" / "manifesto_sfx.json"
PASTA_SFX = RAIZ / "assets" / "sfx"
PASTA_DEBUG = RAIZ / "debug_screenshots" / "tooling"
BRUTO_CURADORIA = PASTA_DEBUG / "sfxmint_curadoria_bruta.json"

SFXMINT_MCP = "https://sfxmint.com/mcp"
SFXMINT_API = "https://sfxmint.com"
USER_AGENT = "AetherForgeTooling/1.0 (+https://sfxmint.com/for-ai)"

# Eventos do Aether Forge que o kit inicial precisa cobrir.
# volume: sugestao inicial para Sound.Volume no Roblox (0..1).
# max_duration_ms: filtro suave para manter feedback curto e leve.
EVENTOS: list[dict[str, Any]] = [
    {
        "evento": "ui_click",
        "query": "ui button click tap",
        "volume": 0.45,
        "max_duration_ms": 900,
    },
    {
        "evento": "ui_toggle",
        "query": "ui toggle switch flip",
        "volume": 0.5,
        "max_duration_ms": 1200,
    },
    {
        "evento": "ui_notify",
        "query": "notification chime alert ui",
        "volume": 0.5,
        "max_duration_ms": 2500,
    },
    {
        "evento": "ui_success",
        "query": "success positive confirm chime",
        "volume": 0.55,
        "max_duration_ms": 2500,
    },
    {
        "evento": "ui_error",
        "query": "error invalid input buzz negative",
        "volume": 0.5,
        "max_duration_ms": 1800,
    },
    {
        "evento": "ui_select",
        "query": "menu select ui click option",
        "volume": 0.45,
        "max_duration_ms": 1200,
    },
    {
        "evento": "mine_hit",
        "query": "pickaxe hit rock impact mining",
        "volume": 0.55,
        "max_duration_ms": 1600,
    },
    {
        "evento": "egg_shake",
        "query": "egg shake rattle",
        "volume": 0.5,
        "max_duration_ms": 1600,
    },
    {
        "evento": "egg_hatch",
        "query": "egg hatch crack magic reveal",
        "volume": 0.6,
        "max_duration_ms": 3500,
    },
    {
        "evento": "roulette_tick",
        "query": "roulette wheel tick spin",
        "volume": 0.4,
        "max_duration_ms": 900,
    },
    {
        "evento": "roulette_win",
        "query": "roulette win jackpot fanfare",
        "volume": 0.6,
        "max_duration_ms": 4000,
    },
    {
        "evento": "fusion_complete",
        "query": "fusion power up magic complete",
        "volume": 0.6,
        "max_duration_ms": 3500,
    },
    {
        "evento": "rebirth_fanfare",
        "query": "rebirth level up fanfare",
        "volume": 0.65,
        "max_duration_ms": 5000,
    },
    {
        "evento": "sell_coins",
        "query": "sell coins cash register",
        "volume": 0.5,
        "max_duration_ms": 1800,
    },
    {
        "evento": "potion_use",
        "query": "potion drink magic bubbly",
        "volume": 0.5,
        "max_duration_ms": 2200,
    },
]

# Slugs curados manualmente apos revisar os candidatos do SFXMint.
# Fonte: debug_screenshots/tooling/sfxmint_mcp_bruto.json (busca sem chave).
SELECAO: dict[str, str] = {
    "ui_click": "ui-click-57",
    "ui_toggle": "ui-toggle-09",
    "ui_notify": "futuristic-ui-button-chime-01",
    "ui_success": "feedback-success-67",
    "ui_error": "feedback-error-76",
    "ui_select": "ui-menu-09",
    "mine_hit": "rock-crumbling-03",
    "egg_shake": "spray-paint-06",
    "egg_hatch": "egg-crack-09",
    "roulette_tick": "prize-wheel-spin-11",
    "roulette_win": "casino-jackpot-chime-04",
    "fusion_complete": "magic-buff-01",
    "rebirth_fanfare": "feedback-achievement-39",
    "sell_coins": "office-cash-register-13",
    "potion_use": "magic-sparkle-21",
}

# Politica permanente de audio (ADR-006): sem sons irritantes/repetitivos.
AUDIO_POLICY: dict[str, Any] = {
    "no_annoying_sounds": True,
    "randomize_pitch_categories": ["hit", "footstep", "pickup"],
    "pitch_range": [0.92, 1.08],
}
PITCH_RANGE: list[float] = [0.92, 1.08]
# Eventos que randomizam PlaybackSpeed entre 0.92 e 1.08 (hit/pickup; futuros footstep/pickup).
PITCH_EVENTOS: set[str] = {"mine_hit", "sell_coins"}
RESET_SFXMINT = "00:00 UTC / 21:00 BRT"


def sanitizar_texto(valor: Any) -> str:
    """Remove URLs assinadas /pay/... e tokens antes de imprimir logs."""
    texto = valor if isinstance(valor, str) else json.dumps(valor, ensure_ascii=False)
    texto = re.sub(
        r"https?://[^\s\"'<>]*/pay/[^\s\"'<>]*", "[link-pagamento-omitido]", texto
    )
    texto = re.sub(r"(?i)bearer\s+[A-Za-z0-9._\-]+", "Bearer [omitido]", texto)
    return texto


def obter_chave() -> str | None:
    """Le SFXMINT_API_KEY do ambiente ou do registro de usuario do Windows."""
    chave = (os.environ.get("SFXMINT_API_KEY") or "").strip()
    if chave:
        return chave
    if os.name == "nt":
        try:
            import winreg

            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, "Environment") as reg:
                valor, _tipo = winreg.QueryValueEx(reg, "SFXMINT_API_KEY")
                valor = str(valor).strip()
                return valor or None
        except OSError:
            return None
    return None


def abertura_para(
    url: str,
    *,
    metodo: str = "GET",
    headers: dict[str, str] | None = None,
    corpo: bytes | None = None,
    timeout: int = 40,
):
    """Monta a requisicao e testa proxy do sistema com fallback sem proxy em HTTP 403."""
    cabecalhos = {
        "User-Agent": USER_AGENT,
        "Accept": "application/json, text/event-stream",
    }
    if headers:
        cabecalhos.update(headers)
    req = urllib.request.Request(url, data=corpo, headers=cabecalhos, method=metodo)
    proxies = urllib.request.getproxies()
    tentativas = [proxies, {}] if proxies else [{}]
    ultimo_erro: Exception | None = None
    for indice, proxy in enumerate(tentativas):
        abridor = urllib.request.build_opener(urllib.request.ProxyHandler(proxy))
        try:
            resposta = abridor.open(req, timeout=timeout)
            return resposta.status, dict(resposta.headers), resposta.read()
        except urllib.error.HTTPError as erro:
            corpo_erro = erro.read()
            if erro.code == 403 and indice == 0 and len(tentativas) > 1:
                ultimo_erro = erro
                continue
            return erro.code, dict(erro.headers), corpo_erro
        except Exception as erro:  # rede indisponivel
            ultimo_erro = erro
            break
    raise RuntimeError(f"Falha de rede em {url}: {ultimo_erro}")


def decodificar_json(corpo: bytes) -> Any:
    texto = corpo.decode("utf-8", "replace").strip()
    if not texto:
        return None
    try:
        return json.loads(texto)
    except json.JSONDecodeError:
        pass
    # Streamable HTTP pode responder SSE com blocos "data: {...}".
    eventos: list[Any] = []
    for bloco in texto.replace("\r\n", "\n").split("\n\n"):
        linhas = [ln[5:].strip() for ln in bloco.split("\n") if ln.startswith("data:")]
        if not linhas:
            continue
        try:
            eventos.append(json.loads("\n".join(linhas)))
        except json.JSONDecodeError:
            continue
    if eventos:
        return eventos[-1]
    raise ValueError(f"Resposta nao-JSON/SSE: {texto[:200]}")


class ClienteMCP:
    """Cliente minimo Streamable HTTP para o MCP remoto do SFXMint."""

    def __init__(self, url: str = SFXMINT_MCP, chave: str | None = None) -> None:
        self.url = url
        self.chave = chave
        self.sessao: str | None = None
        self._id = 0

    def _cabecalhos(self, extra: dict[str, str] | None = None) -> dict[str, str]:
        h = {"Content-Type": "application/json"}
        if self.sessao:
            h["Mcp-Session-Id"] = self.sessao
        if self.chave:
            h["Authorization"] = f"Bearer {self.chave}"
        if extra:
            h.update(extra)
        return h

    def _post(self, payload: dict[str, Any], *, notificacao: bool = False) -> Any:
        status, headers, corpo = abertura_para(
            self.url,
            metodo="POST",
            headers=self._cabecalhos(),
            corpo=json.dumps(payload).encode("utf-8"),
        )
        for nome, valor in headers.items():
            if nome.lower() == "mcp-session-id":
                self.sessao = valor
        if not notificacao and status == 429:
            dados = decodificar_json(corpo)
            raise RuntimeError(
                f"SFXMint 429 (limite diario): {json.dumps(dados, ensure_ascii=False)[:1200]}"
            )
        if status >= 400:
            texto = corpo.decode("utf-8", "replace")[:800]
            raise RuntimeError(f"SFXMint HTTP {status}: {texto}")
        if notificacao:
            return None
        return decodificar_json(corpo)

    def inicializar(self) -> dict[str, Any]:
        self._id += 1
        resposta = self._post(
            {
                "jsonrpc": "2.0",
                "id": self._id,
                "method": "initialize",
                "params": {
                    "protocolVersion": "2025-06-18",
                    "capabilities": {},
                    "clientInfo": {"name": "aether-forge-sfxmint", "version": "1.0"},
                },
            }
        )
        self._post(
            {"jsonrpc": "2.0", "method": "notifications/initialized"}, notificacao=True
        )
        if not isinstance(resposta, dict) or "result" not in resposta:
            raise RuntimeError(f"Handshake MCP invalido: {resposta}")
        return resposta["result"]

    def listar_ferramentas(self) -> list[dict[str, Any]]:
        self._id += 1
        resposta = self._post(
            {"jsonrpc": "2.0", "id": self._id, "method": "tools/list", "params": {}}
        )
        return resposta.get("result", {}).get("tools", [])

    def chamar(
        self, nome: str, argumentos: dict[str, Any]
    ) -> tuple[dict[str, Any], dict[str, Any]]:
        self._id += 1
        resposta = self._post(
            {
                "jsonrpc": "2.0",
                "id": self._id,
                "method": "tools/call",
                "params": {"name": nome, "arguments": argumentos},
            }
        )
        if "error" in resposta:
            raise RuntimeError(f"Erro MCP em {nome}: {resposta['error']}")
        resultado = resposta.get("result", {})
        if resultado.get("isError"):
            texto = " ".join(
                item.get("text", "") for item in resultado.get("content", [])
            )
            raise RuntimeError(f"Ferramenta {nome} retornou erro: {texto[:1000]}")
        dados = extrair_conteudo(resultado)
        return dados, resposta


def extrair_conteudo(resultado: dict[str, Any]) -> dict[str, Any]:
    """Extrai o JSON util de um CallToolResult do MCP."""
    estruturado = resultado.get("structuredContent")
    if isinstance(estruturado, dict):
        # Alguns servidores embrulham o payload em {"result": ...}.
        if set(estruturado.keys()) == {"result"} and isinstance(
            estruturado["result"], dict
        ):
            return estruturado["result"]
        return estruturado
    textos: list[str] = []
    for item in resultado.get("content", []) or []:
        if (
            isinstance(item, dict)
            and item.get("type") == "text"
            and isinstance(item.get("text"), str)
        ):
            textos.append(item["text"])
    for texto in textos:
        try:
            valor = json.loads(texto)
            if isinstance(valor, dict):
                return valor
        except json.JSONDecodeError:
            continue
    return {"texto": "\n".join(textos)}


def _candidatos_do_item(item: dict[str, Any]) -> list[dict[str, Any]]:
    """Usa results; se a busca nao teve match exato, cai para closest."""
    for sub in ("results", "candidates", "candidatos", "matches", "sounds"):
        valor = item.get(sub)
        if isinstance(valor, list) and valor:
            return [c for c in valor if isinstance(c, dict)]
    for sub in ("closest", "proximos", "fallback"):
        valor = item.get(sub)
        if isinstance(valor, list) and valor:
            return [c for c in valor if isinstance(c, dict)]
    return []


def candidatos_do_evento(dados: dict[str, Any], chave: str) -> list[dict[str, Any]]:
    """Aceita os formatos usuais do batch_search_sounds (results/closest)."""
    for campo in ("results", "eventos", "events", "items"):
        bloco = dados.get(campo)
        if isinstance(bloco, list):
            for item in bloco:
                if isinstance(item, dict) and item.get("key") == chave:
                    return _candidatos_do_item(item)
        if isinstance(bloco, dict):
            item = bloco.get(chave)
            if isinstance(item, dict):
                return _candidatos_do_item(item)
            if isinstance(item, list):
                return [c for c in item if isinstance(c, dict)]

    # Fallback: procura em qualquer lista dentro de dados um item com key == chave.
    def varrer(valor: Any) -> list[dict[str, Any]] | None:
        if isinstance(valor, dict):
            if valor.get("key") == chave:
                achado = _candidatos_do_item(valor)
                if achado:
                    return achado
            for v in valor.values():
                achado = varrer(v)
                if achado is not None:
                    return achado
        elif isinstance(valor, list):
            for v in valor:
                achado = varrer(v)
                if achado is not None:
                    return achado
        return None

    return varrer(dados) or []


def resumo_candidato(c: dict[str, Any]) -> dict[str, Any]:
    """Normaliza os campos que aparecem nos candidatos do SFXMint."""
    formatos = (
        c.get("formats")
        or c.get("format_urls")
        or c.get("download_urls")
        or c.get("urls")
        or {}
    )
    disponiveis = []
    for fmt in ("wav", "mp3", "ogg"):
        if c.get(f"{fmt}_url") or (isinstance(formatos, dict) and formatos.get(fmt)):
            disponiveis.append(fmt)
    return {
        "slug": c.get("slug") or c.get("id") or c.get("sound_id"),
        "nome": c.get("name") or c.get("title") or c.get("nome"),
        "duration_ms": c.get("duration_ms") or c.get("duration"),
        "audible_ms": c.get("audible_ms"),
        "trimmed_ms": c.get("trimmed_ms"),
        "descricao": c.get("description") or c.get("summary"),
        "tags": c.get("tags"),
        "url": c.get("url") or c.get("page_url") or c.get("sound_url"),
        "licenca": c.get("license") or c.get("licenca"),
        "formatos": formatos if isinstance(formatos, dict) else {},
        "formatos_disponiveis": disponiveis,
        "fit": c.get("fit"),
        "match": c.get("match"),
        "score": c.get("score"),
        "bruto": c,
    }


def buscar_eventos(
    chave_sfx: str | None, eventos: list[dict[str, Any]]
) -> dict[str, list[dict[str, Any]]]:
    cliente = ClienteMCP(chave=chave_sfx)
    info = cliente.inicializar()
    print(
        f"MCP SFXMint conectado: {info.get('serverInfo', {}).get('name')} v{info.get('serverInfo', {}).get('version')}"
    )
    tamanho_lote = 25 if chave_sfx else 8
    achados: dict[str, list[dict[str, Any]]] = {}
    respostas_brutas: list[dict[str, Any]] = []
    for inicio in range(0, len(eventos), tamanho_lote):
        lote = eventos[inicio : inicio + tamanho_lote]
        pedido = []
        for ev in lote:
            item: dict[str, Any] = {
                "key": ev["evento"],
                "query": ev["query"],
                "limit": 3,
            }
            if ev.get("max_duration_ms"):
                item["max_duration_ms"] = ev["max_duration_ms"]
            pedido.append(item)
        dados, bruto = cliente.chamar("batch_search_sounds", {"events": pedido})
        respostas_brutas.append({"pedido": pedido, "dados": dados, "bruto": bruto})
        for ev in lote:
            cands = candidatos_do_evento(dados, ev["evento"])
            achados[ev["evento"]] = cands
            print(f"  {ev['evento']}: {len(cands)} candidatos")
            for c in cands[:3]:
                info_c = resumo_candidato(c)
                print(
                    f"    - {info_c['slug']} | {info_c['nome']} | {info_c['duracao_ms']}"
                )
    PASTA_DEBUG.mkdir(parents=True, exist_ok=True)
    (PASTA_DEBUG / "sfxmint_mcp_bruto.json").write_text(
        json.dumps(respostas_brutas, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    return achados


def carregar_manifesto() -> dict[str, Any]:
    if MANIFESTO.exists():
        return json.loads(MANIFESTO.read_text(encoding="utf-8"))
    return {"sons": []}


def salvar_manifesto(dados: dict[str, Any], *, quiet: bool = False) -> None:
    PASTA_SFX.mkdir(parents=True, exist_ok=True)
    texto = json.dumps(dados, ensure_ascii=False, indent=2) + "\n"
    MANIFESTO.write_text(texto, encoding="utf-8", newline="\n")
    if not quiet:
        print(f"Manifesto gravado: {MANIFESTO} ({len(dados.get('sons', []))} sons)")


def normalizar_duracao_ms(valor: Any) -> int | None:
    if isinstance(valor, (int, float)):
        return int(round(valor))
    return None


def montar_manifesto(
    achados: dict[str, list[dict[str, Any]]],
    chave_sfx: str | None,
    *,
    formato: str = "auto",
) -> dict[str, Any]:
    """Monta o manifesto a partir dos candidatos; usa SELECAO[evento] quando definido."""
    sons: list[dict[str, Any]] = []
    for ev in EVENTOS:
        evento = ev["evento"]
        candidatos = achados.get(evento) or []
        escolhido = None
        slug_alvo = SELECAO.get(evento)
        if slug_alvo:
            for c in candidatos:
                norm = resumo_candidato(c)
                if norm["slug"] == slug_alvo:
                    escolhido = norm
                    break
        if escolhido is None and candidatos:
            escolhido = resumo_candidato(candidatos[0])
        if escolhido is None:
            escolhido = {
                "slug": None,
                "nome": None,
                "duration_ms": None,
                "audible_ms": None,
                "trimmed_ms": None,
                "descricao": None,
                "url": None,
                "licenca": None,
                "formatos": {},
                "formatos_disponiveis": [],
                "bruto": {},
            }
        disponiveis = escolhido.get("formatos_disponiveis") or []
        if formato == "auto":
            formato_som = next(
                (f for f in ("ogg", "mp3", "wav") if f in disponiveis), "mp3"
            )
        else:
            formato_som = formato
        arquivo_local = PASTA_SFX / f"{evento}.{formato_som}"
        # Duracao medida para timing de gameplay: prefere o corte sem silencio.
        duracao_ms = normalizar_duracao_ms(
            escolhido.get("trimmed_ms")
            or escolhido.get("audible_ms")
            or escolhido.get("duration_ms")
        )
        slug = escolhido.get("slug")
        entrada = {
            "evento": evento,
            "query": ev["query"],
            "arquivo_local": str(arquivo_local.relative_to(RAIZ)).replace("\\", "/"),
            "arquivo_baixado": arquivo_local.exists()
            and arquivo_local.stat().st_size > 0,
            "formato": formato_som,
            "nome": escolhido.get("nome"),
            "slug": slug,
            "id_sfxmint": f"sfxmint:{slug}" if slug else None,
            "origem": "SFXMint",
            "sfxmint_url": f"https://sfxmint.com/sounds/{slug}" if slug else None,
            "sfxmint_pagina": escolhido.get("url"),
            "descricao": escolhido.get("descricao"),
            "fit_sfxmint": escolhido.get("fit"),
            "match_sfxmint": escolhido.get("match"),
            "score_sfxmint": escolhido.get("score"),
            "licenca": "CC0 1.0"
            if (escolhido.get("licenca") in (None, "CC0-1.0", "CC0 1.0"))
            else escolhido.get("licenca"),
            "duracao_ms": duracao_ms,
            "duracao_s": round(duracao_ms / 1000.0, 3)
            if duracao_ms is not None
            else None,
            "duracao_original_ms": normalizar_duracao_ms(escolhido.get("duration_ms")),
            "audible_ms": normalizar_duracao_ms(escolhido.get("audible_ms")),
            "formatos_disponiveis": disponiveis,
            "volume_sugerido": ev["volume"],
            "roblox_asset_id": "",
        }
        if evento in PITCH_EVENTOS:
            entrada["pitch_range"] = list(PITCH_RANGE)
        sons.append(entrada)
    return {
        "gerado_em": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "fonte": "SFXMint",
        "site": "https://sfxmint.com",
        "mcp": SFXMINT_MCP,
        "api_docs": "https://sfxmint.com/api/docs",
        "chave_api_configurada": bool(chave_sfx),
        "downloads_concluidos": all(s["arquivo_baixado"] for s in sons) and bool(sons),
        "licenca": "CC0 1.0",
        "audio_policy": dict(AUDIO_POLICY),
        "notas": [
            "Busca/MCP funcionam sem chave; downloads exigem chave gratuita em https://sfxmint.com/dashboard/keys.",
            "Defina SFXMINT_API_KEY como variavel de ambiente do usuario e rode: python tools/sfxmint_fetch.py --baixar",
            "Candidatos com fit_sfxmint=closest sao aproximacoes semanticas: ouvir antes de subir para o Roblox.",
            "Nenhum roblox_asset_id foi inventado; o upload real deve gerar os IDs em tools/subir_sfx_roblox.py.",
        ],
        "sons": sons,
    }


def cmd_testar_mcp() -> int:
    cliente = ClienteMCP(chave=obter_chave())
    info = cliente.inicializar()
    ferramentas = cliente.listar_ferramentas()
    nomes = [t.get("name") for t in ferramentas]
    print(
        json.dumps(
            {
                "servidor": info.get("serverInfo"),
                "protocolo": info.get("protocolVersion"),
                "ferramentas": nomes,
            },
            ensure_ascii=False,
            indent=2,
        )
    )
    return 0


def cmd_buscar(consulta: str, limite: int) -> int:
    cliente = ClienteMCP(chave=obter_chave())
    cliente.inicializar()
    dados, _ = cliente.chamar(
        "search_sounds", {"query": consulta, "limit": max(1, min(limite, 5))}
    )
    print(json.dumps(dados, ensure_ascii=False, indent=2)[:6000])
    return 0


def cmd_curar() -> int:
    chave = obter_chave()
    achados = buscar_eventos(chave, EVENTOS)
    PASTA_DEBUG.mkdir(parents=True, exist_ok=True)
    resumo = {
        ev["evento"]: [resumo_candidato(c) for c in achados.get(ev["evento"], [])]
        for ev in EVENTOS
    }
    BRUTO_CURADORIA.write_text(
        json.dumps(resumo, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"Candidatos brutos salvos em: {BRUTO_CURADORIA}")
    if SELECAO:
        salvar_manifesto(montar_manifesto(achados, chave))
    else:
        print(
            "SELECAO ainda vazia: preencha os slugs escolhidos em tools/sfxmint_fetch.py e rode --manifesto-local."
        )
    return 0


def carregar_achados_do_mcp_bruto() -> dict[str, list[dict[str, Any]]] | None:
    """Reconstroi candidatos por evento a partir do dump bruto do MCP (sem gastar consultas)."""
    caminho = PASTA_DEBUG / "sfxmint_mcp_bruto.json"
    if not caminho.exists():
        return None
    blocos = json.loads(caminho.read_text(encoding="utf-8"))
    achados: dict[str, list[dict[str, Any]]] = {}
    for bloco in blocos:
        dados = bloco.get("dados") if isinstance(bloco, dict) else None
        if not isinstance(dados, dict):
            continue
        lista = dados.get("results")
        if not isinstance(lista, list):
            continue
        for item in lista:
            if isinstance(item, dict) and item.get("key"):
                cands = _candidatos_do_item(item)
                if cands:
                    achados[item["key"]] = cands
    return achados or None


def cmd_manifesto_local() -> int:
    achados = carregar_achados_do_mcp_bruto()
    if achados is None:
        if not BRUTO_CURADORIA.exists():
            print("Rode --curar antes de --manifesto-local.", file=sys.stderr)
            return 2
        resumo = json.loads(BRUTO_CURADORIA.read_text(encoding="utf-8"))
        achados = {k: v for k, v in resumo.items() if isinstance(v, list)}
    salvar_manifesto(montar_manifesto(achados, obter_chave()))
    return 0


def url_download(slug: str, formato: str) -> str:
    return f"{SFXMINT_API}/dl/{urllib.parse.quote(slug)}.{formato}"


def status_local() -> dict[str, Any]:
    """Conta sons prontos (arquivo local com tamanho > 0) sem acessar a rede."""
    manifesto = carregar_manifesto()
    sons = manifesto.get("sons") or []
    prontos: list[str] = []
    faltando: list[str] = []
    for som in sons:
        rel = str(som.get("arquivo_local") or "")
        destino = RAIZ / rel if rel else None
        ok = bool(
            destino
            and destino.exists()
            and destino.is_file()
            and destino.stat().st_size > 0
        )
        (prontos if ok else faltando).append(str(som.get("evento") or "?"))
    return {
        "total": len(sons),
        "prontos": prontos,
        "faltando": faltando,
        "qtd_prontos": len(prontos),
        "qtd_faltando": len(faltando),
    }


def formatar_status(status: dict[str, Any], *, quiet: bool) -> str:
    resumo = (
        f"SFXMint: {status['qtd_prontos']}/{status['total']} prontos | "
        f"faltam {status['qtd_faltando']}/{status['total']} | reset {RESET_SFXMINT}"
    )
    if quiet:
        return resumo
    linhas = [resumo]
    if status["prontos"]:
        linhas.append("  prontos: " + ", ".join(status["prontos"]))
    if status["faltando"]:
        linhas.append("  faltando: " + ", ".join(status["faltando"]))
    return "\n".join(linhas)


def cmd_status(quiet: bool = False) -> int:
    status = status_local()
    if quiet:
        print(formatar_status(status, quiet=True))
    else:
        print(formatar_status(status, quiet=False))
        print(json.dumps(status, ensure_ascii=False, indent=2))
    return 0


def cmd_baixar(formato: str, forcar: bool, quiet: bool = False) -> int:
    def log(msg: str) -> None:
        if not quiet:
            print(msg)

    manifesto = carregar_manifesto()
    if not manifesto.get("sons"):
        print(
            "Manifesto vazio: rode --curar e --manifesto-local primeiro.",
            file=sys.stderr,
        )
        return 2
    # Idempotencia: se tudo ja existe com bytes > 0, nao gasta cota nem rede.
    status_inicial = status_local()
    if status_inicial["qtd_faltando"] == 0 and not forcar:
        manifesto["audio_policy"] = dict(AUDIO_POLICY)
        manifesto["downloads_concluidos"] = True
        print(formatar_status(status_inicial, quiet=True))
        return 0
    chave = obter_chave()
    if not chave:
        print(
            "SFXMINT_API_KEY ausente. Crie sua chave gratuita em https://sfxmint.com/dashboard/keys e rode:\n"
            '  [Environment]::SetEnvironmentVariable("SFXMINT_API_KEY", "<sua_chave>", "User")',
            file=sys.stderr,
        )
        return 2
    PASTA_SFX.mkdir(parents=True, exist_ok=True)
    cabecalhos = {
        "Authorization": f"Bearer {chave}",
        "Accept": "audio/*, application/json",
    }
    baixados = 0
    limite_atingido = False
    for som in manifesto["sons"]:
        slug = som.get("slug")
        if not slug:
            log(f"  {som.get('evento')}: sem slug; pulando")
            continue
        disponiveis = som.get("formatos_disponiveis") or []
        formato_som = som.get("formato") or "mp3"
        if formato != "auto":
            formato_som = formato
        if disponiveis and formato_som not in disponiveis:
            alternativo = next(
                (f for f in ("ogg", "mp3", "wav") if f in disponiveis), disponiveis[0]
            )
            log(
                f"  {som.get('evento')}: formato {formato_som} indisponivel (tem {disponiveis}); usando {alternativo}"
            )
            formato_som = alternativo
        destino = PASTA_SFX / f"{som['evento']}.{formato_som}"
        # Pula somente arquivo real (tamanho > 0); preserva ui_click/ui_toggle/ui_notify.
        if destino.exists() and destino.stat().st_size > 0 and not forcar:
            som["arquivo_local"] = str(destino.relative_to(RAIZ)).replace("\\", "/")
            som["arquivo_baixado"] = True
            som["formato"] = formato_som
            som["bytes"] = destino.stat().st_size
            if som["evento"] in PITCH_EVENTOS:
                som["pitch_range"] = list(PITCH_RANGE)
            log(f"  {som['evento']}: ja existe ({destino.name}, {som['bytes']} bytes)")
            continue
        url = url_download(slug, formato_som)
        try:
            status, headers, corpo = abertura_para(url, headers=cabecalhos, timeout=60)
        except Exception as erro:
            log(f"  {som['evento']}: erro de rede: {sanitizar_texto(str(erro))}")
            continue
        tipo = next((v for k, v in headers.items() if k.lower() == "content-type"), "")
        if status == 200 and ("json" not in tipo.lower()) and len(corpo) > 200:
            destino.parent.mkdir(parents=True, exist_ok=True)
            destino.write_bytes(corpo)
            som["arquivo_local"] = str(destino.relative_to(RAIZ)).replace("\\", "/")
            som["arquivo_baixado"] = True
            som["formato"] = formato_som
            som["bytes"] = len(corpo)
            baixados += 1
            log(f"  {som['evento']}: OK {len(corpo)} bytes -> {destino.name}")
        else:
            try:
                detalhe = decodificar_json(corpo)
            except Exception:
                detalhe = corpo.decode("utf-8", "replace")[:400]
            detalhe_limpo = (
                sanitizar_texto(detalhe)
                if isinstance(detalhe, dict)
                else sanitizar_texto(str(detalhe))[:500]
            )
            log(f"  {som['evento']}: HTTP {status} {tipo} {detalhe_limpo[:500]}")
            if status == 429:
                # Limite diario: nao insistir; encerrar o loop imediatamente.
                limite_atingido = True
                log(
                    "  Limite diario do SFXMint (HTTP 429): interrompendo; aguarde o reset "
                    f"{RESET_SFXMINT}."
                )
                break
    manifesto["audio_policy"] = dict(AUDIO_POLICY)
    for som in manifesto["sons"]:
        if som.get("evento") in PITCH_EVENTOS:
            som["pitch_range"] = list(PITCH_RANGE)
    status_final = status_local()
    manifesto["downloads_concluidos"] = status_final["qtd_faltando"] == 0 and bool(
        status_final["total"]
    )
    manifesto["chave_api_configurada"] = True
    manifesto["gerado_em"] = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    salvar_manifesto(manifesto, quiet=quiet)
    resumo = (
        f"SFXMint: {baixados} baixado(s) nesta execucao | "
        f"{status_final['qtd_prontos']}/{status_final['total']} prontos | "
        f"faltam {status_final['qtd_faltando']}/{status_final['total']} | "
        f"reset {RESET_SFXMINT}"
    )
    if limite_atingido:
        resumo += " | limite diario HTTP 429"
    print(resumo)
    return 0


def cmd_estado() -> int:
    chave = obter_chave()
    existentes = (
        sorted(p.name for p in PASTA_SFX.glob("*") if p.is_file())
        if PASTA_SFX.exists()
        else []
    )
    print(
        json.dumps(
            {
                "sfxmint_api_key_configurada": bool(chave),
                "manifesto_existe": MANIFESTO.exists(),
                "arquivos_em_assets_sfx": existentes,
            },
            ensure_ascii=False,
            indent=2,
        )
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
        description="Curador e downloader SFXMint para o Aether Forge (CC0)."
    )
    parser.add_argument(
        "--testar-mcp",
        action="store_true",
        help="Handshake MCP + tools/list (nao consome consultas).",
    )
    parser.add_argument(
        "--curar",
        action="store_true",
        help="Busca os 15 eventos em lote via MCP e salva candidatos.",
    )
    parser.add_argument(
        "--manifesto-local",
        action="store_true",
        help="Gera manifesto usando os candidatos brutos ja salvos.",
    )
    parser.add_argument("--buscar", help="Busca livre no MCP (conta no limite diario).")
    parser.add_argument(
        "--limite", type=int, default=3, help="Candidatos por busca livre (1-5)."
    )
    parser.add_argument(
        "--baixar",
        action="store_true",
        help="Baixa os arquivos do manifesto (exige SFXMINT_API_KEY).",
    )
    parser.add_argument(
        "--formato",
        choices=("auto", "ogg", "wav", "mp3"),
        default="auto",
        help="Formato de download (auto = ogg, senao mp3, senao wav).",
    )
    parser.add_argument(
        "--forcar", action="store_true", help="Sobrescreve arquivos ja baixados."
    )
    parser.add_argument(
        "--estado",
        action="store_true",
        help="Mostra se a chave existe e o que ja foi baixado.",
    )
    parser.add_argument(
        "--status",
        action="store_true",
        help="Mostra X/15 prontos e faltando sem acessar a rede.",
    )
    parser.add_argument(
        "--quiet",
        action="store_true",
        help="Saida de uma linha (para automacao/log).",
    )
    args = parser.parse_args()
    try:
        if args.testar_mcp:
            return cmd_testar_mcp()
        if args.curar:
            return cmd_curar()
        if args.manifesto_local:
            return cmd_manifesto_local()
        if args.buscar:
            return cmd_buscar(args.buscar, args.limite)
        if args.baixar:
            return cmd_baixar(args.formato, args.forcar, quiet=args.quiet)
        if args.status:
            return cmd_status(quiet=args.quiet)
        if args.estado:
            return cmd_estado()
        parser.print_help()
        return 0
    except RuntimeError as erro:
        print(f"ERRO: {erro}", file=sys.stderr)
        return 3


if __name__ == "__main__":
    raise SystemExit(main())
