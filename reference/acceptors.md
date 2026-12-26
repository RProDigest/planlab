# Acceptors: when to take a proposed plan

At every step the solver proposes a new plan and the acceptor decides
whether to move to it.

## Usage

``` r
accept_hill()

accept_late(length = 400L)

accept_anneal(t_start = NULL, t_end = 0.01, hard_weight = 10000)
```

## Arguments

- length:

  Number of past steps late acceptance remembers.

- t_start, t_end:

  Start and end temperatures. `t_start = NULL` sets it to 5% of the size
  of the starting soft score (at least 1).

- hard_weight:

  How many soft points one hard point is worth for annealing.

## Value

An object of class `plan_acceptor`.

## Details

- `accept_hill()`: hill climbing. Accept any plan that is not worse than
  the current one (sideways moves are allowed, which helps on flat
  scores).

- `accept_late()`: late acceptance hill climbing (Burke and Bykov,
  2017). Accept a plan that is not worse than the current one, or not
  worse than the plan the search held `length` steps ago. A longer
  memory explores more before settling. Scores compare hard first, then
  soft, so there is no temperature to tune.

- `accept_anneal()`: simulated annealing on the combined score
  `hard * hard_weight + soft`. Worse plans are accepted with probability
  `exp(delta / T)`, where `T` cools geometrically from `t_start` to
  `t_end` over the run.

## References

Burke, E. K. and Bykov, Y. (2017). The late acceptance hill-climbing
heuristic. *European Journal of Operational Research*, 258(1), 70-78.
[doi:10.1016/j.ejor.2016.07.012](https://doi.org/10.1016/j.ejor.2016.07.012)

## Examples

``` r
accept_late(length = 500)
#> <plan_acceptor> late acceptance (500) 
```
