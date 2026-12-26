#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Envia os SFX preparados do manifesto para o Roblox via Open Cloud Assets API.

SEGURO POR PADRAO: sem --confirmar o script apenas valida o manifesto e mostra
o plano (dry-run); nenhuma chamada de upload e feita.

Fluxo real (quando aprovado):
  1. le .env / ambiente: ROBLOX_OPEN_CLOUD_API_KEY, ROBLOX_CREATOR_USER_ID
     (ou ROBLOX_CREATOR_GROUP_ID);
  2. para cada som sem roblox_asset_id, le por padrao a copia preparada em
     assets/sfx/upload/ (gerada por tools/preparar_sfx_upload.py, nunca os
     originais de assets/sfx/), exige arquivo existente e bytes > 0 e envia
     POST https://apis.roblox.com/assets/v1/assets (multipart: request + fileContent);
  3. consulta GET https://apis.roblox.com/assets/v1/operations/{operationId}
     ate concluir e grava o assetId em assets/sfx/manifesto_sfx.json;
  4. imprime os IDs e o destino exato (src/shared/config/SfxConfig.luau) para
     preencher Id = "rbxassetid://<id_real>" nos 15 eventos; Sons.luau segue
     como fallback local e SfxPlayer.luau aplica pitch/cooldown/vozes (ADR-006).

A chave nunca e impressa. A API de Audio aceita mp3/ogg/wav/flac ate 7 min;
o limite mensal e 100 uploads (conta verificada por ID) ou 10 (sem verificacao).
O endpoint e beta e pode mudar; confira docs/cloud/guides/usage-assets antes.

Uso:
    python tools/preparar_sfx_upload.py
    python tools/subir_sfx_roblox.py
    python tools/subir_sfx_roblox.py --evento ui_click --confirmar
"""

from __future__ import annotations

import argparse
import json
import mimetypes
import os
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path
from typing import Any

RAIZ = Path(__file__).resolve().parents[1]
ARQ_ENV = RAIZ / ".env"
MANIFESTO = RAIZ / "assets" / "sfx" / "manifesto_sfx.json"
PASTA_UPLOAD_PADRAO = RAIZ / "assets" / "sfx" / "upload"
URL_ASSETS = "https://apis.roblox.com/assets/v1/assets"
URL_OPERACOES = "https://apis.roblox.com/assets/v1/operations"

MIME_POR_EXT = {
    ".mp3": "audio/mpeg",
    ".ogg": "audio/ogg",
    ".wav": "audio/wav",
    ".flac": "audio/flac",
}


def preparar_console() -> None:
    if hasattr(sys.stdout, "reconfigure"):
        try:
            sys.stdout.reconfigure(encoding="utf-8")
            sys.stderr.reconfigure(encoding="utf-8")
        except Exception:
            pass


def log(mensagem: str = "") -> None:
    print(mensagem, flush=True)


def carregar_env() -> None:
    """Le .env linha a linha; variaveis ja no ambiente tem prioridade."""
    if not ARQ_ENV.exists():
        return
    for bruta in ARQ_ENV.read_text(encoding="utf-8", errors="replace").splitlines():
        linha = bruta.strip()
        if not linha or linha.startswith("#") or "=" not in linha:
            continue
        chave, valor = linha.split("=", 1)
        chave = chave.strip()
        valor = valor.strip().strip('"').strip("'")
        if chave and chave not in os.environ:
            os.environ[chave] = valor


def ler_variavel(nome: str) -> str:
    return os.environ.get(nome, "").strip()


def http_simples(
    url: str,
    *,
    metodo: str = "GET",
    headers: dict[str, str] | None = None,
    corpo: bytes | None = None,
    timeout: int = 60,
) -> tuple[int, dict[str, str], bytes]:
    """Requisicao com fallback sem proxy apenas em HTTP 403 do proxy local."""
    req = urllib.request.Request(url, data=corpo, headers=headers or {}, method=metodo)
    proxies = urllib.request.getproxies()
    tentativas = [proxies, {}] if proxies else [{}]
    ultimo: Exception | None = None
    for indice, proxy in enumerate(tentativas):
        opener = urllib.request.build_opener(urllib.request.ProxyHandler(proxy))
        try:
            with opener.open(req, timeout=timeout) as resp:
                return resp.status, dict(resp.headers), resp.read()
        except urllib.error.HTTPError as erro:
            corpo_erro = erro.read()
            if erro.code == 403 and indice == 0 and len(tentativas) > 1:
                ultimo = erro
                continue
            return erro.code, dict(erro.headers), corpo_erro
        except Exception as erro:
            ultimo = erro
            break
    raise RuntimeError(f"Falha de rede em {url}: {ultimo}")


def montar_multipart(
    campos: dict[str, str], arquivo_campo: str, caminho: Path, mime: str
) -> tuple[bytes, str]:
    """Monta body multipart/form-data com campo JSON + arquivo."""
    fronteira = f"----AetherForgeSFX{uuid.uuid4().hex}"
    partes: list[bytes] = []
    for nome, valor in campos.items():
        partes.append(f"--{fronteira}\r\n".encode())
        partes.append(f'Content-Disposition: form-data; name="{nome}"\r\n\r\n'.encode())
        partes.append(valor.encode("utf-8"))
        partes.append(b"\r\n")
    partes.append(f"--{fronteira}\r\n".encode())
    partes.append(
        f'Content-Disposition: form-data; name="{arquivo_campo}"; filename="{caminho.name}"\r\n'.encode()
    )
    partes.append(f"Content-Type: {mime}\r\n\r\n".encode())
    partes.append(caminho.read_bytes())
    partes.append(b"\r\n")
    partes.append(f"--{fronteira}--\r\n".encode())
    return b"".join(partes), f"multipart/form-data; boundary={fronteira}"


def extrair_asset_id(dados: Any) -> str | None:
    """Procura assetId em respostas diretas ou dentro da operacao concluida."""
    if not isinstance(dados, dict):
        return None
    for chave in ("assetId", "assetID"):
        valor = dados.get(chave)
        if valor is not None and str(valor).strip():
            return str(valor).strip()
    for chave in ("response", "result", "output"):
        achado = extrair_asset_id(dados.get(chave))
        if achado:
            return achado
    return None


def extrair_operation_id(dados: Any) -> str | None:
    if not isinstance(dados, dict):
        return None
    for chave in ("operationId", "operation_id", "name", "path"):
        valor = dados.get(chave)
        if isinstance(valor, str) and valor.strip():
            texto = valor.strip()
            return texto.rsplit("/", 1)[-1] if "/" in texto else texto
    return None


def mensagem_erro(corpo: bytes) -> str:
    texto = corpo.decode("utf-8", "replace")
    try:
        dados = json.loads(texto)
        if isinstance(dados, dict):
            mensagens = dados.get("message") or dados.get("error") or dados
            return json.dumps(mensagens, ensure_ascii=False)[:600]
    except json.JSONDecodeError:
        pass
    return texto[:600]


def aguardar_operacao(
    chave: str, operation_id: str, tentativas: int = 20, espera: float = 3.0
) -> dict[str, Any] | None:
    url = f"{URL_OPERACOES}/{operation_id}"
    for tentativa in range(tentativas):
        status, _, corpo = http_simples(
            url, headers={"x-api-key": chave, "Accept": "application/json"}
        )
        if status != 200:
            log(f"    operacao {operation_id}: HTTP {status} {mensagem_erro(corpo)}")
            return None
        dados = json.loads(corpo.decode("utf-8", "replace"))
        asset_id = extrair_asset_id(dados)
        if asset_id:
            return {"assetId": asset_id, "dados": dados}
        if dados.get("done") is True:
            log(
                f"    operacao concluida sem assetId identificavel: {json.dumps(dados, ensure_ascii=False)[:400]}"
            )
            return None
        if tentativa < tentativas - 1:
            time.sleep(espera)
    log(f"    operacao {operation_id}: tempo esgotado aguardando conclusao")
    return None


def enviar_um(
    chave: str, criador: dict[str, str], som: dict[str, Any], caminho: Path
) -> str | None:
    ext = caminho.suffix.lower()
    mime = (
        MIME_POR_EXT.get(ext)
        or mimetypes.guess_type(caminho.name)[0]
        or "application/octet-stream"
    )
    if not mime.startswith("audio/"):
        log(f"    arquivo nao parece audio ({mime}); ignorando")
        return None
    evento = som.get("evento", caminho.stem)
    slug = som.get("slug") or "sem-slug"
    pedido = {
        "assetType": "Audio",
        "displayName": f"Aether Forge - {evento} ({slug})",
        "description": f"SFX CC0 1.0 via SFXMint: {slug} - {som.get('sfxmint_url') or ''}".strip(),
        "creationContext": {"creator": criador},
    }
    corpo, content_type = montar_multipart(
        {"request": json.dumps(pedido, ensure_ascii=False)},
        "fileContent",
        caminho,
        mime,
    )
    status, _, resposta = http_simples(
        URL_ASSETS,
        metodo="POST",
        headers={
            "x-api-key": chave,
            "Content-Type": content_type,
            "Accept": "application/json",
        },
        corpo=corpo,
        timeout=120,
    )
    if status not in (200, 201, 202):
        log(f"    upload falhou: HTTP {status} {mensagem_erro(resposta)}")
        return None
    dados = json.loads(resposta.decode("utf-8", "replace"))
    asset_id = extrair_asset_id(dados)
    if asset_id:
        return asset_id
    operation_id = extrair_operation_id(dados)
    if not operation_id:
        log(
            f"    resposta sem operationId/assetId: {json.dumps(dados, ensure_ascii=False)[:500]}"
        )
        return None
    log(f"    operacao {operation_id} criada; aguardando moderacao/processamento...")
    resultado = aguardar_operacao(chave, operation_id)
    return resultado["assetId"] if resultado else None


def caminho_exibicao(caminho: Path) -> str:
    try:
        return caminho.resolve().relative_to(RAIZ).as_posix()
    except ValueError:
        return str(caminho)


def mostrar_destino_sfx_config(sons: list[dict[str, Any]]) -> None:
    """Lembra onde os IDs reais entram no jogo depois do upload (nunca inventar IDs)."""
    prontos = [s for s in sons if str(s.get("roblox_asset_id") or "").strip()]
    log(
        "Depois do upload real, copie os IDs para src/shared/config/SfxConfig.luau "
        "(campo Id de cada evento; Id vazio = no-op seguro)."
    )
    for som in prontos:
        log(f'  {som.get("evento")}: Id = "rbxassetid://{som["roblox_asset_id"]}"')


def main(argv: list[str] | None = None) -> int:
    preparar_console()
    parser = argparse.ArgumentParser(
        description="Upload seguro de SFX do Aether Forge para o Roblox (Open Cloud)."
    )
    parser.add_argument(
        "--pasta-upload",
        type=Path,
        default=PASTA_UPLOAD_PADRAO,
        help="Pasta com os arquivos preparados (padrao: assets/sfx/upload).",
    )
    parser.add_argument(
        "--dry-run", action="store_true", help="Apenas mostra o plano (padrao)."
    )
    parser.add_argument(
        "--confirmar",
        action="store_true",
        help="Envia de verdade; cria assets permanentes no Roblox.",
    )
    parser.add_argument(
        "--evento", action="append", help="Limita a um ou mais eventos (ex.: ui_click)."
    )
    parser.add_argument(
        "--reenviar",
        action="store_true",
        help="Reenvia mesmo se ja tiver roblox_asset_id.",
    )
    args = parser.parse_args(argv)

    if not MANIFESTO.exists():
        log(f"[PENDENTE] Manifesto nao encontrado: {MANIFESTO}")
        return 2
    dados = json.loads(MANIFESTO.read_text(encoding="utf-8"))
    sons = dados.get("sons") or []
    if args.evento:
        alvos = set(args.evento)
        sons = [s for s in sons if s.get("evento") in alvos]

    carregar_env()
    chave = ler_variavel("ROBLOX_OPEN_CLOUD_API_KEY")
    usuario = ler_variavel("ROBLOX_CREATOR_USER_ID")
    grupo = ler_variavel("ROBLOX_CREATOR_GROUP_ID")
    criador = {"userId": usuario} if usuario else ({"groupId": grupo} if grupo else {})
    if not usuario and not grupo:
        log(
            "[PENDENTE] Defina ROBLOX_CREATOR_USER_ID (ou ROBLOX_CREATOR_GROUP_ID) no .env."
        )
        return 2

    pasta_upload = args.pasta_upload.resolve()
    plano: list[tuple[dict[str, Any], Path]] = []
    nao_preparados: list[str] = []
    for som in sons:
        evento = str(som.get("evento") or "?")
        if not som.get("slug"):
            log(f"[IGNORADO] {evento}: sem slug curado no manifesto")
            continue
        if som.get("roblox_asset_id") and not args.reenviar:
            log(
                f"[OK] {evento}: ja tem roblox_asset_id={som['roblox_asset_id']} (use --reenviar se preciso)"
            )
            continue
        if som.get("arquivo_baixado") is not True:
            log(
                f"[NAO PREPARADO] {evento}: ainda nao baixado no manifesto (arquivo_baixado=false)"
            )
            nao_preparados.append(evento)
            continue
        arquivo_rel = str(som.get("arquivo_local") or "")
        if not arquivo_rel:
            log(f"[NAO PREPARADO] {evento}: sem arquivo_local no manifesto")
            nao_preparados.append(evento)
            continue
        caminho = pasta_upload / Path(arquivo_rel).name
        if not caminho.exists():
            log(
                f"[NAO PREPARADO] {evento}: ausente em {caminho} (rode python tools/preparar_sfx_upload.py)"
            )
            nao_preparados.append(evento)
            continue
        tamanho = caminho.stat().st_size
        if tamanho <= 0:
            log(
                f"[NAO PREPARADO] {evento}: arquivo com 0 bytes em {caminho} (rode python tools/preparar_sfx_upload.py)"
            )
            nao_preparados.append(evento)
            continue
        if caminho.suffix.lower() not in MIME_POR_EXT:
            log(
                f"[IGNORADO] {evento}: extensao nao suportada para Audio ({caminho.suffix})"
            )
            continue
        plano.append((som, caminho))

    if nao_preparados:
        log(
            f"AVISO: {len(nao_preparados)}/{len(sons)} evento(s) do manifesto sem arquivo preparado em "
            f"{pasta_upload}: {', '.join(nao_preparados)}"
        )
        log(
            "Rode `python tools/preparar_sfx_upload.py` antes do upload; os originais em assets/sfx/ nao sao enviados."
        )
    log(
        f"Plano de upload: {len(plano)} arquivo(s); criador={'userId' if usuario else 'groupId'}; chave={'presente' if chave else 'AUSENTE'}"
    )
    for som, caminho in plano:
        log(
            f"  - {som['evento']}: {caminho_exibicao(caminho)} ({caminho.stat().st_size} bytes) -> Audio"
        )
    if not plano:
        log("Nada a enviar.")
        mostrar_destino_sfx_config(sons)
        return 0
    if not chave:
        log(
            "[PENDENTE] ROBLOX_OPEN_CLOUD_API_KEY ausente no .env; nenhum upload feito."
        )
        return 2
    if not args.confirmar or args.dry_run:
        log(
            "DRY-RUN: nenhum asset foi criado. Rode com --confirmar somente apos aprovar os sons e conferir o limite mensal."
        )
        mostrar_destino_sfx_config(sons)
        return 0

    # Confirmacao explicita: uploads no Roblox sao permanentes.
    log(
        "ATENCAO: uploads criam assets permanentes no Roblox. Iniciando por --confirmar..."
    )
    enviados = 0
    falhas = 0
    for som, caminho in plano:
        log(f"  -> {som['evento']} ({caminho.name})")
        asset_id = enviar_um(chave, criador, som, caminho)
        if asset_id:
            som["roblox_asset_id"] = asset_id
            som["roblox_content_id"] = f"rbxassetid://{asset_id}"
            enviados += 1
            log(f"     OK assetId={asset_id} rbxassetid://{asset_id}")
        else:
            falhas += 1
            log("     FALHOU (veja mensagem acima)")
        MANIFESTO.write_text(
            json.dumps(dados, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
            newline="\n",
        )
    log(
        f"Resumo: {enviados} enviado(s), {falhas} falha(s). Manifesto atualizado em {MANIFESTO}"
    )
    mostrar_destino_sfx_config(sons)
    return 0 if falhas == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
