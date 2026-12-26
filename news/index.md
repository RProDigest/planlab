# Changelog

## planlab 0.1.0

- First version:
  [`plan_problem()`](https://rprodigest.github.io/planlab/reference/plan_problem.md),
  hard and soft constraints as R functions, greedy construction, change,
  swap, pillar and ruin-and-recreate moves, hill climbing, late
  acceptance and simulated annealing, uniform and bandit move selection,
  [`explain_score()`](https://rprodigest.github.io/planlab/reference/explain_score.md),
  pinning, and the drive-test roster example.
- Adaptive pursuit selector
  ([`select_pursuit()`](https://rprodigest.github.io/planlab/reference/selectors.md))
  and a size-of-improvement reward (`reward = "delta"`), with equal-time
  benchmarks in `bench/`.
- Nurse roster example
  ([`nurse_problem()`](https://rprodigest.github.io/planlab/reference/nurse_problem.md),
  264 shifts, 18 nurses) and `move_swap(within = )` for swaps inside a
  group such as a day.
- Hex sticker (`man/figures/logo.png`, drawn by `data-raw/sticker.R`).
