# Compares bandit move selectors and reward rules against uniform choice on
# the drive-test roster under the same time budget, using the three cheap
# moves. Run from the package root: Rscript bench/rewards.R [seconds] [seeds]
library(planlab)
args <- commandArgs(trailingOnly = TRUE)
secs <- if (length(args) > 0) as.numeric(args[1]) else 30
seeds <- if (length(args) > 1) seq_len(as.integer(args[2])) else 1:6
prob <- drive_test_problem()
configs <- list(
  "uniform"                         = list(sel = select_uniform(), reward = "success"),
  "Thompson, success, decay 0.995"  = list(sel = select_thompson(), reward = "success"),
  "Thompson, delta, no decay"       = list(sel = select_thompson(decay = 1), reward = "delta"),
  "UCB1, delta"                     = list(sel = select_ucb(), reward = "delta"),
  "epsilon-greedy, delta"           = list(sel = select_eps_greedy(), reward = "delta"),
  "adaptive pursuit, delta"         = list(sel = select_pursuit(), reward = "delta"),
  "adaptive pursuit, success"       = list(sel = select_pursuit(), reward = "success")
)
jobs <- expand.grid(config = names(configs), seed = seeds, stringsAsFactors = FALSE)
res <- parallel::mclapply(seq_len(nrow(jobs)), function(j) {
  cf <- configs[[jobs$config[j]]]
  r <- solve_plan(prob, selector = cf$sel, reward = cf$reward,
                  time_limit = secs, max_steps = 1e7, seed = jobs$seed[j])
  data.frame(config = jobs$config[j], seed = jobs$seed[j],
             hard = r$score[["hard"]], soft = r$score[["soft"]], steps = r$steps,
             share_change = r$moves$picked[1] / r$steps,
             share_swap = r$moves$picked[2] / r$steps,
             share_pillar = r$moves$picked[3] / r$steps)
}, mc.cores = parallel::detectCores())
res <- do.call(rbind, res)
print(res)
agg <- aggregate(cbind(soft, steps, share_change, share_swap, share_pillar) ~ config,
                 res, function(x) round(mean(x), 3))
agg$best <- aggregate(soft ~ config, res, max)$soft
agg$worst <- aggregate(soft ~ config, res, min)$soft
agg$feasible <- aggregate(hard ~ config, res, function(x) sum(x >= 0))$hard
print(agg[order(-agg$soft), ], row.names = FALSE)
# paired comparison with uniform, same seeds
u <- res[res$config == "uniform", c("seed", "soft")]
for (cf in setdiff(names(configs), "uniform")) {
  o <- res[res$config == cf, c("seed", "soft")]
  m <- merge(u, o, by = "seed")
  d <- m$soft.y - m$soft.x
  cat(sprintf("%-32s mean diff vs uniform %+6.2f, wins %d of %d\n", cf, mean(d),
              sum(d > 0), length(d)))
}
cat("\n", R.version.string, "|", secs, "s per run |", length(seeds), "seeds\n")
