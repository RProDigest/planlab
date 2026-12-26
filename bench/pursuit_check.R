# Follow-up to bench/rewards.R: uniform vs adaptive pursuit (success reward)
# on 12 fresh seeds. Run from the package root: Rscript bench/pursuit_check.R
library(planlab)
prob <- drive_test_problem()
seeds <- 7:18
jobs <- expand.grid(config = c("uniform", "pursuit"), seed = seeds, stringsAsFactors = FALSE)
res <- parallel::mclapply(seq_len(nrow(jobs)), function(j) {
  sel <- if (jobs$config[j] == "uniform") select_uniform() else select_pursuit()
  r <- solve_plan(prob, selector = sel, reward = "success", time_limit = 30,
                  max_steps = 1e7, seed = jobs$seed[j])
  data.frame(config = jobs$config[j], seed = jobs$seed[j],
             hard = r$score[["hard"]], soft = r$score[["soft"]], steps = r$steps)
}, mc.cores = parallel::detectCores())
res <- do.call(rbind, res)
w <- reshape(res[, c("config", "seed", "soft")], idvar = "seed", timevar = "config",
             direction = "wide")
print(w, row.names = FALSE)
d <- w$soft.pursuit - w$soft.uniform
cat(sprintf("mean uniform %.2f, mean pursuit %.2f, mean diff %+.2f, pursuit better on %d of %d\n",
            mean(w$soft.uniform), mean(w$soft.pursuit), mean(d), sum(d > 0), length(d)))
print(stats::wilcox.test(w$soft.pursuit, w$soft.uniform, paired = TRUE, exact = FALSE))
cat("all feasible:", all(res$hard >= 0), "\n")
