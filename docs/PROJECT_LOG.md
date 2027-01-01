# Project log

One entry per action: what was done, why, and the result. This is the raw material for the final documentation.

## 2027-01-01 - M0 Setup

| Action | Result |
|---|---|
| Checked the host | Ubuntu 24.04, 4 CPUs, 15 GiB RAM, 75 GB free. Present: git, Docker CLI, kubectl, kind, minikube, helm, Node 24. No Docker Engine running |
| Investigated Docker Desktop | Its service failed with `oom-kill`: the machine ran out of memory |
| Reviewed the upstream application | See [assessment](01-application-assessment.md) |
| Built a code graph with graphify | Saved in `docs/evidence/graph-upstream/` |
| Ran `npm audit` | API 24 findings, client 93 |
| Checked current tool status | Noted the Trivy compromise, Kyverno 1.20 changes and ingress-nginx retirement in [PLAN](PLAN.md) |
| Installed tools to `~/.local/bin`, checking published checksums | gh 2.108.0, Trivy 0.77.0, gitleaks 8.30.1, cosign 3.1.7, Vault 2.2.3; Semgrep 1.190.0 through `uv` |
| Wrote `scripts/setup-host.sh` | Syntax checked; not run yet |
| Wrote the plan | [PLAN](PLAN.md) |

## 2027-01-01 - M1 Application

| Action | Result |
|---|---|
| Checked for unused Docker processes to stop | None running. `containerd` left in place because Docker Engine needs it |
| Brought upstream into the project folder on branch `dev` (remote `upstream`), keeping history | Changes are not committed yet |
| Removed `api/.env`, `api/node_modules`, `.DS_Store` | Done |
| Rewrote the API: secrets from `NAME_FILE` or environment, health and readiness endpoints, validation, roles, rate limit, admin seed script | Express 5, Mongoose 9 |
| Added API tests with an in-memory MongoDB | 8 of 8 pass |
| Moved the client to Vite, relative `/api` paths, removed admin checkbox, dead files and console logging | Build succeeds |
| Ran `npm audit` | API 0, client 0 |
| End-to-end check: seeded admin, API, built client with proxy | Admin login 200; registration with `isAdmin` gives a normal user; that user gets 403 on create; admin creates a post |
| Ran gitleaks | 2 findings in history (`api/.env`, upstream); none in current files |
| Refreshed the graphify code graph | 182 nodes, 359 edges; 4 JSX files only partly parsed |

Not checked: the pages have not been clicked through in a browser.

## 2027-01-01 - Publish M1

| Action | Result |
|---|---|
| Set this repository's git email to the GitHub no-reply address | Personal email stays out of public history |
| Kept `docs/reference/original-guide.md` out of git | Personal working notes |
| Scanned the files to be published with gitleaks, then committed | `28e1f51`, no leaks |
| Forked upstream and pushed `dev` | https://github.com/Kenechukwu-Okeke/mern-blog (`master` is the untouched original) |

## 2027-01-01 - M2 Containers

| Action | Result |
|---|---|
| Wrote multi-stage Dockerfiles with base images pinned by digest | API on distroless Node 24; web on Alpine 3.24 with Nginx |
| Wrote `compose.yaml` with MongoDB, file-based secrets, read-only roots, dropped capabilities, memory limits | All three services healthy |
| Added `scripts/gen-dev-secrets.sh` | Random local secrets in ignored `secrets/` |
| Tested through Nginx | Page and deep link 200, API without token 401, admin creates a post 201 |
| First Trivy scan of `nginxinc/nginx-unprivileged:stable-alpine-slim` build | 4 critical, 18 high ([report](evidence/trivy/web-before-patching.txt)) |
| Added `apk upgrade` | 4 critical, 2 high remained, all in Nginx from nginx.org's repository |
| Rebuilt on plain Alpine with its Nginx 1.30.9 package | 0 findings ([report](evidence/trivy/web-after-patching.txt)) |
| Scanned the API image | 1 high (`libc6`, no fix released), 32 medium, 13 low, no secrets ([report](evidence/trivy/api.txt)) |
| Scanned Dockerfiles with `trivy config` | One low finding each: no `HEALTHCHECK`. Health checks are defined in Compose and later in Kubernetes |

Decision for M3: the image gate fails on High and Critical findings that have a fix available; unfixed ones are reported.

## 2027-01-01 - Publish M2

| Action | Result |
|---|---|
| Owner approved committing and pushing to `dev` after each milestone | Standing approval |
| Committed and pushed the container work; made `dev` the default branch | Visitors now see the hardened code first |

## 2027-01-01 - M3 CI and security gates (local tuning)

| Action | Result |
|---|---|
| Added Semgrep with registry rulesets and three rules for this app's flaws (`security/semgrep/rules.yml`) | Current code: 0 findings. Upstream: blocked ([output](evidence/gates/semgrep-upstream.txt)) |
| Added ZAP baseline and authenticated API scan (`scripts/ci/zap.sh`) | First run failed on two Medium CSP findings |
| Removed `unsafe-inline`, added isolation and permissions headers | Fixed one; the image wildcard is an accepted risk until 2027-04-01 (`security/zap/accepted.json`). Gate passes ([baseline](evidence/gates/zap-baseline.html), [API](evidence/gates/zap-api.html)) |
| Noted that the active scan writes data | It created 825 posts in the test database; run it only against a throwaway stack |
| Ran the dependency gate on upstream lockfiles | Blocked: 16 critical, 185 high ([output](evidence/gates/trivy-deps-upstream.txt)) |
| Recorded the two upstream secrets in `.gitleaksignore` | New secrets still fail the scan |
| Wrote `.github/workflows/pipeline.yml` | Actions pinned to commit SHAs; scanners installed by checksum; images signed only after all gates pass |

## 2027-01-01 - M3 first pipeline run

| Action | Result |
|---|---|
| Pushed and watched [run 53151150815](https://github.com/Kenechukwu-Okeke/mern-blog/actions/runs/53151150815) | All 7 jobs passed; both images pushed to GHCR and signed |
| Saved the run's reports | `docs/evidence/ci-run-1/` |
| Added signature and SBOM verification to the publish job | Confirmed in the following run |

Still to do for M7: show a pull request being blocked by a gate in GitHub itself. So far the failing cases were run locally.

## 2027-01-01 - Pause (laptop battery)

| Action | Result |
|---|---|
| Second pipeline run ([53151755280](https://github.com/Kenechukwu-Okeke/mern-blog/actions/runs/53151755280)) | All 7 jobs passed; both image signatures and SBOM attestations verified |
| Stopped the local Compose stack | Data kept. The test database holds the posts created by the ZAP scan; `docker compose down -v` clears it |

### Where to resume

M0 to M3 are done. Next is M4 (Vault).

1. Get approval for a self-hosted GitHub runner on this laptop, used only by the deploy job on `dev` with manual approval. This is the one open decision from [PLAN](PLAN.md).
2. M4 Vault, M5 Kubernetes (kind), M6 Kyverno with signature verification, M7 demonstrations and final documentation.
3. Before M5, close Chrome to free memory.
