# Explain why a plan lost points

Runs each constraint on a plan and reports its penalty, so you can see
which rules a plan breaks and by how much. When a constraint returns a
data frame of matches, those rows are kept, so you can see exactly which
entities broke the rule.

## Usage

``` r
explain_score(problem, solution)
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

An object of class `plan_explain`, a list with:

- `score`: the
  [`score_plan()`](https://rprodigest.github.io/planlab/reference/score_plan.md)
  score;

- `summary`: a data frame with one row per constraint (`constraint`,
  `level`, `weight`, `matches`, `penalty`, `score_impact`);

- `matches`: a named list of the match data frames returned by
  constraints (`NULL` for constraints that return a number).

## Examples

``` r
prob <- drive_test_problem()
res <- solve_plan(prob, max_steps = 500, seed = 1)
explain_score(prob, res)
#> Score: 0hard/-63.25soft 
#> 
#>       constraint level weight matches penalty score_impact
#>      skill match  hard    1.0       0     0.0         0.00
#>         on leave  hard    1.0       0     0.0         0.00
#>  max hours a day  hard    1.0       0     0.0         0.00
#>           travel  soft    1.0      29    35.0       -35.00
#>       late visit  soft    2.0       6    11.0       -22.00
#>    fair workload  soft    0.5      NA    12.5        -6.25
#> 
#> Breaches of 'travel' (29 in all, first 3):
#>  visit engineer day penalty
#>    V04      E06   2       2
#>    V06      E04   3       1
#>    V11      E03   1       1
#> Breaches of 'late visit' (6 in all, first 3):
#>  visit engineer day penalty
#>    V27      E02   3       1
#>    V40      E06   4       1
#>    V41      E05   3       4
```
