**Second round: better rewards.** Bandit successes on this example are
rare (about 1 step in 100 finds a better plan), so planlab 0.1.0 adds a
size-of-improvement reward (`reward = "delta"`) and adaptive pursuit
(`select_pursuit()`), which keeps a floor of 10% on every move. Same
30-second budget, three cheap moves, 6 seeds (`bench/rewards.R`):

| Set-up | Mean soft | Best | Worst | vs uniform, same seed |
|---|---:|---:|---:|---|
| adaptive pursuit, success reward | -31.3 | -27.0 | -36.3 | +1.6, better on 5 of 6 |
| adaptive pursuit, delta reward | -32.0 | -26.3 | -39.3 | +1.0, better on 3 of 6 |
| UCB1, delta reward | -32.3 | -28.0 | -35.3 | +0.6, better on 2 of 6 |
| Thompson, success reward | -32.5 | -30.8 | -36.8 | +0.4, better on 3 of 6 |
| uniform | -33.0 | -28.0 | -38.3 | |
| Thompson, delta reward, no decay | -33.5 | -29.0 | -38.3 | -0.5, better on 3 of 6 |
| epsilon-greedy, delta reward | -35.3 | -30.8 | -42.3 | -2.3, better on 2 of 6 |

Adaptive pursuit looked best, so it was checked again on 12 fresh seeds
(`bench/pursuit_check.R`): uniform averaged -33.3 and pursuit -34.1, each
better on 6 of 12 seeds (paired Wilcoxon p = 0.88). The gaps above are
within the spread between seeds, and the first round's gap was smaller
than it looked with only 4 seeds. On this example no bandit beats random
choice, so `select_uniform()` stays the default. The likely reason is that
the three cheap moves are about equally useful here; a problem where one
move is clearly better or worse at different stages is where a bandit
should help.
