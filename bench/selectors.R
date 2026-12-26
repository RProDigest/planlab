# Compares move selectors on the drive-test roster under the same time
# budget. Run from the package root: Rscript bench/selectors.R [seconds] [seeds]
library(planlab)
args <- commandArgs(trailingOnly = TRUE)
secs <- if (length(args) > 0) as.numeric(args[1]) else 30
seeds <- if (length(args) > 1) seq_len(as.integer(args[2])) else 1:4
prob <- drive_test_problem()
small <- list(move_change(), move_swap(), move_pillar_change())
all4 <- c(small, list(move_ruin_recreate()))
configs <- list(
  "uniform, 3 small moves"           = list(sel = select_uniform(), moves = small, reward = "success"),
  "Thompson, 3 small moves"          = list(sel = select_thompson(), moves = small, reward = "success"),
  "UCB1, 3 small moves"              = list(sel = select_ucb(), moves = small, reward = "success"),
  "epsilon-greedy, 3 small moves"    = list(sel = select_eps_greedy(), moves = small, reward = "success"),
  "uniform, 4 moves"                 = list(sel = select_uniform(), moves = all4, reward = "success"),
  "Thompson, 4 moves"                = list(sel = select_thompson(), moves = all4, reward = "success"),
  "Thompson per-eval, 4 moves"       = list(sel = select_thompson(), moves = all4, reward = "per_eval"),
  "UCB1, 4 moves"                    = list(sel = select_ucb(), moves = all4, reward = "success")
)
jobs <- expand.grid(config = names(configs), seed = seeds, stringsAsFactors = FALSE)
res <- parallel::mclapply(seq_len(nrow(jobs)), function(j) {
  cf <- configs[[jobs$config[j]]]
  r <- solve_plan(prob, moves = cf$moves, selector = cf$sel, reward = cf$reward,
                  time_limit = secs, max_steps = 1e7, seed = jobs$seed[j])
  data.frame(config = jobs$config[j], seed = jobs$seed[j],
             hard = r$score[["hard"]], soft = r$score[["soft"]],
             steps = r$steps, evaluations = r$evaluations)
}, mc.cores = max(1, parallel::detectCores() - 0))
res <- do.call(rbind, res)
print(res)
agg <- aggregate(cbind(soft, steps) ~ config, res, function(x) round(mean(x), 2))
agg$soft_best <- aggregate(soft ~ config, res, max)$soft
agg$soft_worst <- aggregate(soft ~ config, res, min)$soft
print(agg[order(-agg$soft), ], row.names = FALSE)
cat("\nR", R.version.string, "|", secs, "s per run |", length(seeds), "seeds\n")
