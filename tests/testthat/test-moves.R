make_ctx <- function(p) {
  counter <- new.env(); counter$n <- 0
  list(problem = p, movable = which(!p$pinned),
       combos = planlab:::value_combos(p), counter = counter)
}

test_that("every default move keeps values inside their domains", {
  set.seed(3)
  p <- drive_test_problem()
  ctx <- make_ctx(p)
  sol <- planlab:::construct_random(p)
  for (mv in moves_default()) {
    for (r in 1:20) {
      new <- mv$fn(sol, ctx)
      if (is.null(new)) next
      expect_true(all(new$engineer %in% p$variables$engineer))
      expect_true(all(new$day %in% p$variables$day))
      expect_equal(nrow(new), nrow(sol))
      expect_identical(new$visit, sol$visit)
    }
  }
})

test_that("change and swap alter the plan", {
  set.seed(1)
  p <- toy_problem()
  ctx <- make_ctx(p)
  sol <- planlab:::construct_random(p)
  ch <- move_change()$fn(sol, ctx)
  expect_equal(sum(ch$worker != sol$worker) + sum(ch$day != sol$day), 1)
  sol$worker <- c("A", "B", "A", "B", "A", "B")
  sw <- move_swap("worker")$fn(sol, ctx)
  expect_equal(sum(sw$worker != sol$worker), 2)
  expect_equal(sort(sw$worker), sort(sol$worker))
})

test_that("pillar change moves a group sharing a value", {
  set.seed(2)
  p <- toy_problem()
  ctx <- make_ctx(p)
  sol <- p$entities; sol$worker <- "A"; sol$day <- 1
  new <- move_pillar_change("worker", sub = FALSE)$fn(sol, ctx)
  expect_true(all(new$worker == "B"))
})

test_that("pinned entities never move", {
  expect_error(toy_problem(pinned = c(TRUE, rep(FALSE, 5))), "Pinned entities need")
  ents <- data.frame(job = 1:6, hours = c(4, 4, 4, 4, 2, 2),
                     worker = c("B", NA, NA, NA, NA, NA), day = c(2, NA, NA, NA, NA, NA))
  p <- plan_problem(ents, list(worker = c("A", "B"), day = 1:2),
                    toy_problem()$constraints, pinned = c(TRUE, rep(FALSE, 5)))
  ctx <- make_ctx(p)
  set.seed(5)
  sol <- planlab:::construct_random(p)
  expect_equal(sol$worker[1], "B")
  for (mv in moves_default()) for (r in 1:30) {
    new <- mv$fn(sol, ctx)
    if (!is.null(new)) {
      expect_equal(new$worker[1], "B")
      expect_equal(new$day[1], 2)
    }
  }
})

test_that("custom moves are called with the plan, problem and movable rows", {
  seen <- NULL
  mv <- move_custom("mine", function(sol, problem, movable) {
    seen <<- movable
    sol
  })
  p <- toy_problem()
  mv$fn(planlab:::construct_random(p), make_ctx(p))
  expect_equal(seen, 1:6)
  expect_output(print(mv), "mine")
  expect_error(move_custom("x", 1), "function")
})

test_that("swap within a column only swaps entities that share its value", {
  set.seed(8)
  p <- nurse_problem()
  ctx <- make_ctx(p)
  sol <- planlab:::construct_random(p)
  mv <- move_swap(within = "day")
  expect_equal(mv$name, "swap_within_day")
  for (r in 1:30) {
    new <- mv$fn(sol, ctx)
    if (is.null(new)) next
    changed <- which(new$nurse != sol$nurse)
    expect_length(changed, 2)
    expect_equal(length(unique(sol$day[changed])), 1)
  }
  expect_error(move_swap(within = 1), "one entity column")
  expect_error(move_swap(within = "nope")$fn(sol, ctx), "not in the plan")
})
