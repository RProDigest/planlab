# Draws the planlab hex sticker: man/figures/logo.png.
# Run from the package root: Rscript data-raw/sticker.R
# Needs ggplot2, ragg and the Inter font.
library(ggplot2)

navy <- "#0F2347"; tile <- "#1D3766"; amber <- "#F5B841"; ink <- "#F4F6FA"

hex <- function(r) {
  a <- seq(90, 450, by = 60) * pi / 180
  data.frame(x = r * cos(a), y = r * sin(a))
}

# A 5-day x 4-engineer roster grid; amber cells are assigned visits
cols <- 5; rows <- 4; step <- 0.19; size <- 0.152
grid <- expand.grid(col = 1:cols, row = 1:rows)
grid$x <- (grid$col - (cols + 1) / 2) * step
grid$y <- 0.21 + (grid$row - (rows + 1) / 2) * step
on <- c("1.4", "2.2", "3.3", "4.1", "5.4", "1.1", "3.1", "2.4", "4.3", "5.2")
grid$fill <- ifelse(paste(grid$col, grid$row, sep = ".") %in% on, amber, tile)

# The swap: two assigned cells trade places
a <- grid[grid$col == 2 & grid$row == 2, ]
b <- grid[grid$col == 4 & grid$row == 3, ]
hi <- 0.165

p <- ggplot() +
  geom_polygon(data = hex(1), aes(x, y), fill = ink) +
  geom_polygon(data = hex(0.955), aes(x, y), fill = navy) +
  geom_tile(data = grid, aes(x, y), fill = grid$fill, width = size, height = size) +
  geom_tile(data = rbind(a, b), aes(x, y), fill = NA, colour = ink,
            linewidth = 1.1, width = size + 0.035, height = size + 0.035) +
  geom_curve(aes(x = a$x + 0.02, y = a$y + 0.10, xend = b$x - 0.03, yend = b$y + 0.105),
             curvature = -0.6, colour = ink, linewidth = 0.9,
             arrow = arrow(length = unit(0.024, "npc"), type = "closed", ends = "both")) +
  annotate("text", x = 0, y = -0.45, label = "planlab", colour = ink,
           family = "Inter", fontface = "bold", size = 13.5) +
  annotate("text", x = 0, y = -0.655, label = "constraint-based planning", colour = amber,
           family = "Inter", size = 3.4) +
  coord_fixed(xlim = c(-0.8661, 0.8661), ylim = c(-1, 1), expand = FALSE) +
  theme_void() +
  theme(plot.background = element_rect(fill = NA, colour = NA),
        panel.background = element_rect(fill = NA, colour = NA),
        plot.margin = margin(0, 0, 0, 0))

dir.create("man/figures", showWarnings = FALSE, recursive = TRUE)
ragg::agg_png("man/figures/logo.png", width = 1039, height = 1200, res = 300,
              background = "transparent")
print(p)
invisible(dev.off())
