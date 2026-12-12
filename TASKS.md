# Scope and follow-up

Done during this upgrade:

- Monitoring configuration is canonical and content-hashed, and the Grafana datasource has an explicit UID.
- Rules for rates, resets, idle periods, missing data and histograms are checked numerically, and no counter is shown as queue depth.
- k6 checks are semantic: each request yields exactly one error-rate sample, and raw points are kept.
- Fixtures are synthetic, keep route labels bounded and make no cloud calls.
- Dedicated kind contexts and private kubeconfigs; optional app builds keep their sources intact; processes the lab starts are cleaned up.
- Offline adversarial tests, plus native evidence from Prometheus and k6 for collection, target-down and recovery.
- A complete proof on a disposable kind cluster with the Grafana API, run in Ubuntu CI and triggered on the real `master` branch.

Still open, and each needs its own measured scope:

- Run a pinned real revision of the purchasing and connector apps with a real dataset, covering authentication, migrations and webhook outcomes.
- If queue depth matters, add a genuine queue gauge, and settle retry versus unique-delivery semantics before picking alerts.
- Measure representative workloads and resource use before suggesting production sizing or capacity.
- For any production deployment, put backups, persistence, TLS and identity, secrets, alert routing and failure recovery in place.
- Review Grafana visually in a live cluster; today's proof only checks configuration and APIs.

The presence of CI configuration does not prove any of these follow-ups, nor that a remote run succeeded.
