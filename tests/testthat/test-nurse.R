test_that("nurse roster constraints count what they should", {
  p <- nurse_problem()
  sol <- p$entities
  sol$nurse <- "N01"           # a head nurse, full-time, on every shift
  ex <- explain_score(p, sol)
  s <- ex$summary
  per_day <- tapply(rep(1, nrow(sol)), sol$day, sum)
  expect_equal(s$penalty[s$constraint == "one shift a day"], sum(per_day - 1))
  expect_equal(s$penalty[s$constraint == "head nurse"], 0)
  # rest after night: every day after a night has early shifts by N01
  n_early_after <- sum(sol$shift == "E" & sol$day > 1)
  expect_equal(s$penalty[s$constraint == "rest after night"], n_early_after)
  # contract: N01 works all 264 shifts, max 18; the other 17 work none
  expected_contract <- (264 - 18) + sum(nr_nurses$min_shifts[-1])
  expect_equal(s$penalty[s$constraint == "contract shifts"], expected_contract)
})

test_that("the greedy nurse roster is feasible and search keeps it so", {
  p <- nurse_problem()
  r <- solve_plan(p, moves = list(move_change(), move_swap(within = "day")),
                  max_steps = 200, seed = 4)
  expect_gte(r$score[["hard"]], 0)
  expect_true(planlab:::score_not_worse(r$score, r$initial_score))
})
