# wrf-ferramentas

[Português](#português) | [English](#english)

## Português

Scripts para preparar o ambiente de execução e obter as condições iniciais e de contorno do modelo WRF-ARW a partir do GFS. Reúnem procedimentos usados na dissertação de mestrado e no artigo derivado do TCC do autor, generalizados para reutilização.

### Estrutura

```text
wrf-ferramentas/
├── 00_ambiente/
│   ├── instalar_dependencias_wrf.sh   pacotes de sistema (NetCDF, HDF5, MPI, NCO)
│   └── ambiente_wrf.sh                variáveis de ambiente (carregar com source)
├── 01_dados_entrada/
│   └── baixar_gfs.sh                  download do GFS/FNL para o ungrib
├── MANIFESTO.tsv
├── LICENSE
└── README.md
```

### Ambiente

```bash
bash 00_ambiente/instalar_dependencias_wrf.sh   # uma vez
source 00_ambiente/ambiente_wrf.sh              # em cada sessão
```

`ambiente_wrf.sh` deve ser carregado com `source`; executado com `bash`, as variáveis não permanecem na sessão.

### Condições iniciais e de contorno

Todas as opções de `baixar_gfs.sh` são lidas de variáveis de ambiente. Exemplo para a janela de 216 h iniciada em 25/11/2022 00 UTC, com análises a cada 6 h:

```bash
ANO=2022 MES=11 DIA=25 CICLO=00 HORA_FINAL_FCST=216 PASSO_FCST=6 \
ORIGEM=ncei_gfs05 bash 01_dados_entrada/baixar_gfs.sh
```

Para conferir as URLs sem baixar nada:

```bash
DRY_RUN=1 SKIP_HEAD=1 ANO=2022 MES=11 DIA=25 HORA_FINAL_FCST=216 \
ORIGEM=ncei_gfs05 bash 01_dados_entrada/baixar_gfs.sh
```

| `ORIGEM` | Produto | Resolução | Período |
|---|---|---|---|
| `nomads` | GFS operacional (NOMADS/NCEP), previsões | 0,25° | últimos dias |
| `ncei_gfs05` | GFS, análises da grade 004 (NCEI) | 0,5° | histórico |
| `rda_fnl` (ou `fnl`) | FNL, ds083.2 (NCAR GDEX) | 1,0° | histórico |
| `auto` | `nomads` para datas com menos de 9 dias; `ncei_gfs05` nos demais casos, com recurso ao FNL | | |

| Variável | Padrão | Descrição |
|---|---|---|
| `ANO`, `MES`, `DIA`, `CICLO` | 2025, 12, 08, 00 | data e ciclo iniciais (`CICLO` em 00, 06, 12 ou 18) |
| `HORA_INICIAL_FCST`, `HORA_FINAL_FCST` | 0, 96 | janela, em horas, a partir do ciclo |
| `PASSO_FCST` | 6 | intervalo, em horas, entre arquivos |
| `DIR_BASE`, `NAME` | `$HOME/arquivos/Build_WRF/DATA` | diretório de saída; `NAME` cria uma subpasta |
| `SKIP_HEAD` | 0 | 1 dispensa a verificação de disponibilidade |
| `DRY_RUN` | 0 | 1 lista as URLs e não baixa |
| `THREADS`, `HEAD_THREADS` | 4, 8 | paralelismo do download e da verificação |
| `NCEI_PLUS` | vazio | prazos extras do NCEI além da análise (ex.: `003,006`) |
| `FNL_GDEX_BASE` | URL do GDEX | base do FNL ds083.2 |

As fontes históricas (NCEI e FNL) só têm análises a cada 6 h. Nelas, `HORA_INICIAL_FCST` é arredondada para o próximo múltiplo de 6 e `PASSO_FCST` que não seja múltiplo de 6 passa a 6 h, com aviso. A pasta de saída recebe a resolução da origem efetivamente usada (`AAAAMMDD_CCZ_0p25`, `0p50` ou `1p00`). Usa `aria2c` quando disponível e, caso contrário, `wget`.

Para o `ungrib.exe`, use a tabela `Vtable.GFS` distribuída com o WPS (`WPS/ungrib/Variable_Tables/Vtable.GFS`).

### Ambiente testado

WRF-ARW 4.6.1 e WPS 4.6.0, no JupyterLab do VLAB/UFSC (Ubuntu) e em estação de trabalho com Ubuntu 26.04.

### Autor

Vinícius José Dias, Programa de Pós-Graduação em Oceanografia (PPGOceano/UFSC).

### Licença

Código distribuído sob a licença MIT. Ver [`LICENSE`](LICENSE).

## English

Scripts to set up the runtime environment and to obtain initial and boundary conditions for the WRF-ARW model from the GFS. They gather procedures used in the author's master's thesis and in the paper derived from his undergraduate thesis, generalized for reuse.

### Layout

```text
wrf-ferramentas/
├── 00_ambiente/
│   ├── instalar_dependencias_wrf.sh   system packages (NetCDF, HDF5, MPI, NCO)
│   └── ambiente_wrf.sh                environment variables (load with source)
├── 01_dados_entrada/
│   └── baixar_gfs.sh                  GFS/FNL download for ungrib
├── MANIFESTO.tsv
├── LICENSE
└── README.md
```

### Environment

```bash
bash 00_ambiente/instalar_dependencias_wrf.sh   # once
source 00_ambiente/ambiente_wrf.sh              # every session
```

`ambiente_wrf.sh` must be loaded with `source`; when run with `bash`, the variables do not persist in the session.

### Initial and boundary conditions

All options of `baixar_gfs.sh` are read from environment variables. Example for a 216 h window starting on 2022-11-25 00 UTC, with 6-hourly analyses:

```bash
ANO=2022 MES=11 DIA=25 CICLO=00 HORA_FINAL_FCST=216 PASSO_FCST=6 \
ORIGEM=ncei_gfs05 bash 01_dados_entrada/baixar_gfs.sh
```

To check the URLs without downloading anything:

```bash
DRY_RUN=1 SKIP_HEAD=1 ANO=2022 MES=11 DIA=25 HORA_FINAL_FCST=216 \
ORIGEM=ncei_gfs05 bash 01_dados_entrada/baixar_gfs.sh
```

| `ORIGEM` | Product | Resolution | Period |
|---|---|---|---|
| `nomads` | operational GFS (NOMADS/NCEP), forecasts | 0.25° | last days |
| `ncei_gfs05` | GFS, grid 004 analyses (NCEI) | 0.5° | historical |
| `rda_fnl` (or `fnl`) | FNL, ds083.2 (NCAR GDEX) | 1.0° | historical |
| `auto` | `nomads` for dates less than 9 days old; `ncei_gfs05` otherwise, falling back to FNL | | |

| Variable | Default | Description |
|---|---|---|
| `ANO`, `MES`, `DIA`, `CICLO` | 2025, 12, 08, 00 | start year, month, day and cycle (`CICLO` in 00, 06, 12 or 18) |
| `HORA_INICIAL_FCST`, `HORA_FINAL_FCST` | 0, 96 | window, in hours, from the cycle |
| `PASSO_FCST` | 6 | interval, in hours, between files |
| `DIR_BASE`, `NAME` | `$HOME/arquivos/Build_WRF/DATA` | output directory; `NAME` adds a subfolder |
| `SKIP_HEAD` | 0 | 1 skips the availability check |
| `DRY_RUN` | 0 | 1 lists the URLs without downloading |
| `THREADS`, `HEAD_THREADS` | 4, 8 | parallelism for download and checks |
| `NCEI_PLUS` | empty | extra NCEI lead times besides the analysis (e.g. `003,006`) |
| `FNL_GDEX_BASE` | GDEX URL | base URL of FNL ds083.2 |

Historical sources (NCEI and FNL) only provide 6-hourly analyses. For them, `HORA_INICIAL_FCST` is rounded up to the next multiple of 6 and a `PASSO_FCST` that is not a multiple of 6 becomes 6 h, with a warning. The output folder carries the resolution of the source actually used (`YYYYMMDD_CCZ_0p25`, `0p50` or `1p00`). It uses `aria2c` when available and `wget` otherwise.

For `ungrib.exe`, use the `Vtable.GFS` table shipped with WPS (`WPS/ungrib/Variable_Tables/Vtable.GFS`).

### Tested environment

WRF-ARW 4.6.1 and WPS 4.6.0, on the VLAB/UFSC JupyterLab (Ubuntu) and on an Ubuntu 26.04 workstation.

### Author

Vinícius José Dias, Graduate Program in Oceanography (PPGOceano/UFSC).

### License

Code released under the MIT license. See [`LICENSE`](LICENSE).
