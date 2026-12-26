# planlab 0.1.0

* First version: `plan_problem()`, hard and soft constraints as R
  functions, greedy construction, change, swap, pillar and
  ruin-and-recreate moves, hill climbing, late acceptance and simulated
  annealing, uniform and bandit move selection, `explain_score()`, pinning,
  and the drive-test roster example.
* Adaptive pursuit selector (`select_pursuit()`) and a size-of-improvement
  reward (`reward = "delta"`), with equal-time benchmarks in `bench/`.
* Nurse roster example (`nurse_problem()`, 264 shifts, 18 nurses) and
  `move_swap(within = )` for swaps inside a group such as a day.
* Hex sticker (`man/figures/logo.png`, drawn by `data-raw/sticker.R`).
