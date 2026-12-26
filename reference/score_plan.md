# Score a plan

Runs every constraint on a complete plan and returns its score. The hard
score is minus the weighted sum of hard penalties and the soft score is
minus the weighted sum of soft penalties, so `0hard/0soft` is a perfect
plan. Scores compare hard first, then soft.

## Usage

``` r
score_plan(problem, solution)
```

## Arguments

- problem:

  A
  [`plan_problem()`](https://rprodigest.github.io/planlab/reference/plan_problem.md).

- solution:

  A data frame with the entity columns and one column for each planning
  variable, such as `result$solution` from
  [`solve_plan()`](https://rprodigest.github.io/planlab/reference/solve_plan.md).

## Value

A `plan_score`: a named numeric vector with elements `hard` and `soft`.

## See also

[`explain_score()`](https://rprodigest.github.io/planlab/reference/explain_score.md)
for the breakdown by constraint.

## Examples

``` r
prob <- drive_test_problem()
sol <- prob$entities
sol$engineer <- "E01"
sol$day <- 1
score_plan(prob, sol)
#> -198hard/-62soft (infeasible) 
```
