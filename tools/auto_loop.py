#!/usr/bin/env python3
"""Loop automatico seguro para o OpenCode com supervisor Gemini.

O script executa uma rodada do OpenCode (CLI real), coleta a evidencia do Git,
pede ao Gemini o proximo prompt em JSON estrito e repete por um numero limitado
de rodadas. Apenas a biblioteca padrao do Python e usada.

Seguranca:
- nenhuma chave e gravada ou impressa; GEMINI_API_KEY vem do ambiente ou do
  registro User do Windows, somente em memoria;
- prompts sao gravados em arquivo antes da chamada ao OpenCode (seguro no
  Windows) e os logs ficam em .opencode/auto_loop_logs/ (ignorado pelo Git);
- um arquivo STOP_LOOP na raiz, em .opencode/ ou em .opencode/auto_loop_logs/
  encerra o loop no proximo ponto seguro.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timedelta
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
LOGS_DIR = ROOT / ".opencode" / "auto_loop_logs"
STATUS_PATH = LOGS_DIR / "status.json"
MODELOS_ESTADO_PATH = LOGS_DIR / "modelos_estado.json"
BG_LOG_PATH = LOGS_DIR / "bg.log"
BG_PID_PATH = LOGS_DIR / "bg.pid"
STOP_LOOP_CANDIDATOS = (
    ROOT / "STOP_LOOP",
    ROOT / ".opencode" / "STOP_LOOP",
    LOGS_DIR / "STOP_LOOP",
)

GEMINI_ENDPOINT = (
    "https://generativelanguage.googleapis.com/v1beta/models/{modelo}:generateContent"
)
MAX_OUTPUT_TOKENS = 8192
MAX_SAIDA_CONTEXTO = 12000
TIMEOUT_HTTP_GEMINI = 180

# Erro de limite/cota do OpenCode: repete a MESMA rodada em vez de gastar
# chamada ao supervisor Gemini. A espera e curta e fatiada para respeitar
# STOP_LOOP no meio.
LIMITE_PADROES_RE = re.compile(
    r"(?i)(FreeUsageLimitError|HTTP\s*429|status\s*429|rate limit|"
    r"quota exceeded|too many requests|retryAfterMs)"
)
RETRY_AFTER_MS_RE = re.compile(
    r"""retryAfterMs["']?\s*[:=]\s*["']?(\d+)""", re.IGNORECASE
)
ESPERA_LIMITE_PADRAO = 180
MAX_ESPERA_LIMITE_PADRAO = 600
FATIA_ESPERA_LIMITE = 2

FAIXAS = ("leve", "padrao", "pesada")
FAIXA_DESC = {
    "pesada": ("pesada", "padrao", "leve"),
    "padrao": ("padrao", "leve"),
    "leve": ("leve",),
}
FAIXA_UP = {"leve": "padrao", "padrao": "pesada", "pesada": "pesada"}

# Cadeias validadas com uma chamada real minima na GEMINI_API_KEY (2026-12-19).
# Apenas modelos que responderam OK: 3.5-flash-lite, flash-lite-latest,
# 3.8-flash, helium e 4-hydrogen. gemini-4-helium e alias do helium (mesmo
# modelVersion), por isso nao entra; 3.7/3.6 expiraram no teste, 3.5-flash deu
# 503 e 4-carbon/4-neon/pro-latest/3.1-pro-preview deram 429.
MODEL_CHAINS = {
    "leve": [
        "gemini-3.5-flash-lite",
        "gemini-flash-lite-latest",
    ],
    "padrao": [
        "gemini-3.8-flash",
        "gemini-3.5-flash-lite",
    ],
    "pesada": [
        "gemini-helium",
        "gemini-4-hydrogen",
        "gemini-3.8-flash",
        "gemini-3.5-flash-lite",
    ],
}

COOLDOWNS_HTTP = {
    403: 24 * 60 * 60,
    404: 24 * 60 * 60,
    503: 5 * 60,
    429: 30 * 60,
}

HEAVY_OBJETIVO_RE = re.compile(
    r"(?i)(revis[aã]o\s+final|revisao\s+final|arquitetura|"
    r"m[uú]ltiplos\s+bugs\s+cr[ií]ticos|multiplos\s+bugs\s+criticos|"
    r"bugs\s+cr[ií]ticos|auditoria\s+final|refatora[cç][aã]o\s+(?:ampla|geral))"
)
LIGHT_OBJETIVO_RE = re.compile(
    r"(?i)(\bstatus\b|checa(?:r|gem)|verifica(?:r|cao)|check(?:ar)?|"
    r"\bdocs?\b|documenta[cç][aã]o|somente\s+leitura|sem\s+editar|"
    r"listar|diagn[oó]stico|inspecionar)"
)


class ErroSupervisor(Exception):
    """Falha geral ao obter uma resposta valida do supervisor."""


class FalhaHTTP(ErroSupervisor):
    def __init__(self, http: int, mensagem: str) -> None:
        super().__init__(f"HTTP {http}: {mensagem}")
        self.http = http
        self.mensagem = mensagem


class FalhaRede(ErroSupervisor):
    pass


class JSONInvalido(ErroSupervisor):
    def __init__(self, mensagem: str, texto: str = "") -> None:
        super().__init__(mensagem)
        self.texto = texto


def configurar_utf8() -> None:
    for fluxo in (sys.stdout, sys.stderr):
        try:
            fluxo.reconfigure(encoding="utf-8", errors="replace")  # type: ignore[attr-defined]
        except Exception:
            pass


def iso_agora() -> str:
    return datetime.now().astimezone().isoformat(timespec="seconds")


def iso_do_epoch(epoch: float) -> str:
    try:
        return datetime.fromtimestamp(epoch).astimezone().isoformat(timespec="seconds")
    except Exception:
        return str(epoch)


def log(mensagem: str) -> None:
    print(f"[auto_loop] {mensagem}", flush=True)


def truncar(texto: str, limite: int) -> str:
    texto = texto or ""
    if len(texto) <= limite:
        return texto
    return texto[-limite:]


def ler_env(nome: str) -> str:
    """Le do processo ou, no Windows, do ambiente User sem imprimir valores."""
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
                texto = str(bruto).strip()
                if texto:
                    return texto
        except Exception:
            pass
    return ""


def garantir_logs_dir() -> None:
    LOGS_DIR.mkdir(parents=True, exist_ok=True)


def escrever_json_atomico(caminho: Path, dados: Any) -> None:
    garantir_logs_dir()
    temporario = caminho.with_name(f"{caminho.name}.tmp-{os.getpid()}")
    texto = json.dumps(dados, ensure_ascii=False, indent=2) + "\n"
    temporario.write_text(texto, encoding="utf-8")
    os.replace(temporario, caminho)


def ler_json(caminho: Path, padrao: Any) -> Any:
    try:
        return json.loads(caminho.read_text(encoding="utf-8"))
    except Exception:
        return padrao


def stop_loop_presente() -> str | None:
    for caminho in STOP_LOOP_CANDIDATOS:
        try:
            if caminho.exists():
                return str(caminho)
        except Exception:
            continue
    return None


# ---------------------------------------------------------------------------
# Modelos e cooldowns
# ---------------------------------------------------------------------------


def cadeias_modelos() -> dict[str, list[str]]:
    cadeias = {faixa: list(modelos) for faixa, modelos in MODEL_CHAINS.items()}
    global_override = ler_env("SUPERVISOR_MODEL")
    if global_override:
        modelos = [m.strip() for m in global_override.split(",") if m.strip()]
        if modelos:
            for faixa in cadeias:
                cadeias[faixa] = list(modelos)
    for faixa, variavel in (
        ("leve", "SUPERVISOR_MODEL_LEVE"),
        ("padrao", "SUPERVISOR_MODEL_PADRAO"),
        ("pesada", "SUPERVISOR_MODEL_PESADA"),
    ):
        override = ler_env(variavel)
        if override:
            modelos = [m.strip() for m in override.split(",") if m.strip()]
            if modelos:
                cadeias[faixa] = modelos
    return cadeias


def carregar_estado_modelos() -> dict[str, Any]:
    dados = ler_json(MODELOS_ESTADO_PATH, {})
    if not isinstance(dados, dict):
        dados = {}
    modelos = dados.get("modelos")
    if not isinstance(modelos, dict):
        modelos = {}
    dados = {"versao": 1, "atualizado_em": iso_agora(), "modelos": modelos}
    return dados


def salvar_estado_modelos(estado: dict[str, Any]) -> None:
    estado["atualizado_em"] = iso_agora()
    escrever_json_atomico(MODELOS_ESTADO_PATH, estado)


def cooldown_ativo(
    estado: dict[str, Any], modelo: str, agora: float | None = None
) -> dict[str, Any] | None:
    modelos = estado.get("modelos") or {}
    info = modelos.get(modelo)
    if not isinstance(info, dict):
        return None
    try:
        ate = float(info.get("ate", 0))
    except Exception:
        return None
    if agora is None:
        agora = time.time()
    if ate > agora:
        return info
    return None


def marcar_cooldown(
    estado: dict[str, Any], modelo: str, http: int, mensagem: str
) -> None:
    segundos = COOLDOWNS_HTTP.get(http)
    if segundos is None:
        return
    agora = time.time()
    ate = agora + segundos
    modelos = estado.setdefault("modelos", {})
    modelos[modelo] = {
        "ate": ate,
        "ate_iso": iso_do_epoch(ate),
        "cooldown_segundos": segundos,
        "http": http,
        "motivo": (mensagem or f"HTTP {http}")[:240],
        "registrado_em": iso_agora(),
    }
    salvar_estado_modelos(estado)


# ---------------------------------------------------------------------------
# Classificacao de faixa e JSON do supervisor
# ---------------------------------------------------------------------------


def classificar_faixa(
    rodada: int,
    exit_code: int,
    git_mudou: bool,
    qtd_arquivos: int,
    sugestao_anterior: str | None,
    falha_json: bool,
    objetivo: str = "",
) -> str:
    """Roteia a faixa sem custo de API.

    pesada: primeira rodada, falha do OpenCode, sem mudanca no Git apos rodada
    de edicao, JSON invalido, sugestao anterior pesada ou objetivo sensivel.
    leve: sugestao anterior leve com sucesso e <=1 arquivo, ou tarefa simples.
    padrao: demais casos.
    """
    texto = (objetivo or "").lower()
    tarefa_simples = bool(LIGHT_OBJETIVO_RE.search(texto)) and not bool(
        HEAVY_OBJETIVO_RE.search(texto)
    )
    try:
        arquivos = int(qtd_arquivos)
    except Exception:
        arquivos = 0

    if rodada == 1:
        return "pesada"
    if exit_code != 0:
        return "pesada"
    if falha_json:
        return "pesada"
    if sugestao_anterior == "pesada":
        return "pesada"
    if HEAVY_OBJETIVO_RE.search(texto):
        return "pesada"
    if not git_mudou and not tarefa_simples:
        return "pesada"
    if (
        sugestao_anterior == "leve" and exit_code == 0 and arquivos <= 1
    ) or tarefa_simples:
        return "leve"
    return "padrao"


def extrair_json(texto: str) -> Any:
    if not isinstance(texto, str) or not texto.strip():
        raise JSONInvalido("resposta vazia do supervisor", texto or "")
    bruto = texto.strip().lstrip("\ufeff")
    # Remove cercas markdown (```json ... ```) antes de tentar json.loads.
    sem_cercas = re.sub(r"^\s*```(?:json)?\s*", "", bruto, flags=re.IGNORECASE)
    sem_cercas = re.sub(r"\s*```\s*$", "", sem_cercas, flags=re.IGNORECASE).strip()
    candidatos = [sem_cercas]
    if sem_cercas != bruto:
        candidatos.append(bruto)
    for candidato in candidatos:
        try:
            return json.loads(candidato)
        except Exception:
            pass
    inicio = sem_cercas.find("{")
    fim = sem_cercas.rfind("}")
    if inicio >= 0 and fim > inicio:
        try:
            return json.loads(sem_cercas[inicio : fim + 1])
        except Exception:
            pass
    raise JSONInvalido("JSON invalido na resposta do supervisor", texto)


def validar_contrato(dados: Any) -> dict[str, str]:
    if not isinstance(dados, dict):
        raise JSONInvalido("contrato do supervisor nao e um objeto JSON")
    obrigatorios = ("status", "motivo", "proxima_complexidade", "proximo_prompt")
    for campo in obrigatorios:
        if campo not in dados:
            raise JSONInvalido(f"campo obrigatorio ausente: {campo}")
    status = dados.get("status")
    if status not in ("CONTINUAR", "CONCLUIDO", "PARAR_HUMANO"):
        raise JSONInvalido(f"status invalido: {status!r}")
    motivo = dados.get("motivo")
    if not isinstance(motivo, str):
        raise JSONInvalido("motivo deve ser string")
    complexidade = dados.get("proxima_complexidade")
    if complexidade not in FAIXAS:
        raise JSONInvalido(f"proxima_complexidade invalida: {complexidade!r}")
    prompt = dados.get("proximo_prompt")
    if not isinstance(prompt, str):
        raise JSONInvalido("proximo_prompt deve ser string")
    prompt = prompt.strip()
    if status == "CONTINUAR" and not prompt:
        raise JSONInvalido("proximo_prompt vazio com status CONTINUAR")
    if status != "CONTINUAR":
        prompt = ""
    return {
        "status": str(status),
        "motivo": motivo.strip(),
        "proxima_complexidade": str(complexidade),
        "proximo_prompt": prompt,
    }


# ---------------------------------------------------------------------------
# API Gemini (stdout do modelo -> JSON estrito)
# ---------------------------------------------------------------------------


def chamar_modelo_gemini(
    chave: str, modelo: str, prompt: str, timeout: int
) -> tuple[str, str, str]:
    url = GEMINI_ENDPOINT.format(modelo=modelo)
    payload = {
        "contents": [{"role": "user", "parts": [{"text": prompt}]}],
        "generationConfig": {
            "temperature": 0.2,
            # >= 4096: modelos thinking gastam tokens de raciocinio antes do JSON.
            "maxOutputTokens": MAX_OUTPUT_TOKENS,
        },
    }
    corpo = json.dumps(payload).encode("utf-8")
    requisicao = urllib.request.Request(
        url,
        data=corpo,
        headers={"Content-Type": "application/json", "x-goog-api-key": chave},
        method="POST",
    )
    try:
        with urllib.request.urlopen(requisicao, timeout=timeout) as resposta:
            dados = json.loads(resposta.read().decode("utf-8", errors="replace"))
    except urllib.error.HTTPError as exc:
        detalhe = ""
        try:
            corpo_erro = exc.read().decode("utf-8", errors="replace")
            erro = json.loads(corpo_erro).get("error") or {}
            detalhe = str(erro.get("message") or corpo_erro)[:500]
        except Exception:
            detalhe = str(exc.reason)
        raise FalhaHTTP(int(exc.code), detalhe) from None
    except (urllib.error.URLError, TimeoutError, OSError) as exc:
        raise FalhaRede(f"falha de rede: {type(exc).__name__}") from None

    candidatos = dados.get("candidates") or []
    if not candidatos:
        feedback = dados.get("promptFeedback") or {}
        raise JSONInvalido(
            f"Gemini sem candidates (bloqueio={feedback.get('blockReason')})"
        )
    primeiro = candidatos[0] or {}
    conteudo = primeiro.get("content") or {}
    partes = conteudo.get("parts") or []
    textos: list[str] = []
    for parte in partes:
        if not isinstance(parte, dict):
            continue
        # Partes de raciocinio (thought=true) e thoughtSignature sao ignoradas.
        if parte.get("thought") is True:
            continue
        texto = parte.get("text")
        if isinstance(texto, str) and texto:
            textos.append(texto)
    resposta = "\n".join(textos).strip()
    versao = str(dados.get("modelVersion") or modelo)
    motivo_fim = str(primeiro.get("finishReason") or "")
    return resposta, versao, motivo_fim


def _tentar_faixa(
    chave: str,
    cadeias: dict[str, list[str]],
    faixa: str,
    prompt: str,
    estado: dict[str, Any],
    pular_modelos: set[str],
    log_cb: Any,
) -> dict[str, Any]:
    """Tenta a faixa descendo para faixas mais leves em cooldown/falha."""
    for nivel in FAIXA_DESC[faixa]:
        for modelo in cadeias.get(nivel, []):
            if modelo in pular_modelos:
                continue
            ativo = cooldown_ativo(estado, modelo)
            if ativo:
                log_cb(
                    f"modelo {modelo} ({nivel}) em cooldown ate {ativo.get('ate_iso', '?')} "
                    f"[{ativo.get('motivo', '?')}]; pulando"
                )
                continue
            inicio = time.time()
            try:
                texto, versao, motivo_fim = chamar_modelo_gemini(
                    chave, modelo, prompt, TIMEOUT_HTTP_GEMINI
                )
            except FalhaHTTP as exc:
                if exc.http in COOLDOWNS_HTTP:
                    marcar_cooldown(estado, modelo, exc.http, exc.mensagem)
                    log_cb(
                        f"modelo {modelo} ({nivel}) HTTP {exc.http}; "
                        f"cooldown {COOLDOWNS_HTTP[exc.http] // 60} min"
                    )
                else:
                    log_cb(
                        f"modelo {modelo} ({nivel}) HTTP {exc.http}: {exc.mensagem[:160]}"
                    )
                continue
            except FalhaRede as exc:
                log_cb(f"modelo {modelo} ({nivel}) falha de rede: {exc}")
                continue
            duracao = round(time.time() - inicio, 1)
            try:
                contrato = validar_contrato(extrair_json(texto))
            except JSONInvalido as exc:
                log_cb(
                    f"modelo {modelo} ({nivel}) devolveu JSON invalido ({duracao}s): {exc}"
                )
                return {
                    "tipo": "json_invalido",
                    "nivel": nivel,
                    "modelo": modelo,
                    "versao": versao,
                    "erro": str(exc),
                    "texto": texto,
                    "motivo_fim": motivo_fim,
                }
            log_cb(
                f"supervisor OK: modelo={modelo} versao={versao} nivel={nivel} "
                f"status={contrato['status']} ({duracao}s)"
            )
            return {
                "tipo": "ok",
                "contrato": contrato,
                "nivel": nivel,
                "modelo": modelo,
                "versao": versao,
                "motivo_fim": motivo_fim,
            }
    return {"tipo": "indisponivel"}


def consultar_supervisor(
    chave: str,
    cadeias: dict[str, list[str]],
    faixa_inicial: str,
    prompt: str,
    estado: dict[str, Any],
    log_cb: Any = log,
) -> dict[str, Any]:
    """Chama o supervisor com fallback/cooldown e 1 retry de JSON invalido."""
    resultado = _tentar_faixa(
        chave, cadeias, faixa_inicial, prompt, estado, set(), log_cb
    )
    if resultado["tipo"] == "ok":
        return resultado
    if resultado["tipo"] == "json_invalido":
        nivel = str(resultado["nivel"])
        modelo_ruim = str(resultado["modelo"])
        retry_faixa = FAIXA_UP.get(nivel, "pesada")
        log_cb(
            f"JSON invalido em {modelo_ruim} ({nivel}); "
            f"1 retry subindo para faixa {retry_faixa} (sem repetir {modelo_ruim})"
        )
        retry = _tentar_faixa(
            chave,
            cadeias,
            retry_faixa,
            prompt,
            estado,
            {modelo_ruim},
            log_cb,
        )
        if retry["tipo"] == "ok":
            retry["retry_json_invalido"] = True
            retry["modelo_anterior_invalido"] = modelo_ruim
            return retry
        if retry["tipo"] == "json_invalido":
            raise JSONInvalido(
                f"JSON invalido apos retry ({modelo_ruim} -> {retry.get('modelo')}): {retry.get('erro')}",
                str(retry.get("texto") or ""),
            )
        raise ErroSupervisor(
            f"JSON invalido em {modelo_ruim} e nenhum modelo disponivel no retry {retry_faixa}"
        )
    raise ErroSupervisor(
        f"nenhum modelo disponivel nas faixas {FAIXA_DESC[faixa_inicial]} "
        "(cooldown ou falha HTTP/rede)"
    )


# ---------------------------------------------------------------------------
# Git, OpenCode e evidencia
# ---------------------------------------------------------------------------


def rodar_git(argumentos: list[str]) -> tuple[int, str]:
    try:
        proc = subprocess.run(
            ["git", *argumentos],
            cwd=str(ROOT),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=30,
        )
        return proc.returncode, (proc.stdout or "").strip()
    except Exception as exc:
        return 1, f"[git falhou: {type(exc).__name__}: {exc}]"


def coletar_git() -> dict[str, str]:
    _, status = rodar_git(["status", "-s"])
    _, diff_stat = rodar_git(["diff", "--stat"])
    return {"status": status, "diff_stat": diff_stat}


def _linhas_status(texto: str) -> dict[str, str]:
    arquivos: dict[str, str] = {}
    for linha in (texto or "").splitlines():
        linha = linha.rstrip()
        if not linha:
            continue
        caminho = linha[3:].strip() if len(linha) > 3 else linha
        # Renames aparecem como "antigo -> novo"; guarda o destino.
        if " -> " in caminho:
            caminho = caminho.split(" -> ", 1)[1].strip()
        arquivos[caminho] = linha
    return arquivos


def _arquivos_diff_stat(texto: str) -> dict[str, str]:
    arquivos: dict[str, str] = {}
    for linha in (texto or "").splitlines():
        if "|" not in linha:
            continue
        nome = linha.split("|", 1)[0].strip()
        if nome:
            arquivos[nome] = linha.strip()
    return arquivos


def contar_arquivos_rodada(antes: dict[str, str], depois: dict[str, str]) -> int:
    st_antes = _linhas_status(antes.get("status", ""))
    st_depois = _linhas_status(depois.get("status", ""))
    ds_antes = _arquivos_diff_stat(antes.get("diff_stat", ""))
    ds_depois = _arquivos_diff_stat(depois.get("diff_stat", ""))
    alterados: set[str] = set()
    for caminho, linha in st_depois.items():
        if st_antes.get(caminho) != linha:
            alterados.add(caminho)
    for caminho in st_antes:
        if caminho not in st_depois:
            alterados.add(caminho)
    for caminho, linha in ds_depois.items():
        if ds_antes.get(caminho) != linha:
            alterados.add(caminho)
    for caminho in ds_antes:
        if caminho not in ds_depois:
            alterados.add(caminho)
    return len(alterados)


def git_mudou_entre(antes: dict[str, str], depois: dict[str, str]) -> bool:
    return antes.get("status", "") != depois.get("status", "") or antes.get(
        "diff_stat", ""
    ) != depois.get("diff_stat", "")


def resolver_opencode() -> str:
    for variavel in ("OPENCODE_BIN", "OPENCODE_CLI"):
        override = ler_env(variavel)
        if override:
            return override
    which = shutil.which("opencode")
    if which and not _eh_stub_opencode(which):
        return which
    local = ler_env("LOCALAPPDATA")
    candidatos: list[Path] = []
    if local:
        base = Path(local)
        candidatos.extend(
            [
                base / "Programs" / "OpenCode Rune" / "opencode-cli.exe",
                base
                / "Programs"
                / "ai.opencode.desktop"
                / "resources"
                / "opencode-cli.exe",
                base / "opencode" / "bin" / "opencode.exe",
                base / "Programs" / "opencode" / "opencode.exe",
            ]
        )
    candidatos.extend(
        [
            Path.home() / ".local" / "bin" / "opencode.exe",
            Path.home() / ".opencode" / "bin" / "opencode.exe",
        ]
    )
    for candidato in candidatos:
        try:
            if candidato.is_file():
                return str(candidato)
        except Exception:
            continue
    return "opencode"


def _eh_stub_opencode(caminho: str) -> bool:
    try:
        p = Path(caminho)
        texto = str(p).lower().replace("/", "\\")
        if "opencode-infinite\\bin" in texto and p.suffix.lower() in (".cmd", ".bat"):
            return p.stat().st_size < 2048
    except Exception:
        pass
    return False


def montar_cmd_opencode(
    executavel: str, prompt: str, prompt_file: Path, rodada: int
) -> list[str]:
    cmd = [
        executavel,
        "run",
        "--auto",
        "--format",
        "json",
        "--archived",
        "--title",
        f"Aether auto-loop r{rodada:02d}",
    ]
    modelo_opencode = ler_env("OPENCODE_MODEL")
    if modelo_opencode:
        cmd.extend(["--model", modelo_opencode])
    # Limite do Windows: prompt muito longo vai como anexo + mensagem curta.
    if len(prompt) > 24000:
        cmd.extend(
            [
                "--file",
                str(prompt_file),
                "Execute as instrucoes do arquivo de prompt anexado.",
            ]
        )
    else:
        cmd.append(prompt)
    return cmd


def rodar_opencode(
    executavel: str,
    prompt: str,
    prompt_file: Path,
    rodada: int,
    timeout: int,
    log_cb: Any = log,
) -> dict[str, Any]:
    prompt_file.parent.mkdir(parents=True, exist_ok=True)
    prompt_file.write_text(prompt, encoding="utf-8")
    cmd = montar_cmd_opencode(executavel, prompt, prompt_file, rodada)
    log_cb(f"rodada {rodada}: executando OpenCode ({Path(executavel).name})...")
    inicio = time.time()
    try:
        proc = subprocess.run(
            cmd,
            cwd=str(ROOT),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout,
        )
        exit_code = proc.returncode
        stdout = proc.stdout or ""
        stderr = proc.stderr or ""
    except subprocess.TimeoutExpired as exc:
        exit_code = 124
        stdout = _decodificar_saida(exc.stdout)
        stderr = _decodificar_saida(exc.stderr)
        stderr = (stderr + f"\n[TIMEOUT apos {timeout}s]").strip()
    except OSError as exc:
        exit_code = 127
        stdout = ""
        stderr = f"[falha ao executar OpenCode: {type(exc).__name__}: {exc}]"
    duracao = round(time.time() - inicio, 1)
    saida = stdout
    if stderr.strip():
        saida = (saida + "\n[stderr]\n" + stderr).strip()
    log_cb(f"rodada {rodada}: OpenCode terminou exit_code={exit_code} em {duracao}s")
    return {
        "exit_code": exit_code,
        "stdout": stdout,
        "stderr": stderr,
        "saida": saida,
        "duracao_segundos": duracao,
        "prompt_file": str(prompt_file),
    }


def _decodificar_saida(valor: Any) -> str:
    if valor is None:
        return ""
    if isinstance(valor, bytes):
        return valor.decode("utf-8", errors="replace")
    return str(valor)


def detectar_limite(saida: str) -> tuple[bool, int | None]:
    """Detecta erro de limite/cota e devolve (detectado, retryAfterMs)."""
    if not saida or not LIMITE_PADROES_RE.search(saida):
        return False, None
    achado = RETRY_AFTER_MS_RE.search(saida)
    if not achado:
        return True, None
    try:
        return True, int(achado.group(1))
    except ValueError:
        return True, None


def calcular_espera_limite(
    retry_after_ms: int | None, espera_padrao: int, teto: int
) -> int:
    """Espera curta: retryAfterMs + 10s ate o teto; caso contrario, padrao.

    Um retryAfterMs alto (ex.: 69 min) nao prende o loop: espera-se o padrao
    para testar se a cota liberou antes.
    """
    if retry_after_ms is None:
        return espera_padrao
    segundos = (max(0, retry_after_ms) + 999) // 1000 + 10
    if segundos > teto:
        return espera_padrao
    return segundos


def esperar_com_stop(segundos: int) -> bool:
    """Dorme em fatias curtas; retorna False se STOP_LOOP aparecer."""
    restante = max(0, int(segundos))
    while restante > 0:
        fatia = min(FATIA_ESPERA_LIMITE, restante)
        time.sleep(fatia)
        restante -= fatia
        if stop_loop_presente():
            return False
    return True


def rodar_opencode_com_retry(
    executavel: str,
    prompt: str,
    prompt_file: Path,
    rodada: int,
    args: argparse.Namespace,
    status: dict[str, Any],
) -> dict[str, Any]:
    """Executa a rodada e repete a MESMA rodada em erro de limite/cota."""
    tentativas = max(1, int(args.retry_limite) + 1)
    resposta: dict[str, Any] = {}
    for tentativa in range(1, tentativas + 1):
        resposta = rodar_opencode(
            executavel=executavel,
            prompt=prompt,
            prompt_file=prompt_file,
            rodada=rodada,
            timeout=args.timeout,
        )
        resposta["tentativa_limite"] = tentativa
        if int(resposta["exit_code"]) == 0:
            return resposta
        detectado, retry_ms = detectar_limite(str(resposta.get("saida") or ""))
        resposta["limite_detectado"] = detectado
        resposta["retry_after_ms"] = retry_ms
        if not detectado:
            return resposta
        if tentativa >= tentativas:
            break
        espera = calcular_espera_limite(
            retry_ms, int(args.espera_limite), int(args.max_espera_limite)
        )
        proxima = datetime.now().astimezone() + timedelta(seconds=espera)
        log(
            f"rodada {rodada}: limite detectado "
            f"(retryAfterMs={retry_ms if retry_ms is not None else 'ausente'}); "
            f"aguardando {espera}s antes da tentativa {tentativa + 1}/{tentativas}..."
        )
        atualizar_status(
            status,
            fase="aguardando_limite",
            tentativa_limite=tentativa,
            espera_segundos=espera,
            proxima_tentativa_em=proxima.isoformat(timespec="seconds"),
            retry_after_ms_detectado=retry_ms,
        )
        if not esperar_com_stop(espera):
            resposta["parado_por_stop_loop"] = True
            return resposta
        atualizar_status(
            status,
            fase="executando_opencode",
            tentativa_limite=tentativa + 1,
            proxima_tentativa_em=None,
        )
    resposta["limite_esgotado"] = True
    return resposta


# ---------------------------------------------------------------------------
# Prompt do supervisor e status
# ---------------------------------------------------------------------------


def montar_prompt_supervisor(
    objetivo: str,
    rodada: int,
    max_rodadas: int,
    faixa: str,
    exit_code: int,
    git_info: dict[str, str],
    saida: str,
    dry_run: bool = False,
) -> str:
    modo = (
        "DRY-RUN (nenhuma rodada OpenCode foi executada)"
        if dry_run
        else "execucao real"
    )
    evidencia_saida = truncar(saida, MAX_SAIDA_CONTEXTO) or "(vazia)"
    status_git = git_info.get("status") or "(vazio)"
    diff_git = git_info.get("diff_stat") or "(vazio)"
    return f"""Voce e o supervisor de um loop automatico de desenvolvimento neste repositorio.
Analise a evidencia real da rodada e decida o proximo passo com rigor. Nao invente IDs, chaves ou resultados.

OBJETIVO ORIGINAL:
{objetivo}

CONTEXTO:
- modo: {modo}
- rodada: {rodada} de {max_rodadas}
- faixa de modelo solicitada: {faixa}
- exit_code do OpenCode: {exit_code}
- git status -s:
{status_git}
- git diff --stat:
{diff_git}
- ultimas {MAX_SAIDA_CONTEXTO} letras da saida do OpenCode:
{evidencia_saida}

CONTRATO DE RESPOSTA (obrigatorio):
Responda APENAS um objeto JSON valido, sem markdown e sem cercas ```:
{{
  "status": "CONTINUAR" | "CONCLUIDO" | "PARAR_HUMANO",
  "motivo": "explicacao curta",
  "proxima_complexidade": "leve" | "padrao" | "pesada",
  "proximo_prompt": "prompt cirurgico para a proxima rodada (vazio se nao for CONTINUAR)"
}}

REGRAS:
- Use CONCLUIDO somente quando o objetivo estiver comprovadamente concluido pela evidencia.
- Use PARAR_HUMANO se houver bloqueio, risco, segredo, decisao humana ou falha que o loop nao deve contornar.
- Use CONTINUAR somente com um proximo_prompt concreto, seguro e verificavel.
- Se status nao for CONTINUAR, proximo_prompt deve ser string vazia.
- Responda somente o JSON."""


def atualizar_status(status: dict[str, Any], **campos: Any) -> None:
    status.update(campos)
    status["atualizado_em"] = iso_agora()
    escrever_json_atomico(STATUS_PATH, status)


def salvar_log_rodada(rodada: int, dados: dict[str, Any]) -> None:
    escrever_json_atomico(LOGS_DIR / f"rodada_r{rodada:02d}.json", dados)


def cmd_status() -> int:
    garantir_logs_dir()
    status = ler_json(STATUS_PATH, None)
    estado = carregar_estado_modelos()
    agora = time.time()
    cooldowns: list[dict[str, Any]] = []
    for modelo, info in (estado.get("modelos") or {}).items():
        if not isinstance(info, dict):
            continue
        try:
            ate = float(info.get("ate", 0))
        except Exception:
            continue
        if ate > agora:
            cooldowns.append(
                {
                    "modelo": modelo,
                    "http": info.get("http"),
                    "motivo": info.get("motivo"),
                    "ate": info.get("ate_iso") or iso_do_epoch(ate),
                    "restante_segundos": int(round(ate - agora)),
                }
            )
    cooldowns.sort(
        key=lambda item: (-int(item["restante_segundos"]), str(item["modelo"]))
    )
    saida = {
        "logs_dir": str(LOGS_DIR),
        "status": status,
        "cooldowns_ativos": cooldowns,
        "stop_loop": stop_loop_presente(),
    }
    print(json.dumps(saida, ensure_ascii=False, indent=2))
    return 0


def iniciar_background(argumentos_originais: list[str]) -> int:
    garantir_logs_dir()
    argumentos_filho = [a for a in argumentos_originais if a != "--bg"]
    if "--_bg-child" not in argumentos_filho:
        argumentos_filho.append("--_bg-child")
    cmd = [sys.executable, str(Path(__file__).resolve()), *argumentos_filho]
    ambiente = os.environ.copy()
    ambiente["PYTHONUNBUFFERED"] = "1"
    with open(BG_LOG_PATH, "wb") as log_arquivo:
        kwargs: dict[str, Any] = {
            "cwd": str(ROOT),
            "stdin": subprocess.DEVNULL,
            "stdout": log_arquivo,
            "stderr": subprocess.STDOUT,
            "env": ambiente,
            "close_fds": True,
        }
        if os.name == "nt":
            flags = 0
            for nome_flag in ("DETACHED_PROCESS", "CREATE_NEW_PROCESS_GROUP"):
                flags |= int(getattr(subprocess, nome_flag, 0))
            kwargs["creationflags"] = flags
            if flags == 0:
                kwargs["creationflags"] = 0
        else:
            kwargs["start_new_session"] = True
        processo = subprocess.Popen(cmd, **kwargs)
    BG_PID_PATH.write_text(str(processo.pid) + "\n", encoding="utf-8")
    log(f"iniciado em background: PID {processo.pid}")
    log(f"stdout/stderr: {BG_LOG_PATH}")
    log(f"PID: {BG_PID_PATH}")
    return 0


def carregar_objetivo(valor: str) -> str:
    if not valor:
        return ""
    try:
        p = Path(valor)
        if p.suffix.lower() in (".md", ".txt") and p.is_file():
            return p.read_text(encoding="utf-8", errors="replace").strip()
    except (OSError, ValueError):
        pass
    return valor.strip()


def resolver_chave_gemini() -> str:
    chave = ler_env("GEMINI_API_KEY")
    if not chave:
        raise ErroSupervisor(
            "GEMINI_API_KEY ausente. Defina no ambiente ou no registro User do Windows."
        )
    return chave


def executar_dry_run(
    args: argparse.Namespace, objetivo: str, chave: str, cadeias: dict[str, list[str]]
) -> int:
    garantir_logs_dir()
    inicio_iso = iso_agora()
    status: dict[str, Any] = {
        "pid": os.getpid(),
        "iniciado_em": inicio_iso,
        "atualizado_em": inicio_iso,
        "objetivo": truncar(objetivo, 2000),
        "dry_run": True,
        "fase": "classificando_dry_run",
        "rodada_atual": 1,
        "max_rodadas": args.max_rodadas,
        "faixa_inicial": args.faixa_inicial,
        "faixa_atual": None,
        "ultimo_status": None,
        "motivo": "",
        "proximo_prompt": "",
        "modelo_supervisor": None,
        "erro": None,
        "finalizado_em": None,
    }
    atualizar_status(status)
    git_info = coletar_git()
    if args.faixa_inicial != "auto":
        faixa = args.faixa_inicial
    else:
        faixa = classificar_faixa(1, 0, True, 0, None, False, objetivo)
    log(f"dry-run: faixa classificada = {faixa}")
    atualizar_status(status, faixa_atual=faixa, fase="chamando_supervisor")
    prompt_supervisor = montar_prompt_supervisor(
        objetivo=objetivo,
        rodada=1,
        max_rodadas=args.max_rodadas,
        faixa=faixa,
        exit_code=0,
        git_info=git_info,
        saida="",
        dry_run=True,
    )
    (LOGS_DIR / "supervisor_prompt_dry_run.txt").write_text(
        prompt_supervisor, encoding="utf-8"
    )
    estado = carregar_estado_modelos()
    try:
        resultado = consultar_supervisor(
            chave, cadeias, faixa, prompt_supervisor, estado
        )
    except ErroSupervisor as exc:
        log(f"dry-run falhou: {exc}")
        atualizar_status(status, fase="erro", erro=str(exc), finalizado_em=iso_agora())
        return 3
    contrato = resultado["contrato"]
    atualizar_status(
        status,
        fase="dry_run_concluido",
        faixa_atual=resultado["nivel"],
        ultimo_status=contrato["status"],
        motivo=contrato["motivo"],
        proximo_prompt=contrato["proximo_prompt"],
        proxima_complexidade=contrato["proxima_complexidade"],
        modelo_supervisor=resultado["modelo"],
        finalizado_em=iso_agora(),
    )
    saida_preview = {
        "dry_run": True,
        "faixa_solicitada": faixa,
        "faixa_usada": resultado["nivel"],
        "modelo_supervisor": resultado["modelo"],
        "model_version": resultado.get("versao"),
        "resultado": contrato,
    }
    print(json.dumps(saida_preview, ensure_ascii=False, indent=2))
    return 0


def executar_loop(
    args: argparse.Namespace, objetivo: str, chave: str, cadeias: dict[str, list[str]]
) -> int:
    garantir_logs_dir()
    inicio_iso = iso_agora()
    status: dict[str, Any] = {
        "pid": os.getpid(),
        "iniciado_em": inicio_iso,
        "atualizado_em": inicio_iso,
        "objetivo": truncar(objetivo, 2000),
        "dry_run": False,
        "fase": "iniciando",
        "rodada_atual": 0,
        "max_rodadas": args.max_rodadas,
        "faixa_inicial": args.faixa_inicial,
        "faixa_atual": None,
        "ultimo_status": None,
        "motivo": "",
        "proximo_prompt": "",
        "modelo_supervisor": None,
        "erro": None,
        "finalizado_em": None,
    }
    atualizar_status(status)
    executavel = resolver_opencode()
    log(f"OpenCode: {executavel}")
    estado = carregar_estado_modelos()
    prompt_atual = objetivo
    sugestao_anterior: str | None = None
    codigo_saida = 0

    for rodada in range(1, args.max_rodadas + 1):
        parada = stop_loop_presente()
        if parada:
            log(f"STOP_LOOP encontrado em {parada}; encerrando")
            atualizar_status(
                status,
                fase="parado_por_stop_loop",
                motivo=f"STOP_LOOP encontrado em {parada}",
                finalizado_em=iso_agora(),
            )
            return 0
        if not prompt_atual.strip():
            atualizar_status(
                status,
                fase="parado_sem_prompt",
                erro="prompt vazio antes da rodada",
                finalizado_em=iso_agora(),
            )
            return 1
        atualizar_status(status, fase="executando_opencode", rodada_atual=rodada)
        prompt_file = LOGS_DIR / f"prompt_r{rodada:02d}.txt"
        git_antes = coletar_git()
        resposta_oc = rodar_opencode_com_retry(
            executavel=executavel,
            prompt=prompt_atual,
            prompt_file=prompt_file,
            rodada=rodada,
            args=args,
            status=status,
        )
        if resposta_oc.get("parado_por_stop_loop"):
            log("STOP_LOOP durante espera de limite; encerrando")
            atualizar_status(
                status,
                fase="parado_por_stop_loop",
                motivo="STOP_LOOP encontrado durante espera de limite",
                finalizado_em=iso_agora(),
            )
            return 0
        if resposta_oc.get("limite_esgotado"):
            retry_ms = resposta_oc.get("retry_after_ms")
            motivo = (
                f"limite/cota do OpenCode persistiu apos "
                f"{resposta_oc.get('tentativa_limite')} tentativas; "
                f"retryAfterMs={retry_ms if retry_ms is not None else 'ausente'}"
            )
            log(f"rodada {rodada}: {motivo}; encerrando para decisao humana")
            atualizar_status(
                status,
                fase="parar_humano",
                ultimo_status="PARAR_HUMANO",
                motivo=motivo,
                retry_after_ms_detectado=retry_ms,
                tentativa_limite=resposta_oc.get("tentativa_limite"),
                finalizado_em=iso_agora(),
            )
            return 4
        git_depois = coletar_git()
        git_mudou = git_mudou_entre(git_antes, git_depois)
        qtd_arquivos = contar_arquivos_rodada(git_antes, git_depois)
        if rodada == 1 and args.faixa_inicial != "auto":
            faixa = args.faixa_inicial
        else:
            faixa = classificar_faixa(
                rodada=rodada,
                exit_code=int(resposta_oc["exit_code"]),
                git_mudou=git_mudou,
                qtd_arquivos=qtd_arquivos,
                sugestao_anterior=sugestao_anterior,
                falha_json=False,
                objetivo=objetivo,
            )
        log(
            f"rodada {rodada}: git_mudou={git_mudou} arquivos_rodada={qtd_arquivos} "
            f"faixa_supervisor={faixa}"
        )
        atualizar_status(status, fase="chamando_supervisor", faixa_atual=faixa)

        prompt_supervisor = montar_prompt_supervisor(
            objetivo=objetivo,
            rodada=rodada,
            max_rodadas=args.max_rodadas,
            faixa=faixa,
            exit_code=int(resposta_oc["exit_code"]),
            git_info=git_depois,
            saida=str(resposta_oc["saida"]),
        )
        supervisor_prompt_file = LOGS_DIR / f"supervisor_prompt_r{rodada:02d}.txt"
        supervisor_prompt_file.write_text(prompt_supervisor, encoding="utf-8")

        log_rodada: dict[str, Any] = {
            "rodada": rodada,
            "prompt_file": str(prompt_file),
            "prompt": truncar(prompt_atual, 4000),
            "exit_code": resposta_oc["exit_code"],
            "duracao_segundos": resposta_oc["duracao_segundos"],
            "git_antes": git_antes,
            "git_depois": git_depois,
            "git_mudou": git_mudou,
            "qtd_arquivos_rodada": qtd_arquivos,
            "faixa_classificada": faixa,
            "tentativa_limite": resposta_oc.get("tentativa_limite"),
            "retry_after_ms": resposta_oc.get("retry_after_ms"),
            "supervisor_prompt_file": str(supervisor_prompt_file),
            "stdout": truncar(str(resposta_oc["stdout"]), MAX_SAIDA_CONTEXTO),
            "stderr": truncar(str(resposta_oc["stderr"]), MAX_SAIDA_CONTEXTO),
        }

        try:
            resultado_sup = consultar_supervisor(
                chave, cadeias, faixa, prompt_supervisor, estado
            )
        except ErroSupervisor as exc:
            log(f"erro no supervisor da rodada {rodada}: {exc}")
            log_rodada["erro_supervisor"] = str(exc)
            salvar_log_rodada(rodada, log_rodada)
            atualizar_status(
                status,
                fase="erro_supervisor",
                erro=str(exc),
                finalizado_em=iso_agora(),
            )
            return 3

        contrato = resultado_sup["contrato"]
        log_rodada["supervisor"] = {
            "modelo": resultado_sup["modelo"],
            "versao": resultado_sup.get("versao"),
            "nivel": resultado_sup["nivel"],
            "resultado": contrato,
            "retry_json_invalido": bool(
                resultado_sup.get("retry_json_invalido", False)
            ),
        }
        salvar_log_rodada(rodada, log_rodada)
        atualizar_status(
            status,
            fase="supervisor_ok",
            faixa_atual=resultado_sup["nivel"],
            ultimo_status=contrato["status"],
            motivo=contrato["motivo"],
            proximo_prompt=contrato["proximo_prompt"],
            proxima_complexidade=contrato["proxima_complexidade"],
            modelo_supervisor=resultado_sup["modelo"],
            rodada_atual=rodada,
            ultimo_exit_code=resposta_oc["exit_code"],
        )

        if stop_loop_presente():
            log(
                "STOP_LOOP detectado apos a rodada; encerrando antes de iniciar a proxima"
            )
            atualizar_status(
                status,
                fase="parado_por_stop_loop",
                motivo="STOP_LOOP encontrado apos a rodada",
                finalizado_em=iso_agora(),
            )
            return 0

        if contrato["status"] == "CONCLUIDO":
            log(f"loop concluido na rodada {rodada}: {contrato['motivo']}")
            atualizar_status(status, fase="concluido", finalizado_em=iso_agora())
            break
        if contrato["status"] == "PARAR_HUMANO":
            log(f"loop pediu parada humana na rodada {rodada}: {contrato['motivo']}")
            atualizar_status(status, fase="parar_humano", finalizado_em=iso_agora())
            break
        if rodada >= args.max_rodadas:
            log(f"limite de {args.max_rodadas} rodadas atingido")
            atualizar_status(status, fase="max_rodadas", finalizado_em=iso_agora())
            break
        prompt_atual = contrato["proximo_prompt"]
        sugestao_anterior = contrato["proxima_complexidade"]

    return codigo_saida


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------


def criar_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=(
            "Loop controlado: executa OpenCode, coleta evidencia do Git e pede ao "
            "supervisor Gemini o proximo prompt em JSON estrito."
        )
    )
    parser.add_argument(
        "objetivo",
        nargs="?",
        help="Texto do objetivo ou caminho para arquivo .md/.txt.",
    )
    parser.add_argument(
        "--max-rodadas", type=int, default=5, help="Maximo de rodadas (padrao: 5)."
    )
    parser.add_argument(
        "--timeout",
        type=int,
        default=900,
        help="Timeout por rodada OpenCode em segundos (padrao: 900).",
    )
    parser.add_argument(
        "--faixa-inicial",
        choices=["auto", "leve", "padrao", "pesada"],
        default="auto",
        help="Faixa de modelo da primeira rodada (padrao: auto).",
    )
    parser.add_argument(
        "--retry-limite",
        type=int,
        default=2,
        help="Tentativas extras na mesma rodada em erro de limite/cota (padrao: 2).",
    )
    parser.add_argument(
        "--espera-limite",
        type=int,
        default=ESPERA_LIMITE_PADRAO,
        help="Espera padrao em segundos quando nao houver retryAfterMs (padrao: 180).",
    )
    parser.add_argument(
        "--max-espera-limite",
        type=int,
        default=MAX_ESPERA_LIMITE_PADRAO,
        help="Teto de espera por tentativa em segundos (padrao: 600).",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Classifica e chama o supervisor sem disparar rodada de escrita no OpenCode.",
    )
    parser.add_argument(
        "--bg",
        action="store_true",
        help="Inicia desacoplado em background (bg.log e bg.pid em .opencode/auto_loop_logs/).",
    )
    parser.add_argument(
        "--status",
        action="store_true",
        help="Exibe status.json e cooldowns ativos.",
    )
    parser.add_argument("--_bg-child", action="store_true", help=argparse.SUPPRESS)
    return parser


def main(argv: list[str] | None = None) -> int:
    configurar_utf8()
    argumentos_originais = list(sys.argv[1:] if argv is None else argv)
    parser = criar_parser()
    args = parser.parse_args(argumentos_originais)

    if args.status:
        if args.bg and not args._bg_child:
            parser.error("--status nao combina com --bg")
        return cmd_status()
    if args.max_rodadas < 1:
        parser.error("--max-rodadas deve ser >= 1")
    if args.timeout < 1:
        parser.error("--timeout deve ser >= 1")
    if args.retry_limite < 0:
        parser.error("--retry-limite deve ser >= 0")
    if args.espera_limite < 1:
        parser.error("--espera-limite deve ser >= 1")
    if args.max_espera_limite < 1:
        parser.error("--max-espera-limite deve ser >= 1")
    if not args.objetivo:
        parser.error(
            "objetivo obrigatorio (texto ou caminho .md/.txt); use --status para consultar"
        )

    if args.bg and not args._bg_child:
        return iniciar_background(argumentos_originais)

    objetivo = carregar_objetivo(args.objetivo)
    if not objetivo:
        parser.error("objetivo vazio")
    try:
        chave = resolver_chave_gemini()
    except ErroSupervisor as exc:
        log(str(exc))
        return 2
    cadeias = cadeias_modelos()
    try:
        if args.dry_run:
            return executar_dry_run(args, objetivo, chave, cadeias)
        return executar_loop(args, objetivo, chave, cadeias)
    except KeyboardInterrupt:
        log("interrompido pelo usuario")
        try:
            status = ler_json(STATUS_PATH, {})
            if isinstance(status, dict):
                status.update(
                    {
                        "fase": "interrompido",
                        "finalizado_em": iso_agora(),
                        "atualizado_em": iso_agora(),
                    }
                )
                escrever_json_atomico(STATUS_PATH, status)
        except Exception:
            pass
        return 130
    except Exception as exc:
        log(f"erro inesperado: {type(exc).__name__}: {exc}")
        try:
            status = ler_json(STATUS_PATH, {})
            if isinstance(status, dict):
                status.update(
                    {
                        "fase": "erro",
                        "erro": f"{type(exc).__name__}: {exc}",
                        "finalizado_em": iso_agora(),
                        "atualizado_em": iso_agora(),
                    }
                )
                escrever_json_atomico(STATUS_PATH, status)
        except Exception:
            pass
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
