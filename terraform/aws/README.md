# terraform/aws

GitHub Actions (`.github/workflows/deploy_s3.yml`) から S3 へキーレスでデプロイするための AWS 側リソース（GitHub OIDC プロバイダ + デプロイ用 IAM ロール）をセットアップします。アクセスキーの発行は不要です。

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

- **デプロイするブランチ**：`sample` 以外の場合は `-var="github_branch=<ブランチ名>"` を指定し、呼び出し元のワークフロー（`sample_s3.yml`）の `on.push.branches` と揃えてください
- **OIDC プロバイダが作成済みの場合**：GitHub の OIDC プロバイダは AWS アカウントに 1 つしか作れません。既にあるアカウントでは `-var="create_oidc_provider=false"` を指定してください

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

出力されるロールの ARN とデプロイ先の情報を、対象リポジトリの Variables（Settings → Secrets and variables → Actions → Variables）に設定します。いずれも秘匿情報ではないため Secrets は使いません。

| GitHub Variable | 値                                           |
| --------------- | -------------------------------------------- |
| `AWS_ROLE_ARN`  | output `role_arn`                            |
| `AWS_REGION`    | バケットのリージョン（例：`ap-northeast-1`） |
| `AWS_S3_BUCKET` | デプロイ先のバケット名（`s3://` は付けない） |

```bash
gh variable set AWS_ROLE_ARN --body "$(terraform output -raw role_arn)"
gh variable set AWS_REGION --body "ap-northeast-1"
gh variable set AWS_S3_BUCKET --body "<バケット名>"
```

アクセスキー方式から移行する場合は、デプロイの成功を確認した後、Secrets の `ACCESS_KEY` / `SECRET_ACCESS_KEY` と、AWS 側のアクセスキーを削除してください。

## 作成されるリソース

- GitHub Actions 用の OIDC プロバイダ（`create_oidc_provider=false` の場合は既存のものを参照）
- デプロイ用 IAM ロール（引き受けられるのは、対象リポジトリの対象ブランチで動くワークフローのみ）
- 上記ロールの権限（対象バケットへの `s3:ListBucket`, `s3:PutObject`, `s3:DeleteObject` のみ）

オブジェクトに ACL を付ける場合や、バケットを SSE-KMS で暗号化している場合は、権限の追加が必要です。
