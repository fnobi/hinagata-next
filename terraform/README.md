# terraform

このディレクトリは Firebase（GCP）向けです。S3 へデプロイする場合（`.github/workflows/sample_s3.yml`）は [aws/README.md](aws/README.md) を参照してください。

GitHub Actions (`.github/workflows/sample_firebase.yml`) から Firebase Hosting へデプロイするための GCP 側リソース（Workload Identity Federation + デプロイ用サービスアカウント）をセットアップします。

前提として、対象の Firebase プロジェクト自体（GCP プロジェクト作成 & Firebase 有効化）は既存のものを使用します。ここでは作成しません。

state はローカルファイル（`terraform.tfstate`）で管理します。リポジトリにコミットしないでください。

## 使い方

`project_id` のデフォルトは dev 環境の Firebase プロジェクト（`hinagata-next-dev`）になっているため、通常は変数指定なしで実行できます。

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

別プロジェクト（本番など）向けに実行する場合は `-var="project_id=<プロジェクトID>"` を指定してください。対象リポジトリが `fnobi/hinagata-next` 以外の場合は `-var="github_repository=owner/repo"` も指定してください。

## apply 後に GitHub 側へ設定するもの

`terraform apply` 完了後に出力される値を、対象リポジトリの Variables（Settings → Secrets and variables → Actions → Variables）に設定します。いずれも秘匿情報ではないため Secrets は使いません。

| GitHub Variable                  | 値                                  |
| -------------------------------- | ----------------------------------- |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | output `workload_identity_provider` |
| `GCP_SERVICE_ACCOUNT`            | output `service_account_email`      |

```bash
terraform output -raw workload_identity_provider
terraform output -raw service_account_email
```

[GitHub CLI](https://cli.github.com/)（`gh`）を使う場合は、`terraform` ディレクトリで以下を実行すると output の値をそのまま Variables に設定できます（`gh auth login` 済みで、対象リポジトリへの admin 権限が必要です）。

```bash
gh variable set GCP_WORKLOAD_IDENTITY_PROVIDER --body "$(terraform output -raw workload_identity_provider)"
gh variable set GCP_SERVICE_ACCOUNT --body "$(terraform output -raw service_account_email)"

# 設定内容の確認
gh variable list
```

### Firebase プロジェクトの値

アプリのビルドとデプロイ先の指定に使う値も Variables に設定します。値は Firebase コンソールの「プロジェクトの設定」→「マイアプリ」にある `firebaseConfig` で確認できます。

| GitHub Variable                            | `firebaseConfig` の項目 |
| ------------------------------------------ | ----------------------- |
| `NEXT_PUBLIC_FIREBASE_API_KEY`             | `apiKey`                |
| `NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN`         | `authDomain`            |
| `NEXT_PUBLIC_FIREBASE_DATABASE_URL`        | `databaseURL`           |
| `NEXT_PUBLIC_FIREBASE_PROJECT_ID`          | `projectId`             |
| `NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET`      | `storageBucket`         |
| `NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID` | `messagingSenderId`     |
| `NEXT_PUBLIC_FIREBASE_APP_ID`              | `appId`                 |

`packages/web/.env.local` に対象プロジェクトの値を記入済みの場合は、リポジトリのルートで以下を実行するとまとめて設定できます。ファイル内のすべての値が Variables に登録されるため、秘匿情報が含まれていないことを確認してから実行してください。

```bash
gh variable set --env-file packages/web/.env.local
```

## 作成されるリソース

- Workload Identity Pool / Provider（GitHub Actions OIDC、`assertion.repository` を対象リポジトリに限定）
- デプロイ用サービスアカウント（`roles/firebasehosting.admin` を付与）
- 上記サービスアカウントに対する、対象リポジトリからの Workload Identity 経由の権限借用（`roles/iam.workloadIdentityUser`）
- 必要な API の有効化（IAM, IAM Credentials, STS, Firebase Hosting, Cloud Resource Manager）

## Cloud Functions もデプロイする場合

標準構成では Hosting だけをデプロイします。`packages/functions` も GitHub Actions からデプロイする場合は、次の変更を加えてください。

- Firebase プロジェクトを Blaze（従量課金）プランに切り替える（2nd gen Cloud Functions に必要）
- `main.tf` の `google_project_service.required` に次の API を追加する
  - `cloudbilling`, `cloudfunctions`, `run`, `cloudbuild`, `artifactregistry`, `eventarc`（いずれも `.googleapis.com`）
- `main.tf` の `google_project_iam_member.github_actions_roles` に次のロールを追加する
  - `roles/cloudfunctions.admin`, `roles/run.admin`, `roles/iam.serviceAccountUser`, `roles/artifactregistry.writer`
- `sample_firebase.yml` のデプロイ対象を `--only hosting,functions` にする

関数で `defineSecret` を使う場合は、`secretmanager.googleapis.com` と `roles/secretmanager.secretAccessor` も必要です。
