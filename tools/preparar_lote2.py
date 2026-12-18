#!/usr/bin/env python3
"""Valida/prepara o Lote 2 (Etapa C) quando o zip chegar em assets/.

Uso:
  python tools/preparar_lote2.py --zip assets/modelos_lote2_prontos.zip
  python tools/preparar_lote2.py --dir assets/lote2

Regras:
- Não sobrescreve assets/Assets3D.rbxm.
- Gera relatório textual/JSON em docs/auditoria/.
- Aceita FBX/GLB/GLTF. Para contagem de triângulos usa Blender (se disponível).
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

LIMITE_TRIS = 9500
EXTS = {'.fbx', '.glb', '.gltf'}


def erro(msg: str) -> None:
    print(msg, file=sys.stderr)
    raise SystemExit(2)


def achar_blender() -> str | None:
    for nome in ('blender', 'blender.exe'):
        p = shutil.which(nome)
        if p:
            return p
    candidatos = [
        r'C:\Program Files\Blender Foundation\Blender 4.0\blender.exe',
        r'C:\Program Files\Blender Foundation\Blender 3.6\blender.exe',
    ]
    for c in candidatos:
        if Path(c).exists():
            return c
    return None


def coletar_arquivos(pasta: Path) -> list[Path]:
    return sorted([p for p in pasta.rglob('*') if p.suffix.lower() in EXTS and p.is_file()])


def contar_tris_com_blender(blender: str, arquivo: Path) -> dict:
    script = (
        "import bpy, json, sys\n"
        "argv = sys.argv\n"
        "argv = argv[argv.index('--') + 1:] if '--' in argv else []\n"
        "path = argv[0]\n"
        "bpy.ops.wm.read_factory_settings(use_empty=True)\n"
        "ext = path.lower().rsplit('.', 1)[-1]\n"
        "if ext == 'fbx':\n"
        "    bpy.ops.import_scene.fbx(filepath=path)\n"
        "else:\n"
        "    bpy.ops.import_scene.gltf(filepath=path)\n"
        "tris = 0\n"
        "meshes = 0\n"
        "objs = 0\n"
        "for obj in bpy.data.objects:\n"
        "    objs += 1\n"
        "    if obj.type != 'MESH':\n"
        "        continue\n"
        "    meshes += 1\n"
        "    me = obj.data\n"
        "    me.calc_loop_triangles()\n"
        "    tris += len(me.loop_triangles)\n"
        "print('TRIS_JSON=' + json.dumps({'tris': tris, 'meshes': meshes, 'objects': objs}))\n"
    )
    proc = subprocess.run([blender, '--background', '--python-expr', script, '--', str(arquivo)], capture_output=True, text=True)
    out = (proc.stdout or '') + '\n' + (proc.stderr or '')
    for line in out.splitlines():
        if line.startswith('TRIS_JSON='):
            data = json.loads(line[len('TRIS_JSON='):])
            data['ok'] = proc.returncode == 0
            return data
    return {'tris': None, 'meshes': None, 'objects': None, 'ok': False, 'erro': out[-1200:]}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument('--zip', dest='zip_path', default='assets/modelos_lote2_prontos.zip')
    ap.add_argument('--dir', dest='dir_path', default='')
    ap.add_argument('--saida', default='docs/auditoria/lote2_preflight.json')
    args = ap.parse_args()

    origem = None
    temp_dir = Path('assets/.tmp_lote2_preflight')
    if args.dir_path:
        origem = Path(args.dir_path)
        if not origem.exists():
            erro(f'Pasta do Lote 2 nao encontrada: {origem}')
    else:
        zp = Path(args.zip_path)
        if not zp.exists():
            erro('Lote 2 nao encontrado. Coloque o zip em assets/modelos_lote2_prontos.zip ou passe --dir assets/lote2.')
        if temp_dir.exists():
            shutil.rmtree(temp_dir)
        temp_dir.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(zp, 'r') as zf:
            zf.extractall(temp_dir)
        origem = temp_dir

    arquivos = coletar_arquivos(origem)
    if not arquivos:
        erro(f'Nenhum FBX/GLB/GLTF encontrado em {origem}')

    blender = achar_blender()
    rel = {
        'origem': str(origem),
        'limite_tris': LIMITE_TRIS,
        'blender': blender,
        'arquivos': [],
        'resumo': {'total': len(arquivos), 'acima_limite': 0, 'sem_contagem': 0},
    }

    for arq in arquivos:
        item = {'arquivo': str(arq), 'ext': arq.suffix.lower()}
        if blender:
            info = contar_tris_com_blender(blender, arq)
            item.update(info)
            if info.get('tris') is None:
                rel['resumo']['sem_contagem'] += 1
            elif int(info['tris']) > LIMITE_TRIS:
                rel['resumo']['acima_limite'] += 1
        else:
            item.update({'tris': None, 'ok': False, 'erro': 'Blender nao encontrado no PATH'})
            rel['resumo']['sem_contagem'] += 1
        rel['arquivos'].append(item)

    saida = Path(args.saida)
    saida.parent.mkdir(parents=True, exist_ok=True)
    saida.write_text(json.dumps(rel, ensure_ascii=False, indent=2), encoding='utf-8')

    print(f'Relatorio: {saida}')
    print(f"Total: {rel['resumo']['total']} | acima de {LIMITE_TRIS}: {rel['resumo']['acima_limite']} | sem contagem: {rel['resumo']['sem_contagem']}")
    if not blender:
        print('AVISO: Blender nao encontrado; contagem de tris nao executada.')
    if rel['resumo']['acima_limite'] > 0:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
