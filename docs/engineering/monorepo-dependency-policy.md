# Monorepo dependency policy

Use pnpm Workspaces for Node.js and TypeScript. The workspace will have one root manifest, one `pnpm-workspace.yaml`, one `pnpm-lock.yaml`, and one root dependency installation. Run installs from the root for all JS and TS apps and shared packages. Use the workspace protocol for internal dependencies and place truly shared tooling at the root. Any isolated dependency install requires an approved exception.

For pnpm 12, use `nodeLinker: hoisted` in `pnpm-workspace.yaml`. Verify the actual dependency layout with `pnpm ls -r` and filesystem inspection when the workspace is implemented. [pnpm workspace documentation](https://pnpm.io/workspaces) · [pnpm settings](https://pnpm.io/settings#nodelinker).

Flutter and Dart use Pub, the Pub cache, `pubspec.yaml`, and `pubspec.lock`. Their dependencies belong to Dart packages.
