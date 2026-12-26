Mean, best and worst soft score after 30 seconds, 4 seeds each (all
plans reached 0hard). R 4.3.3, four runs at a time on a 4-core Linux
machine. Higher (closer to 0) is better.

| Set-up | Mean soft | Best | Worst | Mean steps |
|---|---:|---:|---:|---:|
| uniform, 3 small moves | -29.4 | -25.0 | -37.0 | 72,613 |
| UCB1, 3 small moves | -33.3 | -29.8 | -39.3 | 55,963 |
| epsilon-greedy, 3 small moves | -34.4 | -33.0 | -36.3 | 67,438 |
| Thompson, 3 small moves | -34.6 | -26.5 | -42.3 | 54,975 |
| UCB1, 4 moves | -47.8 | -44.0 | -50.0 | 2,100 |
| uniform, 4 moves | -47.8 | -46.5 | -49.8 | 5,238 |
| Thompson (per-evaluation reward), 4 moves | -50.3 | -45.8 | -55.8 | 4,488 |
| Thompson, 4 moves | -51.6 | -47.0 | -57.3 | 1,363 |

"3 small moves" is change, swap and pillar change; "4 moves" adds ruin and
recreate. On this small example two things stand out. Ruin and recreate
costs about 60 score evaluations a step and loses badly under a time
budget, so it is not in `moves_default()`. And none of the bandits beat
uniform selection over the three cheap moves, so `solve_plan()` uses
`select_uniform()` by default. Four seeds is a small sample, and better
credit assignment for the bandits is the next thing to try.
