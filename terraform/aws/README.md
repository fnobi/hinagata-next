# terraform/aws

GitHub Actions (`.github/workflows/deploy_aws_s3.yml`) から S3 へキーレスでデプロイするための AWS 側リソース（GitHub OIDC プロバイダ + デプロイ用 IAM ロール）をセットアップします。アクセスキーの発行は不要です。

デプロイ先の S3 バケット自体は既存のものを使用します。ここでは作成しません。

state はローカルファイル（`terraform.tfstate`）で管理します。リポジトリにコミットしないでください。

## 使い方

IAM を操作できる権限で AWS にログインした状態で実行します。

```bash
cd terraform/aws
terraform init
terraform plan -var="github_repository=owner/repo" -var="bucket_name=<バケット名>"
terraform apply -var="github_repository=owner/repo" -var="bucket_name=<バケット名>"
```

- **対象の Environment**：`development` 以外の場合は `-var="github_environment=<Environment名>"` を指定し、ワークフローの `environment` と揃えてください
- **OIDC プロバイダが作成済みの場合**：GitHub の OIDC プロバイダは AWS アカウントに 1 つしか作れません。既にあるアカウントでは `-var="create_oidc_provider=false"` を指定してください

### 環境ごとに apply する場合

state が混ざらないように [workspace](https://developer.hashicorp.com/terraform/language/state/workspaces) を分けてください。同じ state のまま変数だけを変えて apply すると、先に作った環境のロールが書き換えられます。

```bash
terraform workspace new production
terraform apply \
  -var="github_repository=owner/repo" \
  -var="github_environment=production" \
  -var="bucket_name=<本番のバケット名>" \
  -var="role_name=github-actions-s3-deploy-production" \
  -var="create_oidc_provider=false"
```

`create_oidc_provider=false` は、先に apply した環境と同じ AWS アカウントを使う場合の指定です。アカウントを分ける場合は外してください。元の環境に戻るときは `terraform workspace select default` を実行します。

### 2026-07-15 以降に作成したリポジトリの場合

OIDC トークンの `sub` に、オーナーとリポジトリの ID（数値）が含まれます。次のコマンドで ID を調べ、`github_repository_ids` に指定してください。指定しないと、ワークフローが `Not authorized to perform sts:AssumeRoleWithWebIdentity` で失敗します。

```bash
gh api repos/owner/repo --jq '{owner_id: .owner.id, repository_id: .id}'

terraform apply \
  -var="github_repository=owner/repo" \
  -var="bucket_name=<バケット名>" \
  -var='github_repository_ids={owner_id="<オーナーのID>",repository_id="<リポジトリのID>"}'
```

## apply 後に GitHub 側へ設定するもの

出力されるロールの ARN とデプロイ先の情報を、対象リポジトリの Environment（`development` / `production`）の Variables（Settings → Environments → 対象の Environment → Environment variables）に設定します。Environment は先に作成してください。いずれも秘匿情報ではないため Secrets は使いません。

| GitHub Variable | 値                                           |
| --------------- | -------------------------------------------- |
| `AWS_ROLE_ARN`  | output `role_arn`                            |
| `AWS_REGION`    | バケットのリージョン（例：`ap-northeast-1`） |
| `AWS_S3_BUCKET` | デプロイ先のバケット名（`s3://` は付けない） |

```bash
gh variable set AWS_ROLE_ARN --env development --body "$(terraform output -raw role_arn)"
gh variable set AWS_REGION --env development --body "ap-northeast-1"
gh variable set AWS_S3_BUCKET --env development --body "<バケット名>"
```

本番用の値は、workspace を切り替えたうえで `--env production` を指定してください。

ロールは Environment 名だけを確認し、ブランチは確認しません。Environment の「Deployment branches and tags」で、デプロイを許可するブランチを必ず限定してください。

アクセスキー方式から移行する場合は、デプロイの成功を確認した後、Secrets の `ACCESS_KEY` / `SECRET_ACCESS_KEY` と、AWS 側のアクセスキーを削除してください。

## 作成されるリソース

- GitHub Actions 用の OIDC プロバイダ（`create_oidc_provider=false` の場合は既存のものを参照）
- デプロイ用 IAM ロール（引き受けられるのは、対象リポジトリの対象 Environment で動くジョブのみ）
- 上記ロールの権限（対象バケットへの `s3:ListBucket`, `s3:PutObject`, `s3:DeleteObject` のみ）

オブジェクトに ACL を付ける場合や、バケットを SSE-KMS で暗号化している場合は、権限の追加が必要です。
