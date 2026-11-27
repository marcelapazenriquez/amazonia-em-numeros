# =====================================================================
#  Amazônia em Números #2 — Focos de queimada por bioma (INPE/Queimadas)
#  Autora: Marcela Paz da Silva Enriquez
#
#  COMO RODAR
#    1. Abra o arquivo amazonia-em-numeros.Rproj (duplo clique).
#    2. No Console do RStudio, cole e aperte Enter:
#         source("R/queimadas_biomas.R", encoding = "UTF-8")
#
#  O QUE ESTE SCRIPT FAZ
#    1. Lê os 4 arquivos originais do INPE em dados/brutos/queimadas/
#    2. Junta tudo numa tabela só e salva em dados/queimadas_focos.csv
#    3. Mostra no Console a conferência dos números do post
#    4. Gera os gráficos em graficos/
#
#  ATENÇÃO: 2026 é parcial (focos até a data de extração, 27/11/2026).
# =====================================================================


# ---- 0. Pacotes (instala sozinho o que faltar) ------------------------
pacotes  <- c("readr", "dplyr", "tidyr", "ggplot2")
faltando <- setdiff(pacotes, rownames(installed.packages()))
if (length(faltando) > 0) {
  message("Instalando pacotes: ", paste(faltando, collapse = ", "))
  install.packages(faltando)
}
suppressPackageStartupMessages({
  library(readr); library(dplyr); library(tidyr); library(ggplot2)
})


# ---- 1. Ler os arquivos do INPE ---------------------------------------
# Cada arquivo foi baixado do Portal Queimadas (Situação Atual -> Estatísticas),
# tabela "histórico dos últimos 7 anos" do satélite de referência (AQUA, tarde).
# Colunas: nome (país, região ou bioma) e um ano por coluna (2020 a 2026).
pasta <- "dados/brutos/queimadas"
if (!dir.exists(pasta)) {
  stop("\n\nNão encontrei a pasta ", pasta, ".\n",
       "A pasta de trabalho atual é: ", getwd(), "\n",
       "Abra o arquivo amazonia-em-numeros.Rproj e rode o script de novo.\n", call. = FALSE)
}

recortes <- c(paises             = "País",
              brasil_regioes     = "Região",
              brasil_regioes_especiais = "Região especial",
              brasil_biomas      = "Bioma")

ler_focos <- function(chave) {
  arquivo <- file.path(pasta, paste0("historico_focos_", chave, "_7anos.csv"))
  read_csv(arquivo, col_types = cols(.default = "c"), locale = locale(encoding = "UTF-8")) |>
    pivot_longer(-nome, names_to = "ano", values_to = "focos") |>
    mutate(recorte = unname(recortes[chave]),
           ano     = as.integer(ano),
           focos   = as.integer(focos))
}

focos <- bind_rows(lapply(names(recortes), ler_focos)) |>
  select(recorte, nome, ano, focos)


# ---- 2. Base organizada -----------------------------------------------
dir.create("dados", showWarnings = FALSE)
write_csv(focos, "dados/queimadas_focos.csv")


# ---- 3. Conferência dos números do post -------------------------------
br  <- function(x) format(round(x), big.mark = ".", decimal.mark = ",", scientific = FALSE)
pct <- function(x) paste0(ifelse(x > 0, "+", ""), round(100 * x), "%")

biomas <- filter(focos, recorte == "Bioma")
valor  <- function(nm, a) biomas$focos[biomas$nome == nm & biomas$ano == a]

amaz_25 <- valor("Amazônia", 2025); amaz_26 <- valor("Amazônia", 2026)
tot_25  <- valor("Total", 2025);    tot_26  <- valor("Total", 2026)
fora_25 <- tot_25 - amaz_25;        fora_26 <- tot_26 - amaz_26
media_20_24 <- mean(biomas$focos[biomas$nome == "Amazônia" & biomas$ano %in% 2020:2024])

cat("\n================ CONFERÊNCIA DO POST #2 ================\n")
cat("1. Amazônia: ", br(amaz_25), "(2025) ->", br(amaz_26), "(2026, até 27/11):", pct(amaz_26 / amaz_25 - 1), "\n")
cat("2. Resto do Brasil:", br(fora_25), "->", br(fora_26), ":", pct(fora_26 / fora_25 - 1), "\n")
cat("3. Amazônia em 2026 contra a média de 2020-2024 (", br(media_20_24), "):", pct(amaz_26 / media_20_24 - 1), "\n")
cat("4. Parte da Amazônia nos focos do Brasil: 2025", paste0(round(100 * amaz_25 / tot_25), "%"), "| 2026", paste0(round(100 * amaz_26 / tot_26), "%"), "\n")
cat("========================================================\n")
cat("Esperado: 36.558 -> 66.545 (+82%) | 86.112 -> 64.212 (-25%) | -35% | 30% e 51%\n\n")


# ---- 4. Gráficos ------------------------------------------------------
dir.create("graficos", showWarnings = FALSE)
AM <- "#1baf7a"; FOGO <- "#eb6834"; FUNDO <- "#fcfcfb"; CINZA <- "#6b6a63"

rodape <- paste0(
  "Marcela Paz Enríquez · Amazônia em Números\n",
  "Fonte: INPE, Programa Queimadas. terrabrasilis.dpi.inpe.br/queimadas/situacao-atual/ -> Estatísticas ->\n",
  "histórico dos últimos 7 anos por bioma -> baixar CSV (extraído em 27/11/2026). Satélite de referência (AQUA, tarde).\n",
  "2026 parcial: focos de 1º/jan a 27/nov.")

tema <- theme_minimal(base_size = 13) +
  theme(plot.background     = element_rect(fill = FUNDO, colour = NA),
        panel.grid.minor    = element_blank(),
        panel.grid.major.x  = element_blank(),
        plot.title          = element_text(face = "bold", size = 19),
        plot.subtitle       = element_text(colour = CINZA, margin = margin(b = 14)),
        plot.caption        = element_text(colour = CINZA, size = 7, hjust = 0, lineheight = 1.3),
        plot.title.position = "plot", plot.caption.position = "plot",
        axis.text           = element_text(colour = CINZA),
        legend.position     = "none",
        plot.margin         = margin(20, 20, 12, 20))
salvar <- function(grafico, arquivo) {
  ggsave(file.path("graficos", arquivo), grafico, width = 6, height = 7.5, dpi = 200, bg = FUNDO)
}

# Gráfico 4: Amazônia x resto do Brasil, 2020-2026
g4_dados <- biomas |>
  filter(nome %in% c("Amazônia", "Total")) |>
  pivot_wider(names_from = nome, values_from = focos) |>
  transmute(ano, `Amazônia` = `Amazônia`, `Resto do Brasil` = Total - `Amazônia`) |>
  pivot_longer(-ano, names_to = "grupo", values_to = "focos")

g4 <- ggplot(g4_dados, aes(ano, focos, colour = grupo)) +
  annotate("rect", xmin = 2025.5, xmax = 2026.5, ymin = -Inf, ymax = Inf, fill = "#efeee9") +
  annotate("text", x = 2026, y = 140000, label = "até\n27/nov", size = 3.2, colour = CINZA, vjust = 1) +
  geom_line(linewidth = 1.3) +
  geom_point(size = 2.4) +
  geom_text(data = filter(g4_dados, ano == 2026),
            aes(label = paste0(grupo, "\n", br(focos)),
                vjust = ifelse(grupo == "Amazônia", -0.35, 1.25)),
            hjust = 0, nudge_x = 0.12, fontface = "bold", size = 3.4, lineheight = 0.9) +
  scale_colour_manual(values = c("Amazônia" = FOGO, "Resto do Brasil" = "#9a998f")) +
  scale_y_continuous(labels = br, limits = c(0, 140000)) +
  scale_x_continuous(breaks = 2020:2026, expand = expansion(add = c(0.3, 1.6))) +
  labs(title = "Em 2026, o fogo subiu\nna Amazônia e caiu no resto\ndo Brasil",
       subtitle = "Focos de queimada por ano. Na Amazônia, +82% sobre 2025,\no ano mais baixo da série, mas ainda 35% abaixo da\nmédia de 2020-2024. No resto do Brasil, -25%.",
       x = NULL, y = "focos de queimada por ano", caption = rodape) +
  tema
salvar(g4, "04_queimadas_amazonia_x_brasil.png")

# Gráfico 5: variação 2026 x 2025 por bioma
g5_dados <- biomas |>
  filter(nome != "Total", ano %in% 2025:2026) |>
  pivot_wider(names_from = ano, values_from = focos) |>
  mutate(var = `2026` / `2025` - 1)

g5 <- ggplot(g5_dados, aes(var, reorder(nome, var), fill = nome == "Amazônia")) +
  geom_col(width = 0.65) +
  geom_vline(xintercept = 0, colour = "#1f1f1d", linewidth = 0.4) +
  geom_text(aes(label = pct(var), hjust = ifelse(var > 0, -0.15, 1.15)),
            size = 3.8, fontface = "bold", colour = "#1f1f1d") +
  scale_fill_manual(values = c(`FALSE` = "#c9c8c1", `TRUE` = FOGO)) +
  scale_x_continuous(labels = function(x) paste0(round(100 * x), "%"), limits = c(-0.8, 1.1)) +
  labs(title = "Só a Amazônia queimou\nmais em 2026",
       subtitle = "Variação dos focos de queimada, 2026 (até 27/nov)\ncontra o ano inteiro de 2025",
       x = NULL, y = NULL, caption = rodape) +
  tema +
  theme(panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(),
        axis.text.y = element_text(colour = "#1f1f1d", size = 12))
salvar(g5, "05_queimadas_variacao_biomas.png")

message("Pronto: dados/queimadas_focos.csv e graficos/04_*.png, 05_*.png")
