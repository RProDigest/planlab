# Bandit move selection vs uniform on the nurse roster, same time budget,
# paired by seed. Run from the package root:
#   Rscript bench/nurse.R [start] [seconds] [seeds]
# start is "greedy" or "random".
library(planlab)
args <- commandArgs(trailingOnly = TRUE)
start <- if (length(args) > 0) args[1] else "greedy"
secs <- if (length(args) > 1) as.numeric(args[2]) else 30
seeds <- if (length(args) > 2) seq_len(as.integer(args[3])) else 1:10
prob <- nurse_problem()
moves <- list(move_change(), move_swap(), move_swap(within = "day"),
              move_pillar_change())
configs <- list(
  "uniform"                   = list(sel = select_uniform(), reward = "success"),
  "Thompson, success"         = list(sel = select_thompson(), reward = "success"),
  "UCB1, delta"               = list(sel = select_ucb(), reward = "delta"),
  "adaptive pursuit, success" = list(sel = select_pursuit(), reward = "success"),
  "adaptive pursuit, delta"   = list(sel = select_pursuit(), reward = "delta")
)
jobs <- expand.grid(config = names(configs), seed = seeds, stringsAsFactors = FALSE)
res <- parallel::mclapply(seq_len(nrow(jobs)), function(j) {
  cf <- configs[[jobs$config[j]]]
  r <- solve_plan(prob, moves = moves, selector = cf$sel, reward = cf$reward,
                  init = start, time_limit = secs, max_steps = 1e7,
                  seed = jobs$seed[j])
  data.frame(config = jobs$config[j], seed = jobs$seed[j],
             hard = r$score[["hard"]], soft = r$score[["soft"]], steps = r$steps,
             t(stats::setNames(r$moves$picked / r$steps, r$moves$move)),
             check.names = FALSE)
}, mc.cores = parallel::detectCores())
res <- do.call(rbind, res)
res$combined <- res$hard * 1e4 + res$soft
print(res, row.names = FALSE)
agg <- aggregate(cbind(hard, soft, steps) ~ config, res, function(x) round(mean(x), 2))
agg$feasible <- aggregate(hard ~ config, res, function(x) sum(x >= 0))$hard
share <- aggregate(res[, c("change", "swap", "swap_within_day", "pillar_change")],
                   list(config = res$config), function(x) round(mean(x), 2))
agg <- merge(agg, share, by = "config")
print(agg[order(-agg$hard, -agg$soft), ], row.names = FALSE)
u <- res[res$config == "uniform", c("seed", "combined")]
for (cf in setdiff(names(configs), "uniform")) {
  o <- res[res$config == cf, c("seed", "combined")]
  m <- merge(u, o, by = "seed")
  d <- m$combined.y - m$combined.x
  p <- suppressWarnings(stats::wilcox.test(m$combined.y, m$combined.x, paired = TRUE,
                                           exact = FALSE)$p.value)
  cat(sprintf("%-27s mean diff vs uniform %+8.2f, better on %d, worse on %d of %d, Wilcoxon p %.3f\n",
              cf, mean(d), sum(d > 0), sum(d < 0), length(d), p))
}
cat("\n", R.version.string, "| start:", start, "|", secs, "s per run |",
    length(seeds), "seeds | combined = hard * 1e4 + soft\n")
