test_that("hill climbing accepts equal or better plans only", {
  a <- accept_hill()
  st <- a$init(c(0, -10), 100)
  expect_true(a$accept(st, c(0, -10), c(0, -10), 1))
  expect_true(a$accept(st, c(0, -5), c(0, -10), 1))
  expect_false(a$accept(st, c(-1, 0), c(0, -10), 1))
})

test_that("late acceptance compares with the score L steps back", {
  a <- accept_late(length = 2)
  st <- a$init(c(0, -10), 100)
  # worse than current (-5) but not worse than history (-10): accepted
  expect_true(a$accept(st, c(0, -8), c(0, -5), 1))
  # history slot 2 is still -10
  expect_true(a$accept(st, c(0, -9), c(0, -8), 2))
  # slot 1 now holds -8; -12 is worse than both
  expect_false(a$accept(st, c(0, -12), c(0, -9), 3))
  expect_error(accept_late(0), "positive")
})

test_that("annealing always accepts improvements", {
  set.seed(1)
  a <- accept_anneal(t_start = 1)
  st <- a$init(c(0, -10), 100)
  expect_true(a$accept(st, c(0, -9), c(0, -10), 1))
  expect_false(a$accept(st, c(-1, -9), c(0, -10), 1))
})

test_that("bandit selectors learn the arm that pays", {
  set.seed(10)
  for (sel in list(select_eps_greedy(0.1), select_ucb(), select_thompson(decay = 1))) {
    st <- planlab:::selector_state(3)
    pulls <- integer(3)
    p_win <- c(0.05, 0.6, 0.1)
    for (t in 1:600) {
      arm <- sel$choose(st)
      pulls[arm] <- pulls[arm] + 1
      planlab:::selector_update(sel, st, arm, stats::rbinom(1, 1, p_win[arm]))
    }
    expect_equal(which.max(pulls), 2, label = sel$name)
  }
  expect_error(select_thompson(decay = 0), "decay")
})

test_that("uniform selection is roughly even", {
  set.seed(4)
  st <- planlab:::selector_state(4)
  arms <- replicate(4000, select_uniform()$choose(st))
  expect_true(all(abs(table(arms) / 4000 - 0.25) < 0.03))
})
