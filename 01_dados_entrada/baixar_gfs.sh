#!/usr/bin/env bash
# baixar_gfs.sh: download do GFS/FNL para o ungrib.exe do WPS
# (condicoes iniciais e de contorno do WRF-ARW).
#
# Uso:
#   ANO=2022 MES=11 DIA=25 CICLO=00 HORA_FINAL_FCST=216 ORIGEM=ncei_gfs05 bash baixar_gfs.sh
#   DRY_RUN=1 SKIP_HEAD=1 bash baixar_gfs.sh     # apenas lista as URLs
#
# Todas as opcoes sao lidas de variaveis de ambiente (ver README.md).
# by: Vinicius Jose Dias

set -Eeuo pipefail

# ==================== CONFIGURACOES ====================
ANO="${ANO:-2025}"
MES="${MES:-12}"
DIA="${DIA:-08}"
CICLO="${CICLO:-00}"                            # 00, 06, 12, 18

# Janela em horas a partir do ciclo
HORA_INICIAL_FCST="${HORA_INICIAL_FCST:-0}"
HORA_FINAL_FCST="${HORA_FINAL_FCST:-96}"
PASSO_FCST="${PASSO_FCST:-6}"                   # 6 h para as LBC do WRF

# Saida: $HOME/arquivos/Build_WRF/DATA[/NAME]/AAAAMMDD_CCZ_RESOL
DIR_BASE="${DIR_BASE:-${HOME}/arquivos/Build_WRF/DATA${NAME:+/${NAME}}}"

# ORIGEM: auto | nomads | ncei_gfs05 | rda_fnl (alias: fnl)
ORIGEM="${ORIGEM:-auto}"

SKIP_HEAD="${SKIP_HEAD:-0}"                     # 1 = nao checa disponibilidade (HEAD)
DRY_RUN="${DRY_RUN:-0}"                         # 1 = lista as URLs e nao baixa
HEAD_THREADS="${HEAD_THREADS:-8}"
THREADS="${THREADS:-4}"

# NCEI: prazos extras alem da analise 000 (ex.: NCEI_PLUS="003,006")
NCEI_PLUS="${NCEI_PLUS:-}"

FNL_GDEX_BASE="${FNL_GDEX_BASE:-https://osdf-director.osg-htc.org/ncar/gdex/d083002/grib2}"
# =======================================================

NOMADS_BASE="https://nomads.ncep.noaa.gov/pub/data/nccf/com/gfs/prod"
NCEI_BASE="https://www.ncei.noaa.gov/data/global-forecast-system/access/grid-004-0.5-degree/analysis"
DATA_URL="${ANO}${MES}${DIA}"
BASE_DT="${ANO}-${MES}-${DIA} ${CICLO}:00:00"

# ---------------------- funcoes ------------------------
erro() { local cod=$1; shift; echo "ERRO: $*" >&2; exit "$cod"; }
aviso() { echo "AVISO: $*" >&2; }
tem_cmd() { command -v "$1" >/dev/null 2>&1; }
uso() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }

validar_parametros() {
  local v
  for v in HORA_INICIAL_FCST HORA_FINAL_FCST PASSO_FCST THREADS HEAD_THREADS; do
    [[ "${!v}" =~ ^[0-9]+$ ]] || erro 2 "$v deve ser inteiro nao negativo (recebido: ${!v})"
    printf -v "$v" '%d' "$((10#${!v}))"         # evita leitura octal de valores como 08
  done
  (( PASSO_FCST > 0 )) || erro 2 "PASSO_FCST deve ser maior que zero"
  (( HORA_INICIAL_FCST <= HORA_FINAL_FCST )) || erro 2 "HORA_INICIAL_FCST maior que HORA_FINAL_FCST"
  case "$CICLO" in 00|06|12|18) ;; *) erro 2 "CICLO deve ser 00, 06, 12 ou 18 (recebido: $CICLO)" ;; esac
  T0=$(date -u -d "$BASE_DT" +%s 2>/dev/null) || erro 2 "data base invalida: $BASE_DT"
  tem_cmd curl || erro 2 "curl nao encontrado"
  tem_cmd aria2c || tem_cmd wget || erro 2 "aria2c ou wget necessario para o download"
}

resolver_origem() {
  [[ "$ORIGEM" == "fnl" ]] && ORIGEM="rda_fnl"
  if [[ "$ORIGEM" == "auto" ]]; then
    local idade=$(( $(date -u +%s) - T0 ))
    if (( idade >= 0 && idade < 9*24*3600 )); then ORIGEM="nomads"; else ORIGEM="ncei_gfs05"; fi
  fi
  case "$ORIGEM" in nomads|ncei_gfs05|rda_fnl) ;; *) erro 2 "origem invalida: $ORIGEM" ;; esac
}

# Analises historicas (NCEI e FNL) existem apenas a cada 6 h
horas_historicas() {
  local ini=$HORA_INICIAL_FCST passo=$PASSO_FCST
  if (( passo % 6 != 0 )); then
    aviso "PASSO_FCST=$passo nao e multiplo de 6; usando 6 h para analises historicas"
    passo=6
  fi
  if (( ini % 6 != 0 )); then
    ini=$(( (ini / 6 + 1) * 6 ))
    aviso "HORA_INICIAL_FCST arredondada para ${ini} h (multiplo de 6)"
  fi
  (( ini <= HORA_FINAL_FCST )) && seq "$ini" "$passo" "$HORA_FINAL_FCST"
  return 0
}

gerar_urls_nomads() {
  local h base="${NOMADS_BASE}/gfs.${DATA_URL}/${CICLO}/atmos"
  for h in $(seq "$HORA_INICIAL_FCST" "$PASSO_FCST" "$HORA_FINAL_FCST"); do
    printf '%s/gfs.t%sz.pgrb2.0p25.f%03d\n' "$base" "$CICLO" "$h"
  done
}

gerar_urls_ncei() {
  local h tk ymd hh off
  local -a prazos=(000)
  if [[ -n "$NCEI_PLUS" ]]; then
    local -a extras
    IFS=',' read -r -a extras <<< "$NCEI_PLUS"
    prazos+=("${extras[@]}")
  fi
  for h in $(horas_historicas); do
    tk=$(( T0 + h * 3600 ))
    ymd=$(date -u -d "@$tk" +%Y%m%d)
    hh=$(date -u -d "@$tk" +%H)
    for off in "${prazos[@]}"; do
      printf '%s/%s/%s/gfs_4_%s_%s00_%s.grb2\n' "$NCEI_BASE" "${ymd:0:6}" "$ymd" "$ymd" "$hh" "$off"
    done
  done
}

gerar_urls_fnl() {
  local h tk
  for h in $(horas_historicas); do
    tk=$(( T0 + h * 3600 ))
    printf '%s/%s/%s/fnl_%s_%s_00.grib2\n' "$FNL_GDEX_BASE" \
      "$(date -u -d "@$tk" +%Y)" "$(date -u -d "@$tk" +%Y.%m)" \
      "$(date -u -d "@$tk" +%Y%m%d)" "$(date -u -d "@$tk" +%H)"
  done
}

# Mantem em $2 apenas as URLs de $1 que respondem ao HEAD
verificar_urls() {
  local entrada=$1 saida=$2
  if [[ "$SKIP_HEAD" == "1" ]]; then
    cp "$entrada" "$saida"
  else
    # xargs retorna 123 quando alguma URL falha, o que e esperado aqui
    xargs -P "$HEAD_THREADS" -r -n1 sh -c \
      'curl -fsI --retry 2 --retry-delay 1 "$1" >/dev/null && echo "$1"' _ \
      < "$entrada" > "$saida" || true
    sort -o "$saida" "$saida"
  fi
  echo "URLs previstas: $(wc -l < "$entrada") | disponiveis: $(wc -l < "$saida")"
}

baixar() {
  local lista=$1 destino=$2
  mkdir -p "$destino"
  if tem_cmd aria2c; then
    aria2c -x8 -s8 -j"$THREADS" -c -d "$destino" -i "$lista"
  else
    xargs -n1 -P "$THREADS" wget -c --show-progress -P "$destino" < "$lista"
  fi
}

# Gera, verifica e baixa uma origem; retorna 1 se nada estiver disponivel
processar() {
  local origem=$1 rotulo resol
  case "$origem" in
    nomads)     rotulo="NOMADS, GFS 0,25 graus";           resol="0p25"; gerar_urls_nomads > "$TMP_URLS" ;;
    ncei_gfs05) rotulo="NCEI, GFS 0,5 graus (analises)";   resol="0p50"; gerar_urls_ncei   > "$TMP_URLS" ;;
    rda_fnl)    rotulo="GDEX, FNL 1,0 graus (ds083.2)";    resol="1p00"; gerar_urls_fnl    > "$TMP_URLS" ;;
  esac
  DIR_SAIDA="${DIR_BASE}/${DATA_URL}_${CICLO}Z_${resol}"

  echo "Verificando disponibilidade: ${rotulo}"
  verificar_urls "$TMP_URLS" "$TMP_OK"
  [[ -s "$TMP_OK" ]] || return 1

  if [[ "$DRY_RUN" == "1" ]]; then
    cat "$TMP_OK"
    return 0
  fi
  echo "Baixando (${rotulo}) em ${DIR_SAIDA}"
  baixar "$TMP_OK" "$DIR_SAIDA"
}

main() {
  if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then uso; exit 0; fi
  validar_parametros
  resolver_origem

  echo "================================================="
  echo "Downloader GFS/FNL"
  echo "Data: ${DIA}/${MES}/${ANO}  Ciclo: ${CICLO}Z"
  echo "Janela: ${HORA_INICIAL_FCST} a ${HORA_FINAL_FCST} h, passo ${PASSO_FCST} h"
  echo "Origem: ${ORIGEM}"
  echo "================================================="

  TMP_URLS=$(mktemp)
  TMP_OK=$(mktemp)
  trap 'rm -f "$TMP_URLS" "$TMP_OK"' EXIT

  case "$ORIGEM" in
    nomads)
      processar nomads || erro 1 "nada disponivel no NOMADS para essa data e ciclo" ;;
    ncei_gfs05)
      if ! processar ncei_gfs05; then
        echo "NCEI sem dados para essa janela; tentando FNL (GDEX, ds083.2)"
        processar rda_fnl || erro 3 "nenhuma URL do FNL respondeu; verifique a janela ou a necessidade de autenticacao"
      fi ;;
    rda_fnl)
      processar rda_fnl || erro 3 "nenhuma URL do FNL respondeu; verifique a janela ou a necessidade de autenticacao" ;;
  esac

  [[ "$DRY_RUN" == "1" ]] || echo "Concluido. Arquivos em: ${DIR_SAIDA}"
}

main "$@"
