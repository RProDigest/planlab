# Define a hard or soft constraint

A constraint is a plain R function that looks at a plan and returns how
badly the plan breaks the rule. Hard constraints must reach zero for the
plan to be feasible. Soft constraints express preferences and are traded
off against each other by their weights.

## Usage

``` r
constraint_hard(name, fn, weight = 1)

constraint_soft(name, fn, weight = 1)
```

## Arguments

- name:

  A short, unique name used in score breakdowns.

- fn:

  A function of `(sol, facts)` or `(sol)`.

- weight:

  A positive number multiplying the penalty.

## Value

An object of class `plan_constraint`.

## Details

The function is called as `fn(sol, facts)`, where `sol` is a data frame
with one row per planning entity (the entity columns plus one column for
each planning variable) and `facts` is the `facts` list given to
[`plan_problem()`](https://rprodigest.github.io/planlab/reference/plan_problem.md).
A function with a single argument is called as `fn(sol)`.

It may return, from fastest to most detailed:

- a single non-negative number, the total penalty;

- a numeric or logical vector with one value per row of `sol`, the
  penalty of each entity.
  [`explain_score()`](https://rprodigest.github.io/planlab/reference/explain_score.md)
  lists the entities with a non-zero penalty;

- a named numeric vector, one penalty per group (for example per
  engineer and day).
  [`explain_score()`](https://rprodigest.github.io/planlab/reference/explain_score.md)
  lists the groups by name;

- a data frame of "matches", one row per breach. If it has a column
  named `penalty` that column is summed, otherwise each row counts as 1.
  Building data frames is slow in R, so prefer vectors in constraints
  that run on large plans.

The penalty is multiplied by `weight` and subtracted from the hard or
soft score.

During construction and ruin-and-recreate moves the function may receive
only some of the entities (those assigned so far). Write constraints so
they work on any subset of rows, which vectorised code usually does.

## Examples

``` r
# No engineer may work more than 8 hours on one day
max_hours <- constraint_hard("max 8 hours a day", function(sol, facts) {
  load <- rowsum(sol$hours, paste(sol$engineer, sol$day))
  sum(pmax(load - 8, 0))
})
max_hours
#> <plan_constraint> hard: max 8 hours a day (weight 1)
```
