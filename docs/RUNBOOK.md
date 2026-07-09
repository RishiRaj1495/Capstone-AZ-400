# Capstone Runbook — Azure Portal + GitHub Setup

Do these in order. Total time: ~2-3 hours if nothing goes wrong.

## 1. GitHub repo + Boards (15 min)
1. Create a new repo, e.g. `az400-capstone-showcase`. Push the contents of this folder.
2. Go to **Projects** tab → **New project** → Board template.
3. Create issues: 1 Epic ("Capstone: Full DevOps Lifecycle Showcase"), 2-3 Features
   (e.g. "Pipeline with security gate", "Blue-green deployment", "Observability dashboard"),
   and 4-6 Tasks under them. Add them to the board, move a few across columns
   (Todo → In Progress → Done) so the board shows real history.
4. **Settings → Branches → Add branch protection rule** on `main`:
   - Require a pull request before merging, require 1 approval
   - Require status checks to pass (select `build-test-scan` once it has run once)
5. Work in a short-lived feature branch → open a PR → merge. This is your trunk-based
   branching evidence.

## 2. Azure resources (45-60 min)
All in [portal.azure.com](https://portal.azure.com) under your **Azure for Students** subscription.

### 2a. Resource Group
- Create one, e.g. `rg-az400-capstone`, in a region near you (e.g. Central India).

### 2b. App Service (with 2 deployment slots — Basic tier or above required for slots)
- Create **App Service** → Runtime stack: Node 20 LTS (or Python) — we only serve static
  HTML but the runtime just needs to start a web server; a Node runtime works fine.
- Pricing tier: **B1 Basic** (Free tier does NOT support deployment slots — use your
  student credit, B1 is a few dollars/day, delete it after submission).
- After creation → **Deployment slots** → **Add slot** → name it `staging`, clone
  settings from production.
- In **Configuration → General settings** for both prod and staging, set
  **Startup Command** to serve the static file, e.g.:
  `npx serve app -l 8080` (or use a simple `web.config`/`Procfile` — see note below).

> Simplest alternative: instead of App Service Node runtime, use **App Service (Linux,
> PHP or Node)** with the site content directly containing `index.html` and add a
> `package.json` with `"scripts": {"start": "npx serve -l 8080"}` — App Service will run
> `npm start` automatically. This is already compatible with the `app/` folder if you
> copy `package.json`'s start script in (add `"serve"` package).

### 2c. Get publish profiles (for GitHub Actions secrets)
- On the **production** slot: **Overview → Get publish profile** (downloads a `.xml`) →
  copy its contents into GitHub secret `AZURE_PROD_PUBLISH_PROFILE` (optional, only
  needed if you deploy directly to prod anywhere).
- On the **staging** slot: same → GitHub secret `AZURE_STAGING_PUBLISH_PROFILE`.

### 2d. Service principal for the slot-swap step
```bash
az ad sp create-for-rbac --name "az400-capstone-sp" \
  --role contributor \
  --scopes /subscriptions/<sub-id>/resourceGroups/rg-az400-capstone \
  --sdk-auth
```
Copy the full JSON output into GitHub secret `AZURE_CREDENTIALS`.

### 2e. Azure Key Vault
- Create a Key Vault, e.g. `kv-az400-capstone`.
- Add a secret named `demo-connection-string` with any dummy value — this represents
  "the secret the app needs" and proves you moved it out of plain pipeline variables.
- Grant your service principal **Key Vault Secrets User** role (Access control (IAM)).
- In the pipeline, either (a) pull it at runtime with the `azure/CLI` action using
  `az keyvault secret show`, or (b) simplest for a demo: store the same value as a
  GitHub Actions secret and note in your slides that in the full org setup, GitHub
  Actions would call Key Vault via OIDC federated credential at pipeline run time —
  either is acceptable, just don't hardcode it in a file.

### 2f. Application Insights
- Create an **Application Insights** resource, e.g. `appi-az400-capstone`.
- Copy its **Connection String** → GitHub secret `APPINSIGHTS_CONNECTION_STRING`.
- After your first deployment and a few page visits, go to **Application Insights →
  Live Metrics** / **Logs** and confirm `checkout_completed_demo` custom events and
  page views are arriving.
- **Alerts → New alert rule**: condition = Failed requests (or Availability), threshold
  e.g. > 0 failed requests over 5 minutes, action group = email yourself. This is your
  monitoring alert artifact for the slides.

## 3. GitHub Actions secrets (5 min)
**Settings → Secrets and variables → Actions**, add:
- `AZURE_STAGING_PUBLISH_PROFILE`
- `AZURE_CREDENTIALS`
- `APPINSIGHTS_CONNECTION_STRING`

Also **Settings → Environments**: create `staging` and `production` environments.
On `production`, tick **Required reviewers** and add yourself (or a teammate). This is
what makes the pipeline pause for manual approval before the slot swap.

## 4. Run it end-to-end (20 min)
1. Push a change on a feature branch → open PR → watch `build-test-scan` run (lint +
   gitleaks) → merge.
2. Watch `deploy-staging` deploy to the staging slot → smoke test passes.
3. Go to the **Actions** run → you'll see it paused waiting on the `production`
   environment → click **Review deployments → Approve**.
4. Watch `swap-to-production` run the slot swap → verify `https://<app>.azurewebsites.net`
   shows "PRODUCTION" badge and the new build id.

## 5. Deliberately trigger failures (for your "additional points" slides)
- **Security gate failure**: commit a fake secret (e.g. `AWS_SECRET_ACCESS_KEY=AKIA...`
  dummy value) on a branch, open a PR, show gitleaks blocking the check red.
- **Smoke test failure**: temporarily break `index.html` (typo the health content),
  push to main, show `deploy-staging` failing the smoke test before it ever reaches
  the approval gate — proving broken code can't reach production.
- **Rollback demo**: after a successful swap, run the same `az webapp deployment slot
  swap` command again — swapping prod and staging back is your instant rollback,
  screenshot the before/after.

## 6. DORA metrics table (15 min)
Run `scripts/dora-metrics.sh` (needs `gh` CLI authenticated) after you have ~5-10
pipeline runs. It prints deployment frequency, lead time (commit → deploy timestamp),
and change failure rate from your real Actions history. Paste the output into your
slide as a small table.

## 7. Cleanup (after recording the demo)
Delete the resource group `rg-az400-capstone` to stop consuming your student credit.
