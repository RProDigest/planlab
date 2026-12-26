# Plot a solver run

Draws the best hard and soft scores over the run, and how often the
selector picked each move.

## Usage

``` r
# S3 method for class 'plan_result'
plot(x, ...)
```

## Arguments

- x:

  A `plan_result`.

- ...:

  Not used.

## Value

`x`, invisibly.

## Examples

``` r
res <- solve_plan(drive_test_problem(), max_steps = 1000, seed = 1)
plot(res)
```
