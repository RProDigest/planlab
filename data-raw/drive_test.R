# Builds the synthetic drive-test and site-visit roster data shipped with
# planlab. Run from the package root: Rscript data-raw/drive_test.R
# All names, sites and figures are made up.
set.seed(2026)

regions <- c("North", "Central", "South", "East")
skills <- c("LTE", "NR", "PIM", "DT")

dt_engineers <- data.frame(
  engineer = sprintf("E%02d", 1:8),
  home_region = rep(regions, each = 2),
  LTE = c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, TRUE, TRUE),
  NR  = c(TRUE, FALSE, TRUE, TRUE, FALSE, TRUE, TRUE, FALSE),
  PIM = c(FALSE, TRUE, FALSE, TRUE, TRUE, TRUE, FALSE, TRUE),
  DT  = c(TRUE, TRUE, TRUE, FALSE, TRUE, TRUE, TRUE, FALSE),
  stringsAsFactors = FALSE
)

n <- 60
dt_visits <- data.frame(
  visit = sprintf("V%02d", seq_len(n)),
  site = sprintf("S%03d", sample(100:999, n)),
  region = sample(regions, n, replace = TRUE, prob = c(0.3, 0.3, 0.2, 0.2)),
  skill = sample(skills, n, replace = TRUE, prob = c(0.35, 0.3, 0.15, 0.2)),
  stringsAsFactors = FALSE
)
dt_visits$hours <- ifelse(dt_visits$skill == "DT",
                          sample(c(4, 6), n, replace = TRUE),
                          sample(c(2, 3, 4), n, replace = TRUE))
dt_visits$due_day <- sample(1:5, n, replace = TRUE, prob = c(0.1, 0.2, 0.2, 0.25, 0.25))
dt_visits$priority <- sample(1:3, n, replace = TRUE, prob = c(0.5, 0.3, 0.2))

dt_leave <- data.frame(
  engineer = c("E02", "E02", "E05", "E07", "E08"),
  day = c(1L, 2L, 5L, 3L, 1L),
  stringsAsFactors = FALSE
)

dt_travel <- matrix(c(0, 1, 2, 2,
                      1, 0, 1, 1,
                      2, 1, 0, 2,
                      2, 1, 2, 0), 4, 4, byrow = TRUE,
                    dimnames = list(regions, regions))

save(dt_engineers, file = "data/dt_engineers.rda", compress = "xz")
save(dt_visits, file = "data/dt_visits.rda", compress = "xz")
save(dt_leave, file = "data/dt_leave.rda", compress = "xz")
save(dt_travel, file = "data/dt_travel.rda", compress = "xz")
