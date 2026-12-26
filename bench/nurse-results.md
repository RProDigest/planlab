**Third round: a larger nurse roster.** `nurse_problem()` has 264 shift
slots over four weeks, 18 nurses, four hard rules and four soft ones.
Four moves: change, swap, swap within the same day and pillar change.
30 seconds a run, 10 seeds, each bandit paired with uniform on the same
seed (`bench/nurse.R`).

From a **random start** (much to repair; no run reached 0hard in 30
seconds):

| Set-up | Mean hard | Mean soft | vs uniform, same seed | Wilcoxon p |
|---|---:|---:|---|---:|
| Thompson, success reward | -54.4 | -239.4 | better on 10 of 10 | 0.006 |
| adaptive pursuit, success | -57.6 | -251.3 | better on 8 of 10 | 0.025 |
| adaptive pursuit, delta | -58.9 | -304.8 | better on 4 of 10 | 0.54 |
| uniform | -60.1 | -335.7 | | |
| UCB1, delta | -61.6 | -337.4 | better on 5 of 10 | 0.31 |

Here Thompson sampling learned to spend about 70% of steps on the change
move, which repairs hard breaches fastest, and beat uniform choice on
every seed.

From the **greedy start** (the default, already feasible):

| Set-up | Mean soft | vs uniform, same seed | Wilcoxon p |
|---|---:|---|---:|
| adaptive pursuit, success | -21.6 | better on 4, worse on 4 of 10 | 0.73 |
| adaptive pursuit, delta | -22.3 | better on 5, worse on 4 of 10 | 0.95 |
| uniform | -22.4 | | |
| Thompson, success | -22.7 | better on 4, worse on 5 of 10 | 0.95 |
| UCB1, delta | -23.2 | better on 2, worse on 3 of 10 | 0.42 |

All 50 greedy-start runs were feasible, and no bandit differed from
uniform. So the bandit pays when the search starts far from a good plan
and one move is clearly the most useful, and makes no difference once a
good first plan is in hand. `select_uniform()` with the greedy start
stays the default; use `select_thompson()` when you start from a random
or poor plan.
