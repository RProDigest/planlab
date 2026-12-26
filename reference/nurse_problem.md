# The nurse roster as a planning problem

Builds a
[`plan_problem()`](https://rprodigest.github.io/planlab/reference/plan_problem.md)
from
[nr_shifts](https://rprodigest.github.io/planlab/reference/nurse_data.md),
[nr_nurses](https://rprodigest.github.io/planlab/reference/nurse_data.md),
[nr_unavailable](https://rprodigest.github.io/planlab/reference/nurse_data.md)
and
[nr_requests](https://rprodigest.github.io/planlab/reference/nurse_data.md).
Each shift slot (planning entity) gets a `nurse` (planning variable).
This is a larger problem than
[`drive_test_problem()`](https://rprodigest.github.io/planlab/reference/drive_test_problem.md),
with rules that pull in different directions, so it is a better test of
which moves pay off.

## Usage

``` r
nurse_problem(
  shifts = planlab::nr_shifts,
  nurses = planlab::nr_nurses,
  unavailable = planlab::nr_unavailable,
  requests = planlab::nr_requests,
  max_run = 5L
)
```

## Arguments

- shifts, nurses, unavailable, requests:

  The data; defaults are the shipped example.

- max_run:

  Most days in a row before the consecutive-days penalty.

## Value

A `plan_problem`.

## Details

Hard constraints:

- **one shift a day**: a nurse works at most one shift per day;

- **rest after night**: no early shift the morning after a night;

- **head nurse**: head-nurse slots go to head nurses;

- **unavailable**: nobody works on a day they cannot.

Soft constraints:

- **contract hours**: shifts above `max_shifts` or below `min_shifts`
  (weight 5 per shift);

- **consecutive days**: days worked in a row beyond `max_run`;

- **shift requests**: shifts a nurse asked not to work (weight 2);

- **split weekends**: weekends where a nurse works only one of the two
  days.

## Examples

``` r
prob <- nurse_problem()
prob
#> <plan_problem>
#>   Entities:   264
#>   Variable:    nurse (18 values)
#>   Constraints: 4 hard, 4 soft
```
