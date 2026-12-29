# hinagata-next

## 使用言語 / フレームワーク / ライブラリ

- Framework: [Next.js](https://nextjs.org/) (Pages Router)
- View: [React](https://react.dev/) 19
- State Management: [Zustand](https://zustand-demo.pmnd.rs/)
- AltJS: [TypeScript](https://www.typescriptlang.org/) 6
- CSS-in-JS: [emotion](https://emotion.sh/)
- Linter: [ESLint](https://eslint.org/) 9 (flat config)
- Formatter: [Prettier](https://prettier.io/)
- Test: [Jest](https://jestjs.io/) + [Testing Library](https://testing-library.com/)
- Package Manager: [pnpm](https://pnpm.io/) (workspace)

## 構成

モノレポ構成。`packages/` 以下に以下のパッケージが存在します。

- `packages/web` — Next.js アプリ本体
- `packages/core` — 共有型・純粋ユーティリティ
- `packages/functions` — Firebase Functions（標準ではデプロイ対象外）

## 開発手順

依存パッケージをインストール。

```bash
pnpm install
```

### 開発サーバー起動

```bash
pnpm dev
```

ポートを指定する場合:

```bash
pnpm dev -- -p 3001
```

### ビルド（静的 export）

```bash
pnpm build
```

`dist/` 以下に静的ファイル一式が生成されます。  
`NEXT_PUBLIC_BASE_PATH` を指定することで、サブディレクトリ配置に対応できます。

```bash
NEXT_PUBLIC_BASE_PATH=/myapp pnpm build
# → dist/myapp/ 以下に出力
```

### デプロイ

静的ファイルを GitHub Actions でデプロイします。

| デプロイ先       | ワークフロー                            | 必要な設定                                         |
| ---------------- | --------------------------------------- | -------------------------------------------------- |
| Firebase Hosting | `.github/workflows/deploy_firebase.yml` | [terraform/README.md](terraform/README.md)         |
| S3               | `.github/workflows/deploy_aws_s3.yml`   | [terraform/aws/README.md](terraform/aws/README.md) |

どちらも、共通の準備（Node.js / pnpm のセットアップと依存パッケージのインストール）を `.github/actions/setup` で行い、`pnpm build` で生成した `packages/web/dist` をデプロイします。`firebase deploy` はビルドを実行しないため、手元から Hosting にデプロイする場合は先に `pnpm build` を実行してください。

開発用と本番用のように、向き先だけが違うデプロイは、ワークフローを分けずに GitHub の [Environments](https://docs.github.com/ja/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments) で切り替えます。

| ブランチ  | Environment   |
| --------- | ------------- |
| `develop` | `development` |
| `main`    | `production`  |

どちらのワークフローも同じブランチで動くため、使わないデプロイ先のワークフローは削除してください。ブランチを変える場合は、ワークフローの `on.push.branches` と `environment` を書き換えてください。

プロジェクト依存の値はワークフローに直接書かず、各 Environment の Variables（Settings → Environments → 対象の Environment → Environment variables）に設定します。同じ名前の値がリポジトリの Variables にもある場合は、Environment の値が優先されます。Environment 側の設定漏れに気づけるよう、環境ごとに違う値はリポジトリの Variables には置かないでください。

使わない Environment は設定不要です。各 Environment の「Deployment branches and tags」で、デプロイを許可するブランチを上の表のブランチに限定してください。限定しないと、他のブランチのワークフローからもその Environment を使えます。

プライベートリポジトリで Environments を使うには、GitHub の有料プランが必要です。

次の Variables は、どちらのデプロイ先でも使います（任意）。

| GitHub Variable           | 値                                                       |
| ------------------------- | -------------------------------------------------------- |
| `NEXT_PUBLIC_SITE_ORIGIN` | 公開先のオリジン（未設定の場合は `https://example.com`） |
| `NEXT_PUBLIC_BASE_PATH`   | サブディレクトリに配置する場合のパス（例：`/myapp`）     |

Firebase Hosting の場合、アクセス制限は付かないため、URL を知っていれば誰でも閲覧できます。制限が必要な場合は、別のホスティング環境を使ってください。

### Lint / 型チェック / Test

```bash
pnpm lint
pnpm typecheck
pnpm test
```

プルリクエストでは、`.github/workflows/check.yml` が Lint・型チェック・テスト・ビルドを実行します。

`pnpm lint` は確認だけを行います。自動修正する場合は、対象のパッケージで `--fix` を付けて実行してください。

```bash
pnpm --filter @hinagata-next/web lint --fix
```
