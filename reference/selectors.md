# Selectors: which move to try next

Each move is an arm of a multi-armed bandit. After a move is tried the
selector is told whether it produced a better plan than the current one
(reward 1) or not (reward 0), and it shifts its choices towards the
moves that have been paying off. This is adaptive operator selection:
which move works best changes during a run (big moves help early, small
ones late), so the selector keeps learning.

## Usage

``` r
select_uniform()

select_eps_greedy(epsilon = 0.1, decay = 1)

select_ucb(c = sqrt(2), decay = 1)

select_thompson(alpha = 1, beta = 1, decay = 0.995)

select_pursuit(p_min = 0.1, learn = 0.1, rate = 0.1)
```

## Arguments

- epsilon:

  Probability of a random move.

- decay:

  Forgetting factor in (0, 1\].

- c:

  Exploration constant for UCB1.

- alpha, beta:

  Beta prior for Thompson sampling.

- p_min:

  Smallest probability any move keeps, for adaptive pursuit. Must be
  below `1 / number of moves`.

- learn:

  Learning rate of the reward estimates, for adaptive pursuit.

- rate:

  Learning rate of the probabilities, for adaptive pursuit.

## Value

An object of class `plan_selector`.

## Details

- `select_uniform()`: pick moves at random with equal probability, the
  usual baseline and the default in
  [`solve_plan()`](https://rprodigest.github.io/planlab/reference/solve_plan.md).

- `select_eps_greedy()`: pick the move with the best success rate,
  except a random one with probability `epsilon`.

- `select_ucb()`: UCB1, success rate plus an exploration bonus that
  shrinks the more a move is tried.

- `select_thompson()`: Thompson sampling with a Beta prior on each
  move's success rate.

- `select_pursuit()`: adaptive pursuit (Thierens, 2005). Keeps a running
  estimate of each move's reward and moves the choice probabilities
  towards the best move, but never lets any move fall below `p_min`, so
  rare but useful moves keep being tried.

What counts as the reward is set by `reward` in
[`solve_plan()`](https://rprodigest.github.io/planlab/reference/solve_plan.md).

`decay` below 1 makes a selector forget old results (each past count is
multiplied by `decay` at every step), so it can follow the change in
which move works. With `decay = 0.995`, results older than a few hundred
steps carry little weight.

These are the same bandit rules as in the author's banditlab package;
planlab carries its own small versions so it has no extra dependency.

## References

Auer, P., Cesa-Bianchi, N. and Fischer, P. (2002). Finite-time analysis
of the multiarmed bandit problem. *Machine Learning*, 47, 235-256.
[doi:10.1023/A:1013689704352](https://doi.org/10.1023/A%3A1013689704352)

Thierens, D. (2005). An adaptive pursuit strategy for allocating
operator probabilities. In *Proceedings of GECCO 2005*, 1539-1546.
[doi:10.1145/1068009.1068251](https://doi.org/10.1145/1068009.1068251)

Fialho, A. (2010). *Adaptive operator selection for optimization*. PhD
thesis, Universite Paris Sud.

## Examples

``` r
select_thompson(decay = 0.995)
#> <plan_selector> Thompson sampling (decay 0.995) 
```
