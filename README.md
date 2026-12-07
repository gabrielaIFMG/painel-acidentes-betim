# Painel espacial de acidentes · rodovias federais da RMBH

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.23644595.svg)](https://doi.org/10.5281/zenodo.23644595)

Painel interativo e rotinas de análise dos acidentes de trânsito registrados pela Polícia Rodoviária Federal (PRF)
nas rodovias federais da Região Metropolitana de Belo Horizonte (BR-040, BR-262 e BR-381), de 2017 a 2025,
com recortes para o município de Betim e para o Anel Rodoviário de Belo Horizonte.

**Acesse o painel:** https://gabrielaifmg.github.io/painel-acidentes-betim/painel/

Projeto de pesquisa do IFMG *Campus* Betim (Edital 162/2026).
Equipe: Artur Gonçalves de Jesus (IFMG), Gabriela Oliveira (IFMG) e Bruno Oliveira da Silva (CEFET-MG).

## O que o painel mostra

- **Recorte territorial:** toda a RMBH (18.492 acidentes em 23 municípios), o Anel Rodoviário de BH (351)
  ou um município. O painel abre em Betim (5.244), recorte do capítulo do e-book.
- **Polos espaciais:** áreas de 500 m que concentram acidentes, sobre imagem aérea, com o perfil de cada polo.
- **Evolução no tempo:** animação mensal do acumulado de acidentes de 2017 a 2025.
- **Rankings espaciais:** os polos com mais acidentes e com maior severidade, e uma matriz de prioridade
  que combina frequência, severidade e persistência ao longo dos anos.

Todos os mapas podem ser filtrados por ano, rodovia, causa, tipo, classificação e severidade do acidente.

### Links diretos para cada recorte

| Recorte | Endereço |
|---|---|
| Betim (padrão) | https://gabrielaifmg.github.io/painel-acidentes-betim/painel/?recorte=betim |
| RMBH, todos os municípios | https://gabrielaifmg.github.io/painel-acidentes-betim/painel/?recorte=rmbh |
| Anel Rodoviário de BH | https://gabrielaifmg.github.io/painel-acidentes-betim/painel/?recorte=anel |
| Um município | `?recorte=` + nome sem acentos, com hífens (ex.: `?recorte=belo-horizonte`, `?recorte=ribeirao-das-neves`) |

## Como citar

JESUS, A. G.; OLIVEIRA, G.; SILVA, B. O. **Painel espacial de acidentes nas rodovias federais da Região
Metropolitana de Belo Horizonte**: dados, rotina de análise em R e painel interativo. Versão 2.0. Betim: IFMG, 2026.
Disponível em: https://gabrielaifmg.github.io/painel-acidentes-betim/painel/. DOI: https://doi.org/10.5281/zenodo.23644595.

O capítulo do e-book cita a versão 1.1 (recorte de Betim): https://doi.org/10.5281/zenodo.23672817.

## Conteúdo do repositório

```
painel/                       painel interativo (index.html) e base de dados (dados.js)
gerar_dados_painel.R          gera painel/dados.js a partir das planilhas da RMBH e do Anel Rodoviário
analise_capitulo_e_painel.R   rotina do capítulo do e-book (Betim): tabelas e figuras
dados/                        planilhas da PRF (RMBH, Anel Rodoviário e Betim, por ocorrência e por pessoa),
                              traçado das rodovias (SNV/DNIT 202308A) e pontos de referência
resultados/                   tabelas, figuras (300 dpi) e valores citados no capítulo
```

## Como atualizar o painel

No R, com a pasta do repositório como diretório de trabalho:

```r
source("gerar_dados_painel.R")
```

A rotina lê `dados/acidentes_por_ocorrencia_rmbh.xlsx`, `dados/acidentes_por_ocorrencia_anel_rodoviario.xlsx`
e o traçado `dados/rodovias_snv_rmbh.geojson`,
acrescenta os acidentes de Betim ausentes da planilha da RMBH (registros com BR = 0) e regrava `painel/dados.js`.
O `index.html` não precisa ser alterado.

A rotina do capítulo (`analise_capitulo_e_painel.R`) também grava um `painel/dados.js`, só com Betim.
Se ela for executada, rode `gerar_dados_painel.R` em seguida para restaurar a base da RMBH.

## Dados e limitações

- **Fonte:** PRF, dados abertos de acidentes (agrupados por ocorrência), 2017–2025:
  https://www.gov.br/prf/pt-br/acesso-a-informacao/dados-abertos
- **Coordenadas:** registros que perderam o separador decimal foram corrigidos; os que permaneceram fora dos
  limites da RMBH entram nos totais, mas não no mapa.
- **Triagem geográfica:** acidentes a mais de 500 m do traçado da BR informada saem do mapa (mas entram nos totais).
  O traçado é o do SNV/DNIT, versão 202308A, baixado do Observatório de Infraestrutura de MG
  (`dados/rodovias_snv_rmbh.geojson`). A rotina usa as BR-040, BR-262 e BR-381, sem os trechos planejados, e grava
  o traçado em uso em `dados/rodovias_snv_rmbh.csv`.
- **Severidade:** maior gravidade observada no acidente. Acidentes sem feridos registrados, mas com envolvidos
  de estado físico ignorado, são classificados como "Indeterminada".
- **Óbitos:** a PRF registra apenas os óbitos ocorridos no local do acidente.
- **Frequências:** os valores são contagens de acidentes, e não taxas por volume de tráfego.
- **Agrupamento por proximidade (DBSCAN):** na RMBH inteira, os corredores contínuos tendem a formar um único grupo;
  para esse recorte, prefira as áreas de 500 m.

## Uso de inteligência artificial

O código do painel e partes das rotinas de análise foram desenvolvidos com apoio de ferramentas de inteligência
artificial generativa, sob supervisão e revisão dos autores.

## Licença

Código sob licença MIT (arquivo `LICENSE`). Dados derivados sob CC BY 4.0, com crédito à PRF como fonte original.
