#!/usr/bin/env python3
"""Ponte textual para diagnostico visual via API externa (sem bibliotecas externas).

Uso:
  python tools/analisar_print.py --imagem debug_screenshots/etapa_b/hud.png --foco "HUD mobile" --provedor gemini
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path


def erro(msg: str, codigo: int = 2) -> "None":
    sys.stderr.write(msg.rstrip() + "\n")
    raise SystemExit(codigo)


MODELOS_GEMINI_PADRAO = (
    "gemini-3.5-flash-lite",
    "gemini-flash-lite-latest",
    "gemini-3.8-flash",
)
COOLDOWN_HTTP_GEMINI = {403, 404, 429, 503}
MAX_OUTPUT_TOKENS = 4096


def ler_env(nome: str) -> str:
    valor = os.environ.get(nome, "")
    if valor and valor.strip():
        return valor.strip()
    if os.name == "nt":
        try:
            import winreg  # type: ignore[import-not-found]

            chave = winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Environment")
            try:
                bruto, _tipo = winreg.QueryValueEx(chave, nome)
            finally:
                chave.Close()
            if bruto is not None:
                return str(bruto).strip()
        except Exception:
            pass
    return ""


def escolher_provedor(arg: str) -> str:
    provedor = (arg or "").strip().lower()
    if provedor in {"gemini", "openai"}:
        return provedor
    if (
        ler_env("GEMINI_API_KEY")
        or ler_env("VISION_URL").find("generativelanguage.googleapis.com") >= 0
    ):
        return "gemini"
    if ler_env("OPENAI_API_KEY"):
        return "openai"
    erro(
        "Provedor nao definido. Use --provedor gemini|openai ou defina GEMINI_API_KEY/OPENAI_API_KEY."
    )


def montar_prompt(foco: str) -> str:
    return (
        "Voce e um QA visual de UI de jogo Roblox. Analise a imagem e responda APENAS em texto/JSON curto. "
        "Foco: " + foco + ". "
        "Verifique: sobreposicoes, cortes nas bordas, textos ilegiveis/truncados, desalinhamento, "
        "invasao de areas mobile (topo esquerdo nativo, thumbstick inferior esquerdo 170x170, "
        "pulo inferior direito 150x150). "
        "Retorne JSON com campos: resumo, problemas (lista com {area,severidade,descricao,acao}), "
        "nota_geral (critico|alto|medio|ok). Nao inclua markdown longo."
    )


def endpoint_gemini(modelo: str) -> str:
    url = ler_env("VISION_URL")
    if url:
        return url
    return f"https://generativelanguage.googleapis.com/v1beta/models/{modelo}:generateContent"


def endpoint_openai() -> str:
    url = ler_env("VISION_URL")
    if url:
        return url
    return "https://api.openai.com/v1/chat/completions"


def chamar_gemini(
    chave: str, modelo: str, imagem_b64: str, prompt: str, timeout: int
) -> str:
    url = endpoint_gemini(modelo)
    payload = {
        "contents": [
            {
                "parts": [
                    {"text": prompt},
                    {"inline_data": {"mime_type": "image/png", "data": imagem_b64}},
                ]
            }
        ],
        # >= 4096 para modelos thinking nao truncarem a resposta.
        "generationConfig": {"temperature": 0.1, "maxOutputTokens": MAX_OUTPUT_TOKENS},
    }
    body = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=body,
        headers={
            "Content-Type": "application/json",
            "x-goog-api-key": chave,
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        data = json.loads(resp.read().decode("utf-8", errors="replace"))
    candidates = data.get("candidates") or []
    if not candidates:
        erro("Resposta Gemini sem candidates: " + json.dumps(data)[:800])
    parts = ((candidates[0] or {}).get("content") or {}).get("parts") or []
    textos = []
    for p in parts:
        if not isinstance(p, dict):
            continue
        # Partes de raciocinio (thought=true) e thoughtSignature sao ignoradas.
        if p.get("thought") is True:
            continue
        texto = p.get("text")
        if isinstance(texto, str) and texto:
            textos.append(texto)
    if not textos:
        erro("Resposta Gemini sem texto: " + json.dumps(data)[:800])
    return "\n".join(textos).strip()


def chamar_openai(
    chave: str, modelo: str, imagem_b64: str, prompt: str, timeout: int
) -> str:
    url = endpoint_openai()
    payload = {
        "model": modelo,
        "temperature": 0.1,
        "messages": [
            {
                "role": "user",
                "content": [
                    {"type": "text", "text": prompt},
                    {
                        "type": "image_url",
                        "image_url": {"url": "data:image/png;base64," + imagem_b64},
                    },
                ],
            }
        ],
    }
    body = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=body,
        headers={
            "Content-Type": "application/json",
            "Authorization": "Bearer " + chave,
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        data = json.loads(resp.read().decode("utf-8", errors="replace"))
    choices = data.get("choices") or []
    if not choices:
        erro("Resposta OpenAI sem choices: " + json.dumps(data)[:800])
    message = (choices[0] or {}).get("message") or {}
    content = message.get("content")
    if isinstance(content, str) and content.strip():
        return content.strip()
    if isinstance(content, list):
        textos = [
            c.get("text", "")
            for c in content
            if isinstance(c, dict) and c.get("type") == "text"
        ]
        if textos:
            return "\n".join(textos).strip()
    erro("Resposta OpenAI sem texto: " + json.dumps(data)[:800])
    return ""


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Diagnostico visual textual via API externa."
    )
    parser.add_argument("--imagem", required=True, help="Caminho do PNG")
    parser.add_argument("--foco", required=True, help="O que verificar na imagem")
    parser.add_argument(
        "--provedor",
        default="",
        choices=["", "gemini", "openai"],
        help="gemini ou openai",
    )
    parser.add_argument(
        "--saida",
        default="text",
        choices=["text", "json", "md"],
        help="Formato de saida",
    )
    parser.add_argument(
        "--timeout", type=int, default=60, help="Timeout HTTP em segundos"
    )
    parser.add_argument(
        "--modelo",
        default="",
        help="Modelo Gemini (padrao: VISION_MODEL ou cadeia validada com fallback).",
    )
    args = parser.parse_args()

    caminho = Path(args.imagem)
    if not caminho.exists() or not caminho.is_file():
        erro(f"Imagem nao encontrada: {caminho}", 2)

    provedor = escolher_provedor(args.provedor)
    modelo = args.modelo.strip() or ler_env("VISION_MODEL").strip()
    if provedor == "gemini":
        if not modelo:
            modelo = MODELOS_GEMINI_PADRAO[0]
        modelos = [modelo] + [m for m in MODELOS_GEMINI_PADRAO if m != modelo]
    else:
        if not modelo:
            erro(
                "VISION_MODEL nao definido. Defina a variavel de ambiente com o ID do modelo de visao.",
                2,
            )
        modelos = [modelo]

    if provedor == "gemini":
        chave = ler_env("VISION_API_KEY") or ler_env("GEMINI_API_KEY")
        if not chave:
            erro("Chave ausente. Defina VISION_API_KEY ou GEMINI_API_KEY.", 2)
    else:
        chave = ler_env("VISION_API_KEY") or ler_env("OPENAI_API_KEY")
        if not chave:
            erro("Chave ausente. Defina VISION_API_KEY ou OPENAI_API_KEY.", 2)

    imagem_bytes = caminho.read_bytes()
    if not imagem_bytes:
        erro(f"Imagem vazia: {caminho}", 2)
    imagem_b64 = base64.b64encode(imagem_bytes).decode("ascii")
    prompt = montar_prompt(args.foco)

    texto = None
    if provedor == "gemini":
        ultimo_erro = ""
        for indice, modelo_atual in enumerate(modelos):
            tem_proximo = indice + 1 < len(modelos)
            try:
                texto = chamar_gemini(
                    chave, modelo_atual, imagem_b64, prompt, args.timeout
                )
                break
            except urllib.error.HTTPError as exc:
                detalhe = exc.read().decode("utf-8", errors="replace")[:800]
                ultimo_erro = f"Erro HTTP {exc.code} ao chamar API de visao: {detalhe}"
                if exc.code in COOLDOWN_HTTP_GEMINI and tem_proximo:
                    continue
                erro(ultimo_erro, 3)
            except urllib.error.URLError as exc:
                ultimo_erro = f"Erro de rede ao chamar API de visao: {exc}"
                if tem_proximo:
                    continue
                erro(ultimo_erro, 3)
            except TimeoutError:
                ultimo_erro = "Timeout ao chamar API de visao."
                if tem_proximo:
                    continue
                erro(ultimo_erro, 3)
        if texto is None:
            erro(ultimo_erro or "Nenhum modelo Gemini respondeu.", 3)
    else:
        try:
            texto = chamar_openai(chave, modelos[0], imagem_b64, prompt, args.timeout)
        except urllib.error.HTTPError as exc:
            detalhe = exc.read().decode("utf-8", errors="replace")[:800]
            erro(f"Erro HTTP {exc.code} ao chamar API de visao: {detalhe}", 3)
        except urllib.error.URLError as exc:
            erro(f"Erro de rede ao chamar API de visao: {exc}", 3)
        except TimeoutError:
            erro("Timeout ao chamar API de visao.", 3)

    if args.saida == "json":
        # Tenta repassar JSON puro; se nao for JSON, embrulha.
        try:
            parsed = json.loads(texto)
            sys.stdout.write(json.dumps(parsed, ensure_ascii=False, indent=2) + "\n")
            return
        except Exception:
            sys.stdout.write(
                json.dumps({"texto": texto}, ensure_ascii=False, indent=2) + "\n"
            )
            return

    sys.stdout.write(texto.strip() + "\n")


if __name__ == "__main__":
    main()
