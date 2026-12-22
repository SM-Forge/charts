# charts

`app`: the one Helm chart every SM-Forge service deploys with (runbook 10 in
[`platform`](https://github.com/SM-Forge/platform)). Published as
`oci://ghcr.io/sm-forge/charts/app`; ArgoCD's `services` ApplicationSet uses it with
`values/common.yaml` + `values/<env>.yaml` from `<service>-cd`.

- The values contract is `charts/app/values.yaml`. `global.*` is injected by ArgoCD.
- Rendering **fails** without `image.digest` (sha256), without `resources.limits.memory`,
  or when `global.env` is not `staging`/`prod`.
- Release: bump `version` in `Chart.yaml`, merge, tag `app-vX.Y.Z`; then update
  `components.appChart.chartVersion` in the cluster profiles and `chartVersion` in service files.
