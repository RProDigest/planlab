# A toy problem: 6 jobs to 2 workers over 2 days, at most 8 hours per
# worker-day, and job 1 prefers worker A.
toy_problem <- function(pinned = NULL) {
  jobs <- data.frame(job = 1:6, hours = c(4, 4, 4, 4, 2, 2))
  plan_problem(
    entities = jobs,
    variables = list(worker = c("A", "B"), day = 1:2),
    constraints = list(
      constraint_hard("max 8 hours", function(sol) {
        load <- rowsum(sol$hours, paste(sol$worker, sol$day))[, 1]
        pmax(load - 8, 0)[load > 8]
      }),
      constraint_soft("job 1 with A", function(sol) sol$job == 1 & sol$worker != "A",
                      weight = 3),
      constraint_soft("prefer day 1", function(sol) sum(sol$day == 2))
    ),
    pinned = pinned
  )
}
