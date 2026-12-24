#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Pipeline nao destrutivo de preparo dos SFX baixados para upload.

Le assets/sfx/manifesto_sfx.json, mede e processa apenas os arquivos com
arquivo_baixado=true, grava a saida em assets/sfx/upload/ e o relatorio em
docs/tooling/sfx-upload-comparativo.md.

Garantias:
- os originais em assets/sfx/ NUNCA sao alterados nem apagados; o SHA-256 de
  cada um e conferido antes e depois;
- silencio inicial/final >= 0,10 s (a -50 dBFS por >= 30 ms) e cortado com
  margem de 10 ms e fades de 8-10 ms para preservar transientes;
- pico original < -6,0 dBFS e normalizado por pico ate -1,5 dBFS (teto
  -1,0 dBFS, sem clipping); pico acima de -1,0 dBFS e atenuado para o alvo;
- arquivos ja prontos (sem corte nem ganho) sao copiados byte a byte;
- toda saida e remedida com ffprobe, volumedetect e silencedetect, e o sinal
  (RMS, piso de ruido em janelas de 10 ms e SNR) e calculado sobre PCM decodificado;
- cauda/silencio final acima de --max-tail-click (padrao 0,08 s) e cortado;
- clipping, piso de ruido e SNR sao auditados antes e depois (limites ajustaveis).
"""

from __future__ import annotations

import argparse
import array
import hashlib
import json
import math
import re
import shutil
import subprocess
import sys
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path
from typing import Any

RAIZ = Path(__file__).resolve().parent.parent
PASTA_SFX = RAIZ / "assets" / "sfx"
MANIFESTO_PADRAO = PASTA_SFX / "manifesto_sfx.json"
SAIDA_PADRAO = PASTA_SFX / "upload"
RELATORIO_PADRAO = RAIZ / "docs" / "tooling" / "sfx-upload-comparativo.md"

LIMIAR_SILENCIO_S = 0.10
JANELA_SILENCIO_S = 0.03
LIMIAR_SILENCIO_DB = -50
MARGEM_CORTE_S = 0.010
FADE_IN_S = 0.008
FADE_OUT_S = 0.010
LIMIAR_NORMALIZAR_DB = -6.0
ALVO_PICO_DB = -1.5
TETO_PICO_DB = -1.0
MAX_TAIL_CLICK_S = 0.08
PISO_RUIDO_MAX_DB = -40.0
SNR_MINIMO_DB = 20.0
PISO_ABS_DB = -120.0
SNR_TETO_DB = 120.0
CONFIG_SFX_PADRAO = RAIZ / "src" / "shared" / "config" / "SfxConfig.luau"

CODECS = {
    ".ogg": ["-c:a", "libvorbis", "-q:a", "6"],
    ".mp3": ["-c:a", "libmp3lame", "-q:a", "2"],
    ".wav": ["-c:a", "pcm_s16le"],
    ".flac": ["-c:a", "flac"],
}


@dataclass
class Medicao:
    duracao: float
    bytes: int
    codec: str
    sample_rate: int
    canais: int
    media_db: float
    pico_db: float
    silencio_inicial: float
    silencio_final: float
    silencios_internos: int
    rms_db: float
    piso_ruido_db: float
    snr_db: float
    clipping: bool


def fmt_num(valor: float, casas: int = 6) -> str:
    texto = f"{valor:.{casas}f}"
    return texto.replace(".", ",")


def fmt_bytes(valor: int) -> str:
    return f"{valor:,}".replace(",", ".")


def fmt_db(valor: float) -> str:
    return f"{valor:.1f}".replace(".", ",")


def sha256(caminho: Path) -> str:
    resumo = hashlib.sha256()
    with caminho.open("rb") as arquivo:
        for bloco in iter(lambda: arquivo.read(1024 * 1024), b""):
            resumo.update(bloco)
    return resumo.hexdigest()


def exigir_ferramentas() -> tuple[str, str]:
    ffmpeg = shutil.which("ffmpeg")
    ffprobe = shutil.which("ffprobe")
    if not ffmpeg or not ffprobe:
        raise RuntimeError("ffmpeg e ffprobe precisam estar no PATH.")
    return ffmpeg, ffprobe


def rodar(comando: list[str]) -> subprocess.CompletedProcess[str]:
    resultado = subprocess.run(
        comando,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    if resultado.returncode != 0:
        cauda = (resultado.stderr or resultado.stdout or "").strip()[-600:]
        raise RuntimeError(
            f"Comando falhou ({resultado.returncode}): {' '.join(comando)}\n{cauda}"
        )
    return resultado


def parse_silencio(
    stderr: str, duracao: float
) -> tuple[list[tuple[float, float]], float, float, int]:
    eventos: list[tuple[float, float]] = []
    inicio: float | None = None
    for linha in stderr.splitlines():
        achou_inicio = re.search(r"silence_start:\s*([0-9.]+)", linha)
        if achou_inicio:
            inicio = float(achou_inicio.group(1))
            continue
        achou_fim = re.search(r"silence_end:\s*([0-9.]+)", linha)
        if achou_fim and inicio is not None:
            eventos.append((inicio, float(achou_fim.group(1))))
            inicio = None
    if inicio is not None:
        eventos.append((inicio, duracao))

    silencio_inicial = 0.0
    silencio_final = 0.0
    internos = 0
    for ini, fim in eventos:
        toca_inicio = ini <= 0.02
        toca_fim = fim >= duracao - 0.02
        if toca_inicio:
            silencio_inicial = max(silencio_inicial, min(fim, duracao))
        if toca_fim:
            silencio_final = max(silencio_final, max(0.0, duracao - ini))
        if not toca_inicio and not toca_fim:
            internos += 1
    return eventos, silencio_inicial, silencio_final, internos


def medir_sinal(
    ffmpeg: str, caminho: Path, sample_rate: int
) -> tuple[float, float, float]:
    """Calcula RMS, piso de ruido (10% de janelas de 10 ms mais baixas) e SNR."""
    if sample_rate <= 0:
        raise RuntimeError(f"Taxa de amostragem invalida em {caminho}")
    resultado = subprocess.run(
        [
            ffmpeg,
            "-v",
            "error",
            "-i",
            str(caminho),
            "-f",
            "s16le",
            "-ac",
            "1",
            "-ar",
            str(sample_rate),
            "-",
        ],
        capture_output=True,
        check=False,
    )
    if resultado.returncode != 0:
        cauda = (resultado.stderr or b"").decode("utf-8", errors="replace")[-400:]
        raise RuntimeError(f"Falha ao decodificar {caminho}: {cauda}")
    amostras = array.array("h")
    amostras.frombytes(resultado.stdout)
    if sys.byteorder == "big":
        amostras.byteswap()
    total = len(amostras)
    if total == 0:
        return PISO_ABS_DB, PISO_ABS_DB, 0.0

    def para_db(energia_media: float) -> float:
        if energia_media <= 0:
            return PISO_ABS_DB
        return max(PISO_ABS_DB, 20.0 * math.log10(math.sqrt(energia_media)))

    energia_total = sum(x * x for x in amostras) / total
    rms_db = para_db(energia_total / (32768.0 * 32768.0))

    janela = max(1, int(sample_rate * 0.01))
    janelas: list[float] = []
    for inicio in range(0, total, janela):
        bloco = amostras[inicio : inicio + janela]
        energia = sum(x * x for x in bloco) / (len(bloco) * 32768.0 * 32768.0)
        janelas.append(para_db(energia))
    janelas.sort()
    qtd_piso = max(1, len(janelas) // 10)
    piso_energia = (
        sum(10.0 ** (valor / 10.0) for valor in janelas[:qtd_piso]) / qtd_piso
    )
    piso_db = max(PISO_ABS_DB, 10.0 * math.log10(max(piso_energia, 1e-30)))
    pico_linear = max(abs(x) for x in amostras) / 32768.0
    snr_db = (
        SNR_TETO_DB
        if piso_db <= PISO_ABS_DB
        else max(0.0, min(SNR_TETO_DB, para_db(pico_linear * pico_linear) - piso_db))
    )
    return rms_db, piso_db, snr_db


def medir(ffmpeg: str, ffprobe: str, caminho: Path) -> Medicao:
    probe = rodar(
        [
            ffprobe,
            "-v",
            "error",
            "-show_entries",
            "format=duration,size:stream=codec_type,codec_name,sample_rate,channels",
            "-of",
            "json",
            str(caminho),
        ]
    )
    dados = json.loads(probe.stdout)
    formato = dados["format"]
    stream = next(s for s in dados["streams"] if s.get("codec_type") == "audio")
    duracao = float(formato["duration"])

    volume = rodar(
        [
            ffmpeg,
            "-hide_banner",
            "-nostats",
            "-i",
            str(caminho),
            "-af",
            "volumedetect",
            "-f",
            "null",
            "-",
        ]
    )
    media = re.search(r"mean_volume:\s*(-?[0-9.]+) dB", volume.stderr)
    pico = re.search(r"max_volume:\s*(-?[0-9.]+) dB", volume.stderr)
    if not media or not pico:
        raise RuntimeError(f"volumedetect sem leitura para {caminho}")

    silencio = rodar(
        [
            ffmpeg,
            "-hide_banner",
            "-nostats",
            "-i",
            str(caminho),
            "-af",
            f"silencedetect=noise={LIMIAR_SILENCIO_DB}dB:d={JANELA_SILENCIO_S}",
            "-f",
            "null",
            "-",
        ]
    )
    _, inicial, final, internos = parse_silencio(silencio.stderr, duracao)

    sample_rate = int(stream.get("sample_rate") or 0)
    rms_db, piso_ruido_db, snr_db = medir_sinal(ffmpeg, caminho, sample_rate)
    pico_db = float(pico.group(1))

    return Medicao(
        duracao=duracao,
        bytes=caminho.stat().st_size,
        codec=str(stream.get("codec_name") or "?"),
        sample_rate=sample_rate,
        canais=int(stream.get("channels") or 0),
        media_db=float(media.group(1)),
        pico_db=pico_db,
        silencio_inicial=inicial,
        silencio_final=final,
        silencios_internos=internos,
        rms_db=rms_db,
        piso_ruido_db=piso_ruido_db,
        snr_db=snr_db,
        clipping=pico_db >= 0.0,
    )


def plano_acao(
    medicao: Medicao, max_tail_click: float = MAX_TAIL_CLICK_S
) -> tuple[bool, float, str]:
    precisa_trim = (
        medicao.silencio_inicial >= LIMIAR_SILENCIO_S
        or medicao.silencio_final >= LIMIAR_SILENCIO_S
        or medicao.silencio_final > max_tail_click
    )
    ganho_db = 0.0
    if medicao.pico_db < LIMIAR_NORMALIZAR_DB or medicao.pico_db > TETO_PICO_DB:
        ganho_db = round(ALVO_PICO_DB - medicao.pico_db, 2)
    if precisa_trim and abs(ganho_db) > 0.001:
        acao = "TRIMAR + NORMALIZAR"
    elif precisa_trim:
        acao = "TRIMAR"
    elif abs(ganho_db) > 0.001:
        acao = "NORMALIZAR"
    else:
        acao = "COPIAR"
    return precisa_trim, ganho_db, acao


def montar_filtro(
    medicao: Medicao, inicio_trim: float, fim_trim: float, ganho_db: float
) -> str:
    filtros: list[str] = []
    cortou_inicio = inicio_trim > 0.0005
    cortou_fim = fim_trim < medicao.duracao - 0.0005
    duracao_saida = fim_trim - inicio_trim
    if cortou_inicio or cortou_fim:
        filtros.append(f"atrim=start={inicio_trim:.6f}:end={fim_trim:.6f}")
        filtros.append("asetpts=PTS-STARTPTS")
    if abs(ganho_db) > 0.001:
        filtros.append(f"volume={ganho_db:.2f}dB")
    # Fade so entra no lado que ganhou margem silenciosa de 10 ms; ataque em
    # t=0 (clique/batida) nunca e atenuado.
    if cortou_inicio:
        filtros.append(f"afade=t=in:st=0:d={FADE_IN_S:.6f}")
    if cortou_fim:
        inicio_fade_out = max(0.0, duracao_saida - FADE_OUT_S)
        filtros.append(f"afade=t=out:st={inicio_fade_out:.6f}:d={FADE_OUT_S:.6f}")
    return ",".join(filtros)


def processar_saida(
    ffmpeg: str,
    ffprobe: str,
    origem: Path,
    destino: Path,
    medicao_origem: Medicao,
    precisa_trim: bool,
    ganho_db: float,
    acao: str,
    max_tail_click: float = MAX_TAIL_CLICK_S,
) -> tuple[Medicao, str]:
    if origem.resolve() == destino.resolve():
        raise RuntimeError("Saida igual ao original; operacao abortada.")
    if acao == "COPIAR":
        shutil.copy2(origem, destino)
        if not destino.exists() or destino.stat().st_size == 0:
            raise RuntimeError(f"Saida vazia ou ausente: {destino}")
        return medir(ffmpeg, ffprobe, destino), "arquivo PRONTO copiado byte a byte"

    inicio_trim = 0.0
    fim_trim = medicao_origem.duracao
    if precisa_trim:
        if medicao_origem.silencio_inicial >= LIMIAR_SILENCIO_S:
            inicio_trim = max(0.0, medicao_origem.silencio_inicial - MARGEM_CORTE_S)
        if (
            medicao_origem.silencio_final >= LIMIAR_SILENCIO_S
            or medicao_origem.silencio_final > max_tail_click
        ):
            fim_trim = min(
                medicao_origem.duracao,
                medicao_origem.duracao - medicao_origem.silencio_final + MARGEM_CORTE_S,
            )

    extensao = origem.suffix.lower()
    codec = CODECS.get(extensao)
    if not codec:
        raise RuntimeError(f"Formato sem codec definido no pipeline: {extensao}")

    # Refina o corte sempre a partir do original (nunca sobre a saida): se sobrar
    # silencio externo apos a primeira passada, reencoda do original uma vez por
    # ajuste, sem perda acumulada de geracao.
    passadas = 0
    saida: Medicao | None = None
    for _ in range(4):
        passadas += 1
        filtro = montar_filtro(medicao_origem, inicio_trim, fim_trim, ganho_db)
        comando = [
            ffmpeg,
            "-hide_banner",
            "-loglevel",
            "error",
            "-nostdin",
            "-y",
            "-i",
            str(origem),
            "-af",
            filtro,
            "-map_metadata",
            "-1",
            "-vn",
            "-ar",
            str(medicao_origem.sample_rate),
            "-ac",
            str(medicao_origem.canais),
            *codec,
            str(destino),
        ]
        try:
            rodar(comando)
        except Exception:
            if destino.exists():
                destino.unlink()
            raise
        if not destino.exists() or destino.stat().st_size == 0:
            raise RuntimeError(f"Saida vazia ou ausente: {destino}")
        saida = medir(ffmpeg, ffprobe, destino)
        ajustou = False
        if saida.silencio_inicial >= LIMIAR_SILENCIO_S:
            novo_inicio = min(
                fim_trim, inicio_trim + saida.silencio_inicial - MARGEM_CORTE_S
            )
            if novo_inicio > inicio_trim + 0.0005:
                inicio_trim = novo_inicio
                ajustou = True
        if (
            saida.silencio_final >= LIMIAR_SILENCIO_S
            or saida.silencio_final > max_tail_click
        ) and saida.silencio_final > MARGEM_CORTE_S + 0.002:
            novo_fim = max(
                inicio_trim, fim_trim - saida.silencio_final + MARGEM_CORTE_S
            )
            if novo_fim < fim_trim - 0.0005:
                fim_trim = novo_fim
                ajustou = True
        if not ajustou:
            break
    assert saida is not None

    detalhe = ""
    if inicio_trim > 0.0005 or fim_trim < medicao_origem.duracao - 0.0005:
        detalhe = f"corte {fmt_num(inicio_trim, 3)}..{fmt_num(fim_trim, 3)} s"
        if passadas > 1:
            detalhe += f" ({passadas} passadas)"
    if abs(ganho_db) > 0.001:
        detalhe += ("; " if detalhe else "") + f"ganho {ganho_db:+.2f} dB".replace(
            ".", ","
        )
    return saida, detalhe


def carregar_itens(
    manifesto: Path,
) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    dados = json.loads(manifesto.read_text(encoding="utf-8"))
    sons = dados.get("sons") or []
    baixados = [s for s in sons if s.get("arquivo_baixado") is True]
    pendentes = [s for s in sons if s.get("arquivo_baixado") is not True]
    return baixados, pendentes


def ler_schema_sfx(config: Path) -> dict[str, Any]:
    """Le SfxConfig.luau sem executar Luau: eventos e politica de pitch/vozes."""
    schema: dict[str, Any] = {
        "eventos": [],
        "categorias_pitch": [],
        "pitch_min": 0.92,
        "pitch_max": 1.08,
        "max_vozes": 2,
        "encontrado": False,
    }
    if not config.exists():
        return schema
    texto = config.read_text(encoding="utf-8")
    schema["encontrado"] = True
    padrao_evento = re.compile(
        r'([A-Za-z_]\w*)\s*=\s*\{\s*Id\s*=\s*"([^"]*)"\s*,\s*Categoria\s*=\s*"([^"]+)"\s*,'
        r"\s*Volume\s*=\s*([0-9.]+)\s*,\s*Cooldown\s*=\s*([0-9.]+)\s*\}"
    )
    for achou in padrao_evento.finditer(texto):
        schema["eventos"].append(
            {
                "evento": achou.group(1),
                "id": achou.group(2),
                "categoria": achou.group(3),
                "volume": float(achou.group(4)),
                "cooldown": float(achou.group(5)),
            }
        )
    categorias = re.search(r"CategoriasPitch\s*=\s*\{([^}]*)\}", texto)
    if categorias:
        schema["categorias_pitch"] = re.findall(r'"([^"]+)"', categorias.group(1))
    for chave, rotulo in (
        ("pitch_min", "PitchMin"),
        ("pitch_max", "PitchMax"),
        ("max_vozes", "MaxVozes"),
    ):
        achou = re.search(rotulo + r"\s*=\s*([0-9.]+)", texto)
        if achou:
            valor = float(achou.group(1))
            schema[chave] = int(valor) if chave == "max_vozes" else valor
    return schema


def gerar_relatorio(
    relatorio: Path,
    itens: list[dict[str, Any]],
    pendentes: list[dict[str, Any]],
    total_sons: int,
    saida: Path,
    config_sfx: Path = CONFIG_SFX_PADRAO,
    max_tail_click: float = MAX_TAIL_CLICK_S,
    piso_ruido_max: float = PISO_RUIDO_MAX_DB,
    snr_minimo: float = SNR_MINIMO_DB,
) -> None:
    linhas: list[str] = []
    linhas.append(
        f"# Comparativo de preparo dos SFX para upload — {len(itens)}/{total_sons} baixados"
    )
    linhas.append("")
    linhas.append(f"**Gerado por:** `tools/preparar_sfx_upload.py`  ")
    linhas.append(f"**Data:** {datetime.now().strftime('%d/%m/%Y')}  ")
    linhas.append(
        f"**Entrada:** `assets/sfx/manifesto_sfx.json` (somente `arquivo_baixado: true`)  "
    )
    linhas.append(
        f"**Saida gerada:** `{saida.relative_to(RAIZ).as_posix()}/` (ignorada no Git)  "
    )
    linhas.append(
        "**Originais:** nunca alterados nem apagados; SHA-256 conferido antes e depois."
    )
    linhas.append("")
    linhas.append("## Regras do pipeline")
    linhas.append("")
    linhas.append(
        f"- **Corte conservador:** silencio inicial/final >= {fmt_num(LIMIAR_SILENCIO_S, 2)} s "
        f"(detectado a {LIMIAR_SILENCIO_DB} dBFS por >= {int(JANELA_SILENCIO_S * 1000)} ms) e cortado "
        f"com margem de {int(MARGEM_CORTE_S * 1000)} ms e fades de {int(FADE_IN_S * 1000)}/"
        f"{int(FADE_OUT_S * 1000)} ms somente no lado cortado (ataque em t=0 nunca e atenuado)."
    )
    linhas.append(
        f"- **Normalizacao so quando necessario:** pico original < {fmt_db(LIMIAR_NORMALIZAR_DB)} dBFS "
        f"sobe por ganho linear de pico ate {fmt_db(ALVO_PICO_DB)} dBFS; qualquer pico acima de "
        f"{fmt_db(TETO_PICO_DB)} dBFS e atenuado para o mesmo alvo; teto final <= {fmt_db(TETO_PICO_DB)} dBFS "
        "(sem clipping)."
    )
    linhas.append(
        "- **Sem degradacao desnecessaria:** arquivos `PRONTO` (sem corte e sem ganho) sao copiados "
        "byte a byte; os demais sao recodificados a partir do original (1 a 4 passadas de refino, sem "
        "perda acumulada; OGG Vorbis `-q:a 6`, MP3 `-q:a 2`, WAV/FLAC sem perda)."
    )
    linhas.append(
        f"- **Cauda final:** silencio/cauda final acima de {fmt_num(max_tail_click, 2)} s "
        "(`--max-tail-click`) tambem dispara corte conservador com margem de 10 ms e fade de 10 ms."
    )
    linhas.append(
        f"- **Integridade do sinal:** clipping (pico >= 0 dBFS) e proibido antes e depois; "
        f"piso de ruido maximo {fmt_db(piso_ruido_max)} dBFS e SNR minimo {fmt_db(snr_minimo)} dB "
        "(RMS/piso em janelas de 10 ms e SNR medidos sobre PCM decodificado; limites ajustaveis "
        "por `--piso-ruido-max` e `--snr-minimo`)."
    )
    linhas.append(
        "- **Remedicao:** toda saida passa por `ffprobe`, `volumedetect`, `silencedetect` e "
        "decodificacao PCM para RMS/piso/SNR "
        f"(`{LIMIAR_SILENCIO_DB} dB` / `{int(JANELA_SILENCIO_S * 1000)} ms`)."
    )
    linhas.append(
        "- **Cota SFXMint:** zero; nenhum download, busca ou upload e executado."
    )
    linhas.append("")

    total_bytes_antes = sum(item["antes"].bytes for item in itens)
    total_bytes_depois = sum(item["depois"].bytes for item in itens)
    total_dur_antes = sum(item["antes"].duracao for item in itens)
    total_dur_depois = sum(item["depois"].duracao for item in itens)
    copiados = sum(1 for item in itens if item["acao"] == "COPIAR")
    trimados = sum(1 for item in itens if "TRIMAR" in item["acao"])
    normalizados = sum(1 for item in itens if "NORMALIZAR" in item["acao"])

    linhas.append("## Resumo")
    linhas.append("")
    linhas.append(
        f"- **{len(itens)}/{total_sons} arquivos processados:** {copiados} copiados sem alteracao, "
        f"{trimados} com corte de silencio, {normalizados} com normalizacao de ganho."
    )
    linhas.append(
        f"- **Bytes:** {fmt_bytes(total_bytes_antes)} antes -> {fmt_bytes(total_bytes_depois)} depois "
        f"({fmt_bytes(total_bytes_depois - total_bytes_antes)} B)."
    )
    linhas.append(
        f"- **Duracao total:** {fmt_num(total_dur_antes)} s antes -> {fmt_num(total_dur_depois)} s depois."
    )
    linhas.append(
        "- **Originais:** "
        + (
            "todos os SHA-256 permaneceram identicos."
            if all(i["hash_antes"] == i["hash_depois"] for i in itens)
            else "DIVERGENCIA DETECTADA!"
        )
    )
    picos_ok = all(item["depois"].pico_db <= TETO_PICO_DB for item in itens)
    linhas.append(
        f"- **Teto de pico:** todas as saidas <= {fmt_db(TETO_PICO_DB)} dBFS? "
        + ("SIM." if picos_ok else "NAO — revisar!")
    )
    sem_clipping = all(
        not item["antes"].clipping and not item["depois"].clipping for item in itens
    )
    piso_ok = all(
        item["antes"].piso_ruido_db <= piso_ruido_max
        and item["depois"].piso_ruido_db <= piso_ruido_max
        for item in itens
    )
    snr_ok = all(
        item["antes"].snr_db >= snr_minimo and item["depois"].snr_db >= snr_minimo
        for item in itens
    )
    cauda_ok = all(
        item["depois"].silencio_final <= max_tail_click + 0.005 for item in itens
    )
    linhas.append(
        f"- **Qualidade de sinal:** sem clipping? {'SIM' if sem_clipping else 'NAO'}; "
        f"piso <= {fmt_db(piso_ruido_max)} dBFS? {'SIM' if piso_ok else 'NAO'}; "
        f"SNR >= {fmt_db(snr_minimo)} dB? {'SIM' if snr_ok else 'NAO'}; "
        f"cauda residual <= {fmt_num(max_tail_click, 2)} s? {'SIM' if cauda_ok else 'NAO'}."
    )
    if pendentes:
        nomes = ", ".join(f"`{p.get('evento', '?')}`" for p in pendentes)
        linhas.append(f"- **Pendentes no manifesto ({len(pendentes)}):** {nomes}.")
    linhas.append("")

    linhas.append("## Antes x depois por arquivo")
    linhas.append("")
    linhas.append(
        "| Evento | Arquivo | Acao | Duracao antes -> depois (s) | Sil. inicial antes -> depois (s) | "
        "Sil. final antes -> depois (s) | Media antes -> depois (dBFS) | Pico antes -> depois (dBFS) |"
    )
    linhas.append("|---|---|---|---:|---:|---:|---:|---:|")
    for item in itens:
        a: Medicao = item["antes"]
        d: Medicao = item["depois"]
        linhas.append(
            f"| `{item['evento']}` | `{item['arquivo']}` | **{item['acao']}** | "
            f"{fmt_num(a.duracao)} -> {fmt_num(d.duracao)} | "
            f"{fmt_num(a.silencio_inicial)} -> {fmt_num(d.silencio_inicial)} | "
            f"{fmt_num(a.silencio_final)} -> {fmt_num(d.silencio_final)} | "
            f"{fmt_db(a.media_db)} -> {fmt_db(d.media_db)} | "
            f"{fmt_db(a.pico_db)} -> {fmt_db(d.pico_db)} |"
        )
    linhas.append(
        f"| **Total** | **{len(itens)} arquivos** | — | **{fmt_num(total_dur_antes)} -> "
        f"{fmt_num(total_dur_depois)}** | — | — | — | — |"
    )
    linhas.append("")

    linhas.append("## Detalhe das acoes")
    linhas.append("")
    for item in itens:
        a = item["antes"]
        d = item["depois"]
        detalhe = item.get("detalhe") or ""
        linhas.append(
            f"- `{item['evento']}` (`{item['arquivo']}`, {fmt_bytes(a.bytes)} B): {item['acao']}"
            + (f" — {detalhe}" if detalhe else "")
            + f". Saida {fmt_bytes(d.bytes)} B, {fmt_num(d.duracao)} s, pico {fmt_db(d.pico_db)} dBFS."
        )
    linhas.append("")

    linhas.append("## Qualidade de sinal (RMS, piso de ruido, SNR, clipping)")
    linhas.append("")
    linhas.append(
        "| Evento | RMS antes -> depois (dBFS) | Piso de ruido antes -> depois (dBFS) | "
        "SNR antes -> depois (dB) | Clipping antes / depois |"
    )
    linhas.append("|---|---:|---:|---:|---|")
    for item in itens:
        a = item["antes"]
        d = item["depois"]
        linhas.append(
            f"| `{item['evento']}` | {fmt_db(a.rms_db)} -> {fmt_db(d.rms_db)} | "
            f"{fmt_db(a.piso_ruido_db)} -> {fmt_db(d.piso_ruido_db)} | "
            f"{fmt_db(a.snr_db)} -> {fmt_db(d.snr_db)} | "
            f"{'SIM' if a.clipping else 'nao'} / {'SIM' if d.clipping else 'nao'} |"
        )
    linhas.append("")

    linhas.append("## Schema do SfxPlayer")
    linhas.append("")
    schema = ler_schema_sfx(config_sfx)
    if schema["encontrado"]:
        try:
            caminho_config = config_sfx.resolve().relative_to(RAIZ.resolve()).as_posix()
        except ValueError:
            caminho_config = str(config_sfx)
        categorias = (
            ", ".join(f"`{c}`" for c in schema["categorias_pitch"]) or "nenhuma"
        )
        linhas.append(
            f"Fonte: `{caminho_config}` (somente leitura). O cliente `SfxPlayer.tocar(evento)` "
            "devolve `false` sem erro quando `Id` esta vazio; preencha apenas com IDs reais "
            "apos upload aprovado."
        )
        linhas.append("")
        linhas.append(
            f"- **Politica ADR-006:** pitch aleatorio em {categorias} entre "
            f"{fmt_num(schema['pitch_min'], 2)} e {fmt_num(schema['pitch_max'], 2)}; "
            f"teto de **{schema['max_vozes']} vozes** simultaneas; cooldown por evento em segundos."
        )
        linhas.append("")
        linhas.append(
            "| Evento | Id atual | Categoria | Pitch aleatorio | Volume | Cooldown (s) |"
        )
        linhas.append("|---|---|---|---|---:|---:|")
        pitch_cats = set(schema["categorias_pitch"])
        for evento in schema["eventos"]:
            id_atual = evento["id"]
            id_texto = f"`{id_atual}`" if id_atual else "vazio (no-op)"
            pitch = "sim" if evento["categoria"] in pitch_cats else "nao"
            linhas.append(
                f"| `{evento['evento']}` | {id_texto} | `{evento['categoria']}` | {pitch} | "
                f"{fmt_num(evento['volume'], 2)} | {fmt_num(evento['cooldown'], 2)} |"
            )
        linhas.append("")
        if len(schema["eventos"]) != total_sons:
            linhas.append(
                f"> Atencao: SfxConfig tem {len(schema['eventos'])} eventos e o manifesto tem "
                f"{total_sons}; conferir sincronizacao."
            )
            linhas.append("")
    else:
        linhas.append(f"`{config_sfx}` nao encontrado; schema nao extraido.")
        linhas.append("")

    linhas.append("## Mapeamento de IDs Roblox")
    linhas.append("")
    linhas.append(
        "1. Subir os arquivos preparados apenas com aprovacao humana (`tools/subir_sfx_roblox.py`) "
        "e registrar o ID numerico real em `roblox_asset_id` no manifesto."
    )
    linhas.append(
        "2. Conferir o plano sem gravar: `python tools/mapear_sfx_ids.py` (dry-run)."
    )
    linhas.append(
        "3. Aplicar somente IDs validos: `python tools/mapear_sfx_ids.py --aplicar` "
        '(grava `Id = "rbxassetid://<id>"` em `SfxConfig.luau`; conflito exige `--forcar`).'
    )
    linhas.append(
        "4. Rodar playtest e ouvir cada evento; IDs vazios continuam no-op seguro."
    )
    linhas.append("")

    linhas.append("## Integridade (SHA-256)")
    linhas.append("")
    linhas.append("| Arquivo | Original (antes = depois) | Saida gerada |")
    linhas.append("|---|---|---|")
    for item in itens:
        mesmo = "OK" if item["hash_antes"] == item["hash_depois"] else "ALTERADO!"
        linhas.append(
            f"| `{item['arquivo']}` | `{item['hash_antes']}` ({mesmo}) | `{item['hash_saida']}` |"
        )
    linhas.append("")
    linhas.append("## Como repetir")
    linhas.append("")
    linhas.append("```powershell")
    linhas.append("python tools/preparar_sfx_upload.py")
    linhas.append("```")
    linhas.append("")
    linhas.append(
        "O script percorre automaticamente todos os eventos com `arquivo_baixado: true`; "
        "quando o manifesto chegar a 15/15 basta reexecutar. A pasta de saida e ignorada no Git "
        "e pode ser recriada a qualquer momento a partir dos originais."
    )
    linhas.append("")
    relatorio.parent.mkdir(parents=True, exist_ok=True)
    relatorio.write_text("\n".join(linhas), encoding="utf-8", newline="\n")


def main(argv: list[str] | None = None) -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(
        description="Prepara SFX baixados sem alterar os originais."
    )
    parser.add_argument("--manifesto", type=Path, default=MANIFESTO_PADRAO)
    parser.add_argument("--saida", type=Path, default=SAIDA_PADRAO)
    parser.add_argument("--relatorio", type=Path, default=RELATORIO_PADRAO)
    parser.add_argument("--config-sfx", type=Path, default=CONFIG_SFX_PADRAO)
    parser.add_argument(
        "--max-tail-click",
        type=float,
        default=MAX_TAIL_CLICK_S,
        help="Silencio/cauda final maxima em segundos antes de cortar (padrao 0.08).",
    )
    parser.add_argument(
        "--piso-ruido-max",
        type=float,
        default=PISO_RUIDO_MAX_DB,
        help="Piso de ruido maximo aceito em dBFS (padrao -40).",
    )
    parser.add_argument(
        "--snr-minimo",
        type=float,
        default=SNR_MINIMO_DB,
        help="SNR minimo aceito em dB (padrao 20).",
    )
    parser.add_argument(
        "--dry-run", action="store_true", help="Somente mede e mostra o plano."
    )
    args = parser.parse_args(argv)

    try:
        if args.max_tail_click < 0.01 or args.max_tail_click != args.max_tail_click:
            raise RuntimeError("--max-tail-click invalido (minimo 0.01 s).")
        if args.snr_minimo < 0 or args.snr_minimo != args.snr_minimo:
            raise RuntimeError("--snr-minimo invalido (minimo 0 dB).")
        if args.piso_ruido_max > 0 or args.piso_ruido_max != args.piso_ruido_max:
            raise RuntimeError("--piso-ruido-max deve ser <= 0 dBFS.")
        max_tail = float(args.max_tail_click)
        piso_max = float(args.piso_ruido_max)
        snr_min = float(args.snr_minimo)
        ffmpeg, ffprobe = exigir_ferramentas()
        manifesto = args.manifesto.resolve()
        saida = args.saida.resolve()
        if saida == PASTA_SFX.resolve():
            raise RuntimeError("A pasta de saida nao pode ser assets/sfx (originais).")
        itens_manifesto, pendentes = carregar_itens(manifesto)
        total_sons = len(itens_manifesto) + len(pendentes)
        if not itens_manifesto:
            print("Nenhum arquivo com arquivo_baixado=true no manifesto.")
            return 0

        if not args.dry_run:
            saida.mkdir(parents=True, exist_ok=True)
            for filho in saida.iterdir():
                if filho.is_file():
                    filho.unlink()

        resultados: list[dict[str, Any]] = []
        problemas: list[str] = []
        print(
            f"Pipeline SFX nao destrutivo: {len(itens_manifesto)}/{total_sons} baixados"
        )
        for som in itens_manifesto:
            evento = str(som.get("evento") or "?")
            origem_rel = str(som.get("arquivo_local") or "")
            origem = (RAIZ / origem_rel).resolve()
            if origem.parent != PASTA_SFX.resolve():
                raise RuntimeError(f"Original fora de assets/sfx/: {origem}")
            if not origem.exists() or origem.stat().st_size == 0:
                problemas.append(f"{evento}: original ausente/vazio ({origem_rel})")
                continue
            if origem.is_relative_to(saida):
                raise RuntimeError(f"Original dentro da pasta de saida: {origem}")

            hash_antes = sha256(origem)
            antes = medir(ffmpeg, ffprobe, origem)
            if antes.clipping:
                problemas.append(
                    f"{evento}: original com clipping (pico {fmt_db(antes.pico_db)} dBFS)"
                )
            if antes.piso_ruido_db > piso_max:
                problemas.append(
                    f"{evento}: piso de ruido original {fmt_db(antes.piso_ruido_db)} dBFS "
                    f"acima de {fmt_db(piso_max)}"
                )
            if antes.snr_db < snr_min:
                problemas.append(
                    f"{evento}: SNR original {fmt_db(antes.snr_db)} dB abaixo de {fmt_db(snr_min)}"
                )
            precisa_trim, ganho_db, acao = plano_acao(antes, max_tail)
            destino = saida / origem.name
            detalhe = ""
            if acao == "COPIAR":
                detalhe = "arquivo PRONTO copiado byte a byte"
            else:
                if precisa_trim:
                    inicio = (
                        max(0.0, antes.silencio_inicial - MARGEM_CORTE_S)
                        if antes.silencio_inicial >= LIMIAR_SILENCIO_S
                        else 0.0
                    )
                    fim = (
                        min(
                            antes.duracao,
                            antes.duracao - antes.silencio_final + MARGEM_CORTE_S,
                        )
                        if (
                            antes.silencio_final >= LIMIAR_SILENCIO_S
                            or antes.silencio_final > max_tail
                        )
                        else antes.duracao
                    )
                    detalhe = f"corte {fmt_num(inicio, 3)}..{fmt_num(fim, 3)} s"
                if abs(ganho_db) > 0.001:
                    detalhe += (
                        "; " if detalhe else ""
                    ) + f"ganho {ganho_db:+.2f} dB".replace(".", ",")

            print(
                f"- {evento:14s} {origem.name:16s} {acao:18s} "
                f"dur {fmt_num(antes.duracao, 3)}s -> ",
                end="",
            )
            if args.dry_run:
                print(f"(dry-run; {detalhe or 'sem alteracao'})")
                resultados.append(
                    {
                        "evento": evento,
                        "arquivo": origem.name,
                        "acao": acao,
                        "antes": antes,
                        "depois": antes,
                        "hash_antes": hash_antes,
                        "hash_depois": hash_antes,
                        "hash_saida": "",
                        "detalhe": detalhe,
                    }
                )
                continue

            depois, detalhe = processar_saida(
                ffmpeg,
                ffprobe,
                origem,
                destino,
                antes,
                precisa_trim,
                ganho_db,
                acao,
                max_tail,
            )
            hash_depois = sha256(origem)
            if hash_depois != hash_antes:
                problemas.append(
                    f"{evento}: ORIGINAL ALTERADO durante o processamento!"
                )
                resultados.append(
                    {
                        "evento": evento,
                        "arquivo": origem.name,
                        "acao": acao,
                        "antes": antes,
                        "depois": depois,
                        "hash_antes": hash_antes,
                        "hash_depois": hash_depois,
                        "hash_saida": sha256(destino),
                        "detalhe": detalhe,
                    }
                )
                continue
            if depois.pico_db > TETO_PICO_DB:
                problemas.append(
                    f"{evento}: pico {fmt_db(depois.pico_db)} dBFS acima do teto {fmt_db(TETO_PICO_DB)}"
                )
            if depois.clipping:
                problemas.append(
                    f"{evento}: clipping na saida (pico {fmt_db(depois.pico_db)} dBFS)"
                )
            if depois.piso_ruido_db > piso_max:
                problemas.append(
                    f"{evento}: piso de ruido na saida {fmt_db(depois.piso_ruido_db)} dBFS "
                    f"acima de {fmt_db(piso_max)}"
                )
            if depois.snr_db < snr_min:
                problemas.append(
                    f"{evento}: SNR na saida {fmt_db(depois.snr_db)} dB abaixo de {fmt_db(snr_min)}"
                )
            if depois.sample_rate != antes.sample_rate or depois.canais != antes.canais:
                problemas.append(
                    f"{evento}: taxa/canais mudaram ({antes.sample_rate}/{antes.canais})"
                )
            if acao == "COPIAR" and sha256(destino) != hash_antes:
                problemas.append(f"{evento}: copia byte a byte divergiu do original")
            if depois.silencio_final > max_tail + 0.005:
                problemas.append(
                    f"{evento}: cauda residual {fmt_num(depois.silencio_final, 3)} s "
                    f"acima de {fmt_num(max_tail, 3)} s"
                )
            if precisa_trim and depois.silencio_inicial > 0.05:
                problemas.append(
                    f"{evento}: silencio inicial residual alto "
                    f"({fmt_num(depois.silencio_inicial, 3)} s)"
                )
            print(
                f"{fmt_num(depois.duracao)}s | sil {fmt_num(depois.silencio_inicial, 3)}/"
                f"{fmt_num(depois.silencio_final, 3)} | pico {fmt_db(depois.media_db)}/"
                f"{fmt_db(depois.pico_db)} dBFS | rms {fmt_db(depois.rms_db)} | "
                f"piso {fmt_db(depois.piso_ruido_db)} | snr {fmt_db(depois.snr_db)} dB"
            )
            resultados.append(
                {
                    "evento": evento,
                    "arquivo": origem.name,
                    "acao": acao,
                    "antes": antes,
                    "depois": depois,
                    "hash_antes": hash_antes,
                    "hash_depois": hash_depois,
                    "hash_saida": sha256(destino),
                    "detalhe": detalhe,
                }
            )

        if not args.dry_run and resultados:
            relatorio = args.relatorio.resolve()
            gerar_relatorio(
                relatorio,
                resultados,
                pendentes,
                total_sons,
                saida,
                args.config_sfx.resolve(),
                max_tail,
                piso_max,
                snr_min,
            )
            print(f"Relatorio: {relatorio}")
            print(
                f"Saida: {saida} ({sum(r['depois'].bytes for r in resultados)} bytes em "
                f"{len(resultados)} arquivos)"
            )

        if problemas:
            print("PROBLEMAS:", file=sys.stderr)
            for problema in problemas:
                print(f"- {problema}", file=sys.stderr)
            return 2
        return 0
    except Exception as erro:
        print(f"ERRO: {erro}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
