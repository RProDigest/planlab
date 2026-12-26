test_that("score_plan adds weighted penalties", {
  p <- toy_problem()
  sol <- p$entities
  sol$worker <- "B"
  sol$day <- 2
  # B on day 2 carries 20 hours: 12 over. Job 1 not with A: 3. Six on day 2: 6.
  s <- score_plan(p, sol)
  expect_equal(unclass(s), c(hard = -12, soft = -9))
  expect_output(print(s), "-12hard/-9soft")
})

test_that("score comparison is hard first, then soft", {
  expect_true(planlab:::score_better(c(0, -100), c(-1, 0)))
  expect_true(planlab:::score_better(c(-1, -2), c(-1, -3)))
  expect_false(planlab:::score_better(c(-1, -3), c(-1, -3)))
  expect_true(planlab:::score_not_worse(c(-1, -3), c(-1, -3)))
})

test_that("negative or non-numeric penalties are rejected", {
  p <- plan_problem(data.frame(a = 1), list(x = 1:2),
                    list(constraint_soft("bad", function(sol) -1)))
  sol <- data.frame(a = 1, x = 1)
  expect_error(score_plan(p, sol), "negative penalty")
  p2 <- plan_problem(data.frame(a = 1), list(x = 1:2),
                     list(constraint_soft("bad", function(sol) "x")))
  expect_error(score_plan(p2, sol), "must return")
})

test_that("score_plan checks the solution", {
  p <- toy_problem()
  expect_error(score_plan(p, p$entities), "no column")
  sol <- p$entities; sol$worker <- NA; sol$day <- 1
  expect_error(score_plan(p, sol), "unassigned")
})

test_that("explain_score totals match score_plan and keep breaches", {
  p <- toy_problem()
  sol <- p$entities
  sol$worker <- c("B", "B", "B", "A", "A", "A")
  sol$day <- c(1, 1, 2, 1, 2, 2)
  ex <- explain_score(p, sol)
  s <- score_plan(p, sol)
  expect_equal(ex$score, s)
  hard <- sum(ex$summary$score_impact[ex$summary$level == "hard"])
  soft <- sum(ex$summary$score_impact[ex$summary$level == "soft"])
  expect_equal(c(hard = hard, soft = soft), unclass(s))
  # per-row logical result lists the entity
  m <- ex$matches[["job 1 with A"]]
  expect_equal(m$job, 1)
  expect_equal(m$penalty, 1)
  expect_output(print(ex), "Score:")
  # named vector result lists groups
  sol$day <- 1
  m2 <- explain_score(p, sol)$matches[["max 8 hours"]]
  # B carries jobs 1-3 on day 1, 12 hours: 4 over. A's 8 hours are fine.
  expect_equal(m2$group, "B 1")
  expect_equal(m2$penalty, 4)

})

test_that("data frame results are summed by their penalty column", {
  p <- plan_problem(data.frame(a = 1:3), list(x = 1:2), list(
    constraint_soft("rows", function(sol) sol[sol$x == 2, , drop = FALSE]),
    constraint_soft("pen", function(sol) data.frame(id = 1, penalty = 2.5))
  ))
  sol <- data.frame(a = 1:3, x = c(2, 2, 1))
  expect_equal(unclass(score_plan(p, sol)), c(hard = 0, soft = -4.5))
  ex <- explain_score(p, sol)
  expect_equal(nrow(ex$matches$rows), 2)
})
