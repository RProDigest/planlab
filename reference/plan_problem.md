# Describe a planning problem

A planning problem has three parts, following the vocabulary used by
constraint solvers such as Timefold and SolverForge:

## Usage

``` r
plan_problem(entities, variables, constraints, facts = list(), pinned = NULL)
```

## Arguments

- entities:

  A data frame, one row per planning entity. If it already has a column
  named like a planning variable, those values are used as the starting
  plan when
  [`solve_plan()`](https://rprodigest.github.io/planlab/reference/solve_plan.md)
  is called with `init = "given"`, and for pinned rows.

- variables:

  A named list. Each element is a vector of the values that planning
  variable may take.

- constraints:

  A list of constraints made by
  [`constraint_hard()`](https://rprodigest.github.io/planlab/reference/constraint_hard.md)
  and
  [`constraint_soft()`](https://rprodigest.github.io/planlab/reference/constraint_hard.md).

- facts:

  A list of problem facts passed to every constraint.

- pinned:

  Optional. Either a logical vector with one value per entity, or the
  name of a logical column of `entities`. Pinned entities keep their
  given values and are never moved.

## Value

An object of class `plan_problem`.

## Details

- **planning entities**: the rows of `entities`, the things that get
  assigned (a visit, a shift, a lesson);

- **planning variables**: the columns the solver fills in for each
  entity, each with a domain of allowed values (an engineer, a day);

- **problem facts**: everything else the constraints need, which the
  solver never changes (skills, leave, travel times), passed as `facts`.

## See also

[`solve_plan()`](https://rprodigest.github.io/planlab/reference/solve_plan.md),
[`score_plan()`](https://rprodigest.github.io/planlab/reference/score_plan.md),
[`explain_score()`](https://rprodigest.github.io/planlab/reference/explain_score.md)

## Examples

``` r
jobs <- data.frame(job = 1:4, hours = c(3, 5, 2, 6))
prob <- plan_problem(
  entities = jobs,
  variables = list(worker = c("A", "B")),
  constraints = list(
    constraint_hard("max 8 hours", function(sol) {
      sum(pmax(rowsum(sol$hours, sol$worker) - 8, 0))
    })
  )
)
prob
#> <plan_problem>
#>   Entities:   4
#>   Variable:    worker (2 values)
#>   Constraints: 1 hard, 0 soft
```
