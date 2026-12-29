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

GitHub Actions のワークフローは、デプロイ処理と、ブランチに紐づいた呼び出し元に分かれています。

| デプロイ先       | デプロイ処理          | 呼び出し元のサンプル  | 必要な設定                                         |
| ---------------- | --------------------- | --------------------- | -------------------------------------------------- |
| Firebase Hosting | `deploy_firebase.yml` | `sample_firebase.yml` | [terraform/README.md](terraform/README.md)         |
| S3               | `deploy_s3.yml`       | `sample_s3.yml`       | [terraform/aws/README.md](terraform/aws/README.md) |

デプロイするブランチを変える場合は、`sample_*.yml` をコピーして `on.push.branches` を書き換えてください。プロジェクト依存の値はワークフローに直接書かず、リポジトリの Variables（Settings → Secrets and variables → Actions → Variables）に設定します。

次の Variables は、どちらのデプロイ先でも使います（任意）。

| GitHub Variable           | 値                                                       |
| ------------------------- | -------------------------------------------------------- |
| `NEXT_PUBLIC_SITE_ORIGIN` | 公開先のオリジン（未設定の場合は `https://example.com`） |
| `NEXT_PUBLIC_BASE_PATH`   | サブディレクトリに配置する場合のパス（例：`/myapp`）     |

Firebase Hosting の場合、アクセス制限は付かないため、URL を知っていれば誰でも閲覧できます。制限が必要な場合は、別のホスティング環境を使ってください。

### Lint / Test

```bash
pnpm lint
pnpm test
```
