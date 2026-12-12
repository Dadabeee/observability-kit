# Reproducible monitoring experiment

This report covers an experiment in wiring telemetry together. Both HTTP fixtures are built on the standard library and hold their state in memory; they never do real purchasing work, run SQL or deliver webhooks. How fast they respond therefore says nothing about production throughput or scaling, and cannot support claims about database bottlenecks.

## Evidence recorded locally

The native proof ran on Windows using Python 3.12.10, Prometheus 3.13.3 and k6 2.3.0. It issued ten smoke iterations in sequence for each service, which came to 30 purchasing requests and 40 connector requests, and none failed semantically. Prometheus returned finite HTTP rates and histogram estimates, and the accepted-event rate was above zero. When purchasing was stopped, its scrape signal dropped to zero while connector stayed up; starting it again brought the scrape signal back. Metrics from the worker never appeared.

The committed [native evidence record](docs/native-proof.json) keeps the query results as returned, along with the run time, the versions of the executables and hashes of the relevant source files. Locally it scrapes every two seconds, whereas the cluster scrapes every ten. From one rerun to the next, timestamps, sampled rates, handler durations and OS scheduling all vary. Contract tests that are fixed, and promtool fixtures that are analytic, behave deterministically; runtime evidence is simply what one run observed.

Seven more real k6 scenarios check that the error-rate denominator is exactly right. GraphQL errors returned with HTTP 200, malformed JSON from the health endpoint and invalid 201 event receipts all produce the expected nonzero exit codes. Observations that succeed contribute zeros, just as failed ones contribute ones.

## Profiles and keeping evidence

By default `PROFILE=smoke` runs a single VU with `ITERATIONS=1`, an integer that can be set anywhere from 1 to 100000. Each request that is evaluated contributes one `request_errors` Rate observation and one `evaluated_requests` Counter observation. For smoke to pass, both the semantic and the transport failure rates must be zero.

Choosing `PROFILE=load` ramps to 5 VUs over 30 seconds, then to 10 over one minute, then to 20 over 30 seconds, and finally back to zero over 30 seconds. That is 150 seconds in total, paced at one second per iteration. The local gates shown for illustration are semantic and transport failure rates under 5%, HTTP duration p95 under 500 ms and p99 under 1000 ms. They exist for demonstration and are not a service-level objective anyone has adopted. A VU count describes concurrency; it does not guarantee a request rate. No capacity result has been published from this load profile.

```sh
PROFILE=load OUTPUT_DIR="$PWD/.local/my-load-run" bash load-testing/run-load-test.sh
```

For both services the runner keeps the raw NDJSON points and the summaries and logs, records the start and end in UTC, and notes the k6 version and the source HEAD. If either service misses its gates the runner returns failure, so a failure of the first service cannot be masked by a later run that succeeds. In the child shell, k6 configuration and output options inherited from the environment are cleared; the config is empty, usage reporting is turned off, and every test URL stays on loopback.

A capacity report for real applications should record the exact application revisions; the datasets and database state; the authentication and workload mix; resolved image digests; CPU and memory of the host or nodes; limits; tool versions; the requested profile; the source commit; and every run, successful or failed. It should also include the actual observation windows and the raw latency and error distributions. Before blaming any bottleneck, correlate metrics with logs. This repository provides the path for collecting all of that, but it publishes no capacity estimate for real apps.

## Evidence from the cluster

The proof in Ubuntu CI records the API-server dry run, rollout readiness, API responses for the provisioned dashboard and datasource, datasource proxy queries that succeed, 80 semantic k6 request checks, finite values from the recording rules, and targets going down and recovering. The pod and node JSON includes runtime and resource settings and the resolved image IDs. Artifacts are kept even when the proof fails. Passing the native test suite is no replacement for looking at the kind job on the same commit.
