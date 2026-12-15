# Recortes do lote 2 — verificação e pacote Colab

- **Data:** 14/12/2026
- **Modo:** preparação de assets; **nenhum script do jogo e nenhuma instância do mapa foi alterada**.
- **Origem:** `assets/refs-3d/` (15 imagens novas, 1024×1024).
- **Destino dos recortes:** `assets/refs-3d-nobg/`.
- **Pacote:** `assets/ref_lote2.zip` — **15 PNGs**, sem os 36 antigos.

## 1. Conferência dos 15 recortes

Comando: `python tools/verificar_recortes.py`

| Arquivo | Tamanho | Fundo transparente | Borda alpha | Fundo preso | Halo real | BBox do objeto | SHA-256 (16) |
|---|---|---:|---:|---:|---:|---|---|
| `3d_01_MesaGear_v2.png` | 1024×1024 | 71.6% | 0 | 0 | 0 | `(133,252)-(889,880)` | `fff1744b26f2f2c5` |
| `3d_02_ForjaArcana_v2.png` | 1024×1024 | 66.1% | 0 | 0 | 0 | `(200,50)-(835,949)` | `e2a0aaaa30dcccca` |
| `3d_03_AltarRebirth_v2.png` | 1024×1024 | 57.0% | 0 | 0 | 0 | `(82,168)-(943,882)` | `e20ef44e3bc55e58` |
| `3d_07_MaquinaFusao_v2.png` | 1024×1024 | 58.3% | 0 | 0 | 0 | `(134,72)-(908,950)` | `a0cd3284bcf63689` |
| `3d_08_SantuarioEter_v2.png` | 1024×1024 | 62.9% | 0 | 0 | 0 | `(159,84)-(852,939)` | `ae5ed7953c1290e3` |
| `3d_29_SalaVIP.png` | 1024×1024 | 61.2% | 0 | 0 | 0 | `(197,85)-(891,943)` | `67aca81932b57426` |
| `3d_30_CasaFerreiro.png` | 1024×1024 | 59.9% | 0 | 0 | 0 | `(86,125)-(951,932)` | `e0b961fe48000352` |
| `3d_31_Observatorio.png` | 1024×1024 | 68.5% | 0 | 0 | 0 | `(269,72)-(815,971)` | `7286bd6c59acca5d` |
| `3d_32_TemploIlha.png` | 1024×1024 | 53.5% | 0 | 0 | 0 | `(91,153)-(985,890)` | `21867e348726f5f9` |
| `3d_33_IlhaFlutuante_M1.png` | 1024×1024 | 61.3% | 0 | 0 | 0 | `(76,122)-(943,932)` | `10c3dc6d80d5c813` |
| `3d_34_IlhaFlutuante_M2.png` | 1024×1024 | 63.8% | 0 | 0 | 0 | `(104,136)-(918,939)` | `9d8f4ab3cf5916b1` |
| `3d_35_PedraEstilizada.png` | 1024×1024 | 64.6% | 0 | 0 | 0 | `(136,181)-(891,859)` | `19855083053d2d76` |
| `3d_36_ConjuntoRochas.png` | 1024×1024 | 68.0% | 0 | 0 | 0 | `(164,162)-(854,877)` | `72d1e7d510b88656` |
| `3d_37_ArbustoEstilizado.png` | 1024×1024 | 63.5% | 0 | 0 | 0 | `(99,197)-(918,841)` | `e203925765d7eb9a` |
| `3d_38_PosteArcano.png` | 1024×1024 | 89.1% | 0 | 0 | 0 | `(302,54)-(638,983)` | `f44cbf1f841c6a1e` |

**Resultado:** `OK: 15 recortes com alpha limpo, sem fundo preso e sem halo real.`

Critérios:
- **Borda alpha = 0:** todos os pixels da moldura externa são totalmente transparentes.
- **Fundo preso = 0:** nenhum bolsão de fundo com a cor da moldura ficou dentro da silhueta (vão do arco, janelas, espaços entre colunas). O `tools/limpar_refs_2d.py` foi ajustado para remover esses bolsões e para corrigir a cor de borda que ainda estivesse igual ao fundo.
- **Halo real = 0:** nenhum pixel semitransparente com a cor do fundo encostado em objeto de outra cor. O teste é conservador e não pune pedra/mármore/metais cinzas, que naturalmente têm bordas claras.
- **Inspeção visual:** `debug_screenshots/auditoria_v2/lote2_contato_escuro.png` (fundo escuro), `lote2_contato_xadrez.png` (xadrez) e `lote2_fundo_preso.png` (overlay de fundo preso, sem vermelho).

## 2. Conteúdo do ZIP

`assets/ref_lote2.zip` contém exatamente:

- `3d_01_MesaGear_v2.png`
- `3d_02_ForjaArcana_v2.png`
- `3d_03_AltarRebirth_v2.png`
- `3d_07_MaquinaFusao_v2.png`
- `3d_08_SantuarioEter_v2.png`
- `3d_29_SalaVIP.png`
- `3d_30_CasaFerreiro.png`
- `3d_31_Observatorio.png`
- `3d_32_TemploIlha.png`
- `3d_33_IlhaFlutuante_M1.png`
- `3d_34_IlhaFlutuante_M2.png`
- `3d_35_PedraEstilizada.png`
- `3d_36_ConjuntoRochas.png`
- `3d_37_ArbustoEstilizado.png`
- `3d_38_PosteArcano.png`

Verificação: `zipfile` abriu o pacote, contou **15 entradas**, `testzip()` retornou `None` (CRC OK). Tamanho do ZIP: **10.78 MB**.

## 3. Referências de UI

`assets/refs-ui/` contém **6 PNGs** (1344×756, RGBA):

| Arquivo | Dimensão | Tamanho |
|---|---|---:|
| `ui_01_HUDPrincipal.png` | 1344×756 | 556 KB |
| `ui_02_Loja.png` | 1344×756 | 848 KB |
| `ui_03_MenuPets.png` | 1344×756 | 1053 KB |
| `ui_04_DiarioIndex.png` | 1344×756 | 1012 KB |
| `ui_05_Pocoes.png` | 1344×756 | 946 KB |
| `ui_06_RoletaSorte.png` | 1344×756 | 811 KB |

## 4. Comandos reproduzíveis

```powershell
# Recortar somente as 15 imagens do lote 2
python tools/limpar_refs_2d.py 3d_01_MesaGear_v2 3d_02_ForjaArcana_v2 `
  3d_03_AltarRebirth_v2 3d_07_MaquinaFusao_v2 3d_08_SantuarioEter_v2 `
  3d_29_SalaVIP 3d_30_CasaFerreiro 3d_31_Observatorio 3d_32_TemploIlha `
  3d_33_IlhaFlutuante_M1 3d_34_IlhaFlutuante_M2 3d_35_PedraEstilizada `
  3d_36_ConjuntoRochas 3d_37_ArbustoEstilizado 3d_38_PosteArcano

# Conferir alpha, fundo preso e halo
python tools/verificar_recortes.py
```

## 5. Observações

- O recorte removeu o fundo externo e os fundos internos dos arcos/janelas. Isso é importante para `3d_29_SalaVIP`: o vão do portal ficou vazio, pronto para receber a passagem/colisor no jogo.
- `3d_03_AltarRebirth_v2`, `3d_08_SantuarioEter_v2` e `3d_32_TemploIlha` mantêm o mármore branco; só o fundo cinza da moldura foi removido.
- Nenhum dos 36 recortes antigos entrou no ZIP.
