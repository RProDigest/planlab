test_that("the toy problem is solved to a perfect score", {
  p <- toy_problem()
  for (init in c("greedy", "random")) {
    r <- solve_plan(p, init = init, max_steps = 3000, seed = 1)
    # best possible: 20 hours against 16 on day 1, so one 4-hour job goes to
    # day 2; job 1 stays with A
    expect_equal(unclass(r$score), c(hard = 0, soft = -1), label = init)
    expect_equal(score_plan(p, r$solution), r$score)
  }
})

test_that("results are reproducible and leave the global seed alone", {
  set.seed(99)
  before <- .Random.seed
  p <- toy_problem()
  r1 <- solve_plan(p, max_steps = 200, seed = 7, init = "random")
  r2 <- solve_plan(p, max_steps = 200, seed = 7, init = "random")
  expect_identical(r1$solution, r2$solution)
  expect_identical(r1$trace, r2$trace)
  expect_identical(.Random.seed, before)
})

test_that("best score in the trace never gets worse", {
  r <- solve_plan(toy_problem(), init = "random", max_steps = 500, seed = 3,
                  trace_every = 1, unimproved_steps = 400)
  tr <- r$trace
  for (i in seq_len(nrow(tr))[-1]) {
    expect_true(planlab:::score_not_worse(c(tr$best_hard[i], tr$best_soft[i]),
                                          c(tr$best_hard[i - 1], tr$best_soft[i - 1])))
  }
  expect_equal(sum(r$moves$picked), r$steps)
})

test_that("stopping rules work", {
  p <- toy_problem()
  r <- solve_plan(p, max_steps = 50, init = "random", seed = 2,
                  acceptor = accept_hill(), moves = move_change())
  expect_lte(r$steps, 50)
  r2 <- solve_plan(p, max_steps = 1e5, unimproved_steps = 30, seed = 2)
  expect_equal(r2$stop_reason, "unimproved_steps")
  pp <- plan_problem(data.frame(a = 1:2), list(x = 1:2),
                     list(constraint_soft("zero", function(sol) 0)))
  expect_equal(solve_plan(pp, seed = 1)$stop_reason, "perfect score")
})

test_that("init = 'given' starts from the entity columns", {
  p <- toy_problem()
  ents <- p$entities
  ents$worker <- "A"; ents$day <- 1L
  p2 <- plan_problem(ents, p$variables, p$constraints)
  r <- solve_plan(p2, init = "given", max_steps = 0)
  expect_equal(r$solution$worker, rep("A", 6))
  expect_error(solve_plan(p, init = "given"), "complete column")
})

test_that("solve_plan checks its arguments", {
  p <- toy_problem()
  expect_error(solve_plan(list()), "plan_problem")
  expect_error(solve_plan(p, moves = list(1)), "list of moves")
  expect_error(solve_plan(p, acceptor = 1), "accept_late")
  expect_error(solve_plan(p, selector = 1), "select_")
})

test_that("the drive-test roster becomes feasible and better than the start", {
  p <- drive_test_problem()
  r <- solve_plan(p, max_steps = 300, seed = 11)
  expect_gte(r$score[["hard"]], 0)
  expect_true(planlab:::score_not_worse(r$score, r$initial_score))
  expect_s3_class(as.data.frame(r), "data.frame")
  expect_output(print(r), "Best score")
  pdf(NULL)
  expect_invisible(plot(r))
  dev.off()
})
