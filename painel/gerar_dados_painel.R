###############################################################################
#  BASE DO PAINEL – acidentes nas rodovias federais da RMBH (BR-040, BR-262 e
#  BR-381), com recortes para Betim e para o Anel Rodoviário de Belo Horizonte
#  PRF – dados abertos, 2017–2025
#
#  Entradas (pasta dados/):
#    acidentes_por_ocorrencia_rmbh.xlsx            acidentes da RMBH (uma linha por acidente)
#    acidentes_por_ocorrencia_anel_rodoviario.xlsx acidentes do Anel Rodoviário (subconjunto da RMBH)
#    acidentesAAAA_por_ocorrencia.xlsx             base de Betim do capítulo: acrescenta os
#                                                  acidentes de Betim ausentes da planilha da
#                                                  RMBH (registros com BR = 0)
#    rodovias_snv_rmbh.geojson                     traçado do SNV/DNIT (versão 202308A) baixado do
#                                                  Observatório de Infraestrutura de MG para a RMBH;
#                                                  na ausência dele, usa rodovias_snv_betim.csv
#
#  Saídas:
#    dados/rodovias_snv_rmbh.csv   traçado das BR-040, BR-262 e BR-381 em uso (sem trechos planejados)
#    painel/dados.js   window.DATA (acidentes) e window.ROAD_REFERENCE (traçado)
#
#  Uso: no R, com a pasta do repositório como diretório de trabalho,
#       source("gerar_dados_painel.R")
###############################################################################

pacotes <- c("readxl", "dplyr", "stringr", "stringi", "purrr", "jsonlite")
faltam <- pacotes[!vapply(pacotes, requireNamespace, logical(1), quietly = TRUE)]
if (length(faltam) > 0) install.packages(faltam)
suppressPackageStartupMessages(invisible(lapply(pacotes, library, character.only = TRUE)))

DIR_DADOS  <- "dados"
DIR_PAINEL <- "painel"
ANOS       <- 2017:2025
ARQ_RMBH   <- file.path(DIR_DADOS, "acidentes_por_ocorrencia_rmbh.xlsx")
ARQ_ANEL   <- file.path(DIR_DADOS, "acidentes_por_ocorrencia_anel_rodoviario.xlsx")

# Limites aproximados da RMBH (trechos patrulhados pela PRF) para validar coordenadas
LAT_LIM <- c(-20.60, -19.40)
LON_LIM <- c(-44.75, -43.40)

# Âncora da grade de células do painel. Mantida igual à da versão de Betim (v1.1),
# para que o recorte de Betim reproduza os polos citados no capítulo do e-book.
ANCORA_GRADE <- c(-19.96825, -44.174222)

# Traçado de referência do SNV/DNIT para a triagem geográfica
ARQ_SNV_GEOJSON <- file.path(DIR_DADOS, "rodovias_snv_rmbh.geojson")
ARQ_SNV_BETIM   <- file.path(DIR_DADOS, "rodovias_snv_betim.csv")   # usado só se o GeoJSON não existir
BRS_PAINEL      <- c(40, 262, 381)

NOMES_MUNICIPIOS <- c(
  "BELO HORIZONTE" = "Belo Horizonte", "BETIM" = "Betim", "BRUMADINHO" = "Brumadinho", "CAETE" = "Caeté",
  "CAPIM BRANCO" = "Capim Branco", "CONTAGEM" = "Contagem", "ESMERALDAS" = "Esmeraldas", "FLORESTAL" = "Florestal",
  "IGARAPE" = "Igarapé", "ITAGUARA" = "Itaguara", "ITATIAIUCU" = "Itatiaiuçu", "JUATUBA" = "Juatuba",
  "MATEUS LEME" = "Mateus Leme", "MATOZINHOS" = "Matozinhos", "NOVA LIMA" = "Nova Lima", "NOVA UNIAO" = "Nova União",
  "PEDRO LEOPOLDO" = "Pedro Leopoldo", "RIBEIRAO DAS NEVES" = "Ribeirão das Neves", "RIO MANSO" = "Rio Manso",
  "SABARA" = "Sabará", "SANTA LUZIA" = "Santa Luzia", "SAO JOAQUIM DE BICAS" = "São Joaquim de Bicas",
  "SARZEDO" = "Sarzedo", "VESPASIANO" = "Vespasiano", "LAGOA SANTA" = "Lagoa Santa", "IBIRITE" = "Ibirité")

# ------------------------------------------------------------- funções auxiliares
num <- function(x) suppressWarnings(as.numeric(gsub(",", ".", as.character(x))))
ler_data <- function(x) {
  if (inherits(x, c("POSIXt", "Date"))) return(as.Date(x))
  x <- as.character(x); as.Date(ifelse(grepl("/", x), as.character(as.Date(x, "%d/%m/%Y")), x))
}
corrigir_coord <- function(x, lim) {              # perda do separador decimal (ex.: -2005039xxx)
  x <- num(x)
  for (i in 1:15) { fora <- !is.na(x) & abs(x) > lim; if (!any(fora)) break; x[fora] <- x[fora] / 10 }
  x
}
codigo_municipio <- function(x) toupper(stringr::str_squish(stringi::stri_trans_general(as.character(x), "Latin-ASCII")))
ler_ocorrencias <- function(arq) {
  d <- readxl::read_excel(arq)
  tibble::tibble(
    id = num(d$id), data = ler_data(d$data_inversa), municipio = codigo_municipio(d$municipio),
    br = num(d$br), km = num(d$km), causa = stringr::str_squish(as.character(d$causa_acidente)),
    tipo = stringr::str_squish(as.character(d$tipo_acidente)), classificacao = as.character(d$classificacao_acidente),
    mortos = num(d$mortos), feridos_graves = num(d$feridos_graves), feridos_leves = num(d$feridos_leves),
    ignorados = num(d$ignorados), latitude = d$latitude, longitude = d$longitude)
}

# ------------------------------------------------------------- 1. leitura e união
rmbh <- ler_ocorrencias(ARQ_RMBH)
anel <- ler_ocorrencias(ARQ_ANEL)
betim <- purrr::map_dfr(ANOS, function(a) {
  arq <- file.path(DIR_DADOS, sprintf("acidentes%d_por_ocorrencia.xlsx", a))
  if (file.exists(arq)) ler_ocorrencias(arq) else NULL
})
extras <- betim %>% filter(!id %in% rmbh$id)
base <- bind_rows(rmbh, extras) %>% distinct(id, .keep_all = TRUE) %>%
  mutate(ano = as.integer(format(data, "%Y"))) %>% filter(ano %in% ANOS) %>% arrange(data, id)
stopifnot(all(anel$id %in% base$id))
cat(sprintf("RMBH: %d | acidentes de Betim acrescentados (ausentes da planilha da RMBH): %d | total: %d | Anel: %d\n",
            nrow(rmbh), nrow(extras), nrow(base), sum(base$id %in% anel$id)))

# ------------------------------------------------------------- 2. variáveis do painel
base <- base %>% mutate(
  lat = corrigir_coord(latitude, 90), lon = corrigir_coord(longitude, 180),
  coord_ok = !is.na(lat) & !is.na(lon) & lat >= LAT_LIM[1] & lat <= LAT_LIM[2] & lon >= LON_LIM[1] & lon <= LON_LIM[2],
  # severidade = maior gravidade observada no acidente
  sev = case_when(mortos > 0 ~ 1L, feridos_graves > 0 ~ 2L, feridos_leves > 0 ~ 3L, ignorados > 0 ~ 5L, TRUE ~ 4L),
  tipo_painel = dplyr::recode(tipo, "Atropelamento de Pessoa" = "Atropelamento de Pedestre"),
  anel = as.integer(id %in% anel$id),
  municipio = ifelse(is.na(municipio) | municipio == "", "NAO INFORMADO", municipio))
SEVERIDADES <- c("Fatal", "Ferido grave", "Ferido leve", "Sem vítima", "Indeterminada (envolvido ignorado)")
cats <- function(x) sort(unique(x[!is.na(x) & x != ""]))
L_CAUSA <- cats(base$causa); L_TIPO <- cats(base$tipo_painel); L_CLASSE <- cats(base$classificacao)
L_MUN   <- sort(unique(base$municipio))
nome_mun <- ifelse(L_MUN %in% names(NOMES_MUNICIPIOS), NOMES_MUNICIPIOS[L_MUN], stringr::str_to_title(L_MUN))
idx0 <- function(x, niveis) { i <- match(x, niveis) - 1L; ifelse(is.na(i), NA, i) }

linhas <- purrr::pmap(list(
  ifelse(base$coord_ok, round(base$lat, 7), NA), ifelse(base$coord_ok, round(base$lon, 7), NA),
  base$ano, idx0(base$causa, L_CAUSA), idx0(base$tipo_painel, L_TIPO), idx0(base$classificacao, L_CLASSE),
  base$sev - 1L, base$id, format(base$data, "%Y-%m-%d"), idx0(base$municipio, L_MUN),
  ifelse(base$br %in% c(40, 262, 381), base$br, NA), round(base$km, 1),
  base$mortos, base$feridos_graves, base$feridos_leves, base$anel), function(...) unname(list(...)))

ok <- base %>% filter(coord_ok)
DATA <- list(
  meta = list(source = sprintf("PRF – dados abertos, %d–%d", min(ANOS), max(ANOS)),
              scope = "Rodovias federais na Região Metropolitana de Belo Horizonte (BR-040, BR-262 e BR-381)",
              total = nrow(base), mapped = sum(base$coord_ok), unmapped = sum(!base$coord_ok),
              center = ANCORA_GRADE,
              bounds = list(c(min(ok$lat), min(ok$lon)), c(max(ok$lat), max(ok$lon))),
              generated = format(Sys.Date())),
  years = I(ANOS), causes = I(L_CAUSA), types = I(L_TIPO), classes = I(L_CLASSE), severities = I(SEVERIDADES),
  municipalities = I(unname(nome_mun)), municipality_codes = I(L_MUN),
  rows = linhas)

# ------------------------------------------------------------- 3. traçado de referência (SNV/DNIT)
# Trechos das BR-040, BR-262 e BR-381; excluem-se os planejados (ds_superfi = "PLA") e os que não
# passam perto de nenhum acidente. Trechos coincidentes (ex.: BR-262/BR-381 em BH) aparecem uma vez por BR.
if (file.exists(ARQ_SNV_GEOJSON)) {
  gj <- jsonlite::fromJSON(ARQ_SNV_GEOJSON, simplifyVector = FALSE)
  lim <- c(min(ok$lon), max(ok$lon), min(ok$lat), max(ok$lat)) + c(-0.02, 0.02, -0.02, 0.02)
  snv <- purrr::map_dfr(gj$features, function(f) {
    p <- f$properties; br <- as.numeric(p$vl_br)
    if (!br %in% BRS_PAINEL || identical(p$ds_superfi, "PLA")) return(NULL)
    linhas_geo <- if (f$geometry$type == "LineString") list(f$geometry$coordinates) else f$geometry$coordinates
    purrr::imap_dfr(linhas_geo, function(l, k) {
      m <- do.call(rbind, lapply(l, function(x) as.numeric(x[1:2])))
      tibble::tibble(br = br, codigo = p$vl_codigo, trecho = k - 1L, ordem = seq_len(nrow(m)) - 1L,
                     lon = round(m[, 1], 6), lat = round(m[, 2], 6))
    })
  }) %>% group_by(codigo) %>%
    filter(any(lon >= lim[1] & lon <= lim[2] & lat >= lim[3] & lat <= lim[4])) %>% ungroup()
  write.csv(snv, file.path(DIR_DADOS, "rodovias_snv_rmbh.csv"), row.names = FALSE)
  cobertura <- L_MUN
  arq_snv <- basename(ARQ_SNV_GEOJSON)
} else {
  snv <- read.csv(ARQ_SNV_BETIM)
  cobertura <- "BETIM"
  arq_snv <- basename(ARQ_SNV_BETIM)
}
features <- snv %>% arrange(br, codigo, trecho, ordem) %>% group_by(br, codigo) %>%
  group_map(function(d, k) list(br = k$br, code = k$codigo,
                                paths = unname(lapply(split(d, d$trecho), function(t) unname(as.matrix(t[, c("lon", "lat")]))))))
ROAD_REFERENCE <- list(source = "SNV/DNIT via Observatório de Infraestrutura de MG", version = "202308A",
                       coverage = I(cobertura), files = I(arq_snv),
                       bbox = c(min(snv$lon), min(snv$lat), max(snv$lon), max(snv$lat)), features = features)
cat(sprintf("Traçado de referência: %d trechos do SNV (%s), %d vértices; cobertura: %d municípios\n",
            length(features), arq_snv, nrow(snv), length(cobertura)))

# ------------------------------------------------------------- 4. exportação
js <- paste0("// Gerado por gerar_dados_painel.R em ", Sys.Date(), " – não editar manualmente\n",
             "window.DATA = ", jsonlite::toJSON(DATA, auto_unbox = TRUE, na = "null", null = "null", digits = NA), ";\n",
             "window.ROAD_REFERENCE = ", jsonlite::toJSON(ROAD_REFERENCE, auto_unbox = TRUE, digits = NA), ";\n")
writeLines(js, file.path(DIR_PAINEL, "dados.js"), useBytes = TRUE)

resumo <- base %>% group_by(municipio) %>% summarise(acidentes = n(), mortos = sum(mortos), .groups = "drop") %>%
  arrange(desc(acidentes))
cat(sprintf("Painel: %d acidentes (%d com coordenada válida) em %d municípios; Anel Rodoviário: %d -> %s\n",
            nrow(base), sum(base$coord_ok), length(L_MUN), sum(base$anel), file.path(DIR_PAINEL, "dados.js")))
print(as.data.frame(resumo), row.names = FALSE)
