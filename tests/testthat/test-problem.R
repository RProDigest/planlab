test_that("plan_problem validates its inputs", {
  ok <- constraint_soft("c", function(sol) 0)
  expect_error(plan_problem(data.frame(), list(x = 1:2), list(ok)), "at least one row")
  expect_error(plan_problem(data.frame(a = 1), list(1:2), list(ok)), "named list")
  expect_error(plan_problem(data.frame(a = 1), list(x = integer(0)), list(ok)), "non-empty")
  expect_error(plan_problem(data.frame(a = 1), list(x = 1:2), list("nope")), "constraint_hard")
  expect_error(plan_problem(data.frame(a = 1), list(x = 1:2), list(ok, ok)), "unique")
  expect_error(plan_problem(data.frame(a = 1, x = 3), list(x = 1:2), list(ok)), "outside")
  expect_error(plan_problem(data.frame(a = 1), list(x = 1:2), list(ok), pinned = TRUE),
               "Pinned entities need")
})

test_that("a single constraint and a pinned column are accepted", {
  p <- plan_problem(data.frame(a = 1:2, x = c(1, NA), fix = c(TRUE, FALSE)),
                    list(x = 1:3), constraint_hard("c", function(sol) 0),
                    pinned = "fix")
  expect_s3_class(p, "plan_problem")
  expect_equal(p$pinned, c(TRUE, FALSE))
  expect_output(print(p), "1 pinned")
})

test_that("constraint helpers check arguments", {
  expect_error(constraint_hard("", function(sol) 0), "non-empty")
  expect_error(constraint_hard("a", 1), "function")
  expect_error(constraint_soft("a", function(sol) 0, weight = -1), "positive")
  expect_output(print(constraint_soft("a", function(sol) 0)), "soft: a")
})
