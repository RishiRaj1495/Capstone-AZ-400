# AZ-400 Capstone — Full DevOps Lifecycle Showcase with Security and Observability Gates

**Team:** TEAM 7
**Program:** VIT Internship — Ethnus | Microsoft Certified: DevOps Engineer Expert (AZ-400) | May 2026 Batch
**Project:** P20 — Capstone: Full DevOps Lifecycle Showcase with Security and Observability Gates

Single coherent system demonstrating all five AZ-400 exam domains end-to-end.

| Domain | How it's demonstrated |
|---|---|
| Processes & Communications | GitHub Projects board (Epic → Feature → Task), linked issues |
| Source Control | GitHub repo, trunk-based development, branch protection, required PR review |
| Build & Release Pipelines | GitHub Actions: build/lint → deploy to staging slot → manual approval → blue-green swap to production |
| Security & Compliance | Secret-scanning gate (gitleaks) blocks merges; Key Vault holds the app's secret; Dependabot for dependency/SCA scanning |
| Instrumentation | Application Insights (page views + custom business event); Azure Monitor alert on failed requests |

## Repo layout
```
app/                     the demo static site
.github/workflows/       CI/CD pipeline (ci-cd.yml)
.github/dependabot.yml   dependency scanning config
docs/RUNBOOK.md          step-by-step Azure Portal + GitHub setup
scripts/dora-metrics.sh  pulls real DORA metrics from Actions history
```

## Quick start
See [docs/RUNBOOK.md](docs/RUNBOOK.md) for the full setup (Azure resources, secrets,
environments, and how to trigger the required failure demos).

## Architecture
1. Developer pushes a feature branch → opens PR against `main`.
2. `build-test-scan` job lints the HTML and runs a gitleaks secret scan — this is the
   security gate; a finding blocks the PR from merging.
3. On merge to `main`, `deploy-staging` deploys to the App Service **staging** slot,
   injects the Application Insights connection string (from a GitHub secret sourced
   from Key Vault) at deploy time, and runs a smoke test against the staging URL.
4. `approve-production` pauses the pipeline until a human approves the GitHub
   `production` environment — the mandatory approval gate.
5. `swap-to-production` performs an Azure App Service **slot swap**, which is a
   blue-green deployment: the previously-warmed staging slot instantly becomes
   production with zero downtime, and the old production build becomes the new
   staging slot (instant rollback target).
6. Application Insights captures live telemetry from the deployed app; an Azure
   Monitor alert rule watches for failed requests.

## Team

**TEAM 7 — VIT Bhopal**

| Name | Registration No. |
|---|---|
| Yashvardhan Jain | 24BSA10128 |
| Raksham Sharma | 24BSA10217 |
| Neelmegh Patil | 24BCE10207 |
| Rishi Raj | 24BCE10149 |

