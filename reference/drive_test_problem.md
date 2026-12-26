# The drive-test roster as a planning problem

Builds a
[`plan_problem()`](https://rprodigest.github.io/planlab/reference/plan_problem.md)
from
[dt_visits](https://rprodigest.github.io/planlab/reference/drive_test_data.md),
[dt_engineers](https://rprodigest.github.io/planlab/reference/drive_test_data.md),
[dt_leave](https://rprodigest.github.io/planlab/reference/drive_test_data.md)
and
[dt_travel](https://rprodigest.github.io/planlab/reference/drive_test_data.md).
Each visit (planning entity) gets an `engineer` and a `day` (planning
variables). The constraints are written as plain R functions; print this
function to see them.

## Usage

``` r
drive_test_problem(
  visits = planlab::dt_visits,
  engineers = planlab::dt_engineers,
  leave = planlab::dt_leave,
  travel = planlab::dt_travel,
  max_hours = 8,
  weights = c(travel = 1, late = 2, fair = 0.5)
)
```

## Arguments

- visits, engineers, leave, travel:

  The data; defaults are the shipped example.

- max_hours:

  Most hours an engineer may work in a day.

- weights:

  Named numeric vector of soft weights for `travel`, `late` and `fair`.

## Value

A `plan_problem`.

## Details

Hard constraints:

- **skill match**: the engineer has the skill the visit needs;

- **on leave**: the engineer is not on leave that day;

- **max hours a day**: no engineer works more than `max_hours` in a day
  (penalty is the hours over).

Soft constraints:

- **travel**: travel hours from the engineer's home region to the site;

- **late visit**: days past the due day, times priority;

- **fair workload**: total distance of each engineer's weekly hours from
  the average.

## Examples

``` r
prob <- drive_test_problem()
prob
#> <plan_problem>
#>   Entities:   60
#>   Variable:    engineer (8 values)
#>   Variable:    day (5 values)
#>   Constraints: 3 hard, 3 soft
```
