# One-time AWS setup (do this before the pipeline can deploy)

These are the AWS-side resources the GitHub Actions workflow assumes
already exist. They're one-time setup, not part of "every deploy," so
they're left as CLI commands here rather than folded into the app repo.
(In a larger org you'd put these in the Terraform project instead —
see `../terraform-aws-infra`.)

## 1. S3 bucket for build artifacts

```bash
aws s3 mb s3://cloud-portfolio-deployments --region ap-south-1
```

## 2. IAM role for GitHub Actions (OIDC — no long-lived AWS keys)

```bash
# Trust policy allows GitHub's OIDC provider to assume this role
# for this specific repo only.
aws iam create-role \
  --role-name github-actions-deploy \
  --assume-role-policy-document file://trust-policy.json

aws iam attach-role-policy \
  --role-name github-actions-deploy \
  --policy-arn arn:aws:iam::aws:policy/AWSCodeDeployFullAccess

# Plus an inline policy scoped to just the one deployment bucket:
# s3:PutObject / s3:GetObject on arn:aws:s3:::cloud-portfolio-deployments/*
```

Store the resulting role ARN as a GitHub Actions secret: `AWS_DEPLOY_ROLE_ARN`.

## 3. CodeDeploy application + deployment group with auto-rollback

```bash
aws deploy create-application \
  --application-name cloud-portfolio-app \
  --compute-platform Server

aws deploy create-deployment-group \
  --application-name cloud-portfolio-app \
  --deployment-group-name cloud-portfolio-dg \
  --service-role-arn <codedeploy-service-role-arn> \
  --auto-scaling-groups cloud-portfolio-asg \
  --deployment-config-name CodeDeployDefault.OneAtATime \
  --auto-rollback-configuration enabled=true,events=DEPLOYMENT_FAILURE,DEPLOYMENT_STOP_ON_ALARM \
  --alarm-configuration enabled=true,alarms='[{name=cloud-portfolio-redirect-errors}]'
```

The `--auto-rollback-configuration` flag is what gives you real rollback:
if the `ValidateService` hook (`scripts/health_check.sh`) exits non-zero on
any instance, or a CloudWatch alarm tied to the deployment group fires,
CodeDeploy automatically redeploys the last successful revision — no
manual intervention.

`--auto-scaling-groups cloud-portfolio-asg` ties this deployment group to
the Auto Scaling Group provisioned by the Terraform project, so new
instances the ASG launches automatically get the latest deployed revision
too.
