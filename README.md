# CI/CD Pipeline to AWS

Automated build → test → deploy pipeline for a sample app, using GitHub
Actions and AWS CodeDeploy, with automatic rollback if a deployment fails
its health check.

[![Build, Test, Deploy to AWS](https://github.com/ananyasaras/CI-CD-pipeline-aws/actions/workflows/deploy.yml/badge.svg)](https://github.com/ananyasaras/CI-CD-pipeline-aws/actions/workflows/deploy.yml)

## Pipeline flow

```mermaid
flowchart TD
    PUSH([push to main]) --> TEST[Test job<br/>pytest + syntax check]
    TEST -->|tests fail| STOP([Stop: nothing reaches AWS])
    TEST -->|tests pass| OIDC[Assume IAM role via OIDC<br/>no stored access keys]
    OIDC --> PKG[Package app + appspec + scripts]
    PKG --> S3[(Upload to S3)]
    S3 --> CD[CodeDeploy deployment<br/>one instance at a time]
    CD --> HC{ValidateService<br/>health check}
    HC -->|passes| OK([Deployment successful])
    HC -->|fails| RB([Automatic rollback<br/>to last good revision])
```

## What makes this a real pipeline, not just "run a script on push"

- **Tests gate deployment.** The `deploy` job has `needs: test`, so a
  failing test suite never reaches AWS.
- **No long-lived AWS credentials in GitHub.** Auth is via OIDC
  (`aws-actions/configure-aws-credentials` assumes an IAM role scoped to
  this repo) instead of static access keys stored as secrets.
- **Rollback is automatic, not a manual "oh no" step.** The CodeDeploy
  deployment group is configured with
  `auto_rollback_configuration enabled=true` for both deployment failures
  and CloudWatch alarm triggers. If `scripts/health_check.sh` can't reach
  `/health` after the new revision starts, CodeDeploy reverts the fleet to
  the last successful revision — the workflow just surfaces that status.
- **One-at-a-time deployment** (`CodeDeployDefault.OneAtATime`) means a bad
  deploy is caught on the first instance before it reaches the rest of the
  fleet.
- **Deploys onto real infrastructure.** The deployment group targets the
  Auto Scaling Group from the [`terraform-aws-infra`](https://github.com/ananyasaras/terraform-aws)
  project, so this pipeline is deploying into infra that's also
  version-controlled — the two projects compose into a full
  provision → deploy lifecycle even though they're kept separate.

## Repo layout

```
.github/workflows/deploy.yml   # the pipeline itself
app/app.py                      # sample Flask app being deployed
app/requirements.txt
tests/test_app.py                # pytest suite that gates deployment
appspec.yml                       # CodeDeploy lifecycle hook mapping
scripts/                           # BeforeInstall / Start / Stop / ValidateService hooks
docs/aws-setup.md                   # one-time AWS-side setup (S3 bucket, IAM role, CodeDeploy app)
```

## Setup

1. Provision the underlying infra (see `../terraform-aws-infra`), or point
   `--auto-scaling-groups` at your own ASG.
2. Follow `docs/aws-setup.md` to create the S3 bucket, IAM OIDC role, and
   CodeDeploy application/deployment group (one-time).
3. Add `AWS_DEPLOY_ROLE_ARN` as a GitHub Actions repository secret.
4. Push to `main` — the pipeline runs automatically. You can also trigger
   it manually from the Actions tab (`workflow_dispatch`).

## Testing locally before pushing

```bash
pip install -r app/requirements.txt pytest
pytest tests/ -v
python app/app.py   # runs on :8080, hit /health to check
```
