# Runbook for local monitoring

Always use the kubeconfig and context of the project explicitly. The commands below act on the local lab, which is
disposable:

```sh
kubectl --kubeconfig .local/kubeconfig --context kind-portfolio-observability -n portfolio get pods
kubectl --kubeconfig .local/kubeconfig --context kind-portfolio-observability -n portfolio get events --sort-by=.lastTimestamp
```

If you picked a different `CLUSTER_NAME` or `KUBECONFIG_PATH`, deliberately substitute both of them. The proof that
runs automatically uses a context of its own, `kind-portfolio-observability-proof`, together with
`.local/kind-proof/kubeconfig`.

## When metrics are missing

1. Check the health response of the API separately from the `up` series of Prometheus. `up=1` means that a scrape
   succeeded; it says nothing about the health of the database or the business.
2. Under Targets in Prometheus, look at the URL of the target, the last scrape and the last error. When DNS, the
   connection or parsing fails, `up=0` results, while a job that has no configuration produces no `up` series at all.
3. Read the metrics endpoint that is local. Against `observability/prometheus/rules.yml`, verify the exact family of
   metrics, its units and its labels. An application that lacks the HTTP histogram cannot provide an HTTP p95.
4. Generate smoke traffic, then wait for at least two scrapes and one evaluation of the recording rules. A counter that
   is idle may show a rate of zero, and a histogram without observations may give a quantile that is undefined.
5. Before you change a query in a dashboard, look at the logs of Prometheus and run `promtool check/test rules`.

```sh
kubectl --kubeconfig .local/kubeconfig --context kind-portfolio-observability -n portfolio logs deployment/prometheus
curl --fail http://127.0.0.1:9090/api/v1/targets
```

After a target goes down, the one-minute window of counters and the five-minute window of histograms can still hold
activity from the past. Look at `up` together with the rate panels, since an old rate is no proof that the system is
healthy now. Before aggregation, `rate` takes care of resets of counters. Quantiles from histograms are estimates made
by interpolation and are not the exact percentiles of latency measured by the k6 client.

## When Grafana shows no data

With forwarding active, run `bash ci/smoke-test.sh`. It checks the UID of the provisioned datasource, the panels of the
dashboard and the datasource proxy of Grafana, so it cannot pass merely because the login page of Grafana is reachable.
`portfolio-prometheus` is the canonical UID, and queries refer to recording rules that have been tested. In synthetic
mode, a panel for the worker that is blank is expected.

Kustomize gives monitoring ConfigMaps a hash of their content when they change, and this makes the monitoring
deployments roll. For the API smoke test, the dashboard resource API of Grafana 13 is used, and in that pinned version
the legacy endpoints for datasources and the proxy, which are documented, are still supported. The dashboard has not
been certified visually by this repository.

## When k6 fails

Look in `.local/load-test/` at `purchasing.log` and `connector.log`, along with their raw JSON points. Keep failures
of transport apart from `request_errors`, because GraphQL errors that come back with HTTP 200, and success receipts
that are malformed, fail the semantic checks even if `http_req_failed` is zero.

In each iteration, smoke sends three public requests to purchasing, or four if `PURCHASING_TOKEN` is supplied, and
four requests to connector. Only origins that are exactly loopback are permitted. After the POST, a real
connector application might deliver webhooks, so use local data and configuration that you can discard. Tokens must
not be put into logs or reports that are shared.

## When a pod fails

```sh
kubectl --kubeconfig .local/kubeconfig --context kind-portfolio-observability -n portfolio describe pod POD_NAME
kubectl --kubeconfig .local/kubeconfig --context kind-portfolio-observability -n portfolio logs deployment/grafana
kubectl --kubeconfig .local/kubeconfig --context kind-portfolio-observability -n portfolio logs statefulset/postgres
```

Look at how images are loaded, failures of readiness or liveness, limits on resources, and initialization of
PostgreSQL. Fixture applications wait until the port of PostgreSQL is open, but they do not use SQL, so success of a
fixture does not validate schemas, migrations or the health of queries. Do not dump Secret objects into artifacts used
for diagnosis. If configuration or secrets of an optional application change, roll those application deployments
explicitly once they have been reviewed.

## Recovery, and boundaries of data

Restarting a local monitoring pod may throw away local state of Prometheus or Grafana. The local PVC of PostgreSQL
survives when a pod restarts, but deleting the cluster removes all the data of the lab. No workflow for backup and
restore is implemented or validated.

Pressing Ctrl+C stops only the forwards that this script started. To delete the named lab, use
`bash scripts/teardown.sh`, which asks you to type the name of the lab. The proof that runs automatically refuses a
cluster that already exists, and it tears down only a cluster that it created successfully. Never put a production
kubeconfig in place of the one for this lab.
