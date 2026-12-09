#!/usr/bin/env bash
# Builds, lints, tests and bundles this piece inside a pinned checkout of the Activepieces monorepo,
# the same way Activepieces builds its own community pieces. The publishable bundle lands in ./dist.
#
#   scripts/build.sh [activepieces-checkout-dir]
#
# AP_REF pins the Activepieces commit (default below). The checkout lives outside this repo (default: a temp dir)
# so Vite does not pick up this repo's tsconfig; a checkout dir that already exists is reused.
set -euo pipefail

AP_REF="${AP_REF:-14ba1f9538083143ca29dac34beae761f5f4de2d}"
here="$(cd "$(dirname "$0")/.." && pwd)"
ap="${1:-${RUNNER_TEMP:-${TMPDIR:-/tmp}}/activepieces-for-piece-mind}"

if [ ! -d "$ap/.git" ]; then
  git init -q "$ap"
  git -C "$ap" remote add origin https://github.com/activepieces/activepieces.git
fi
git -C "$ap" fetch -q --depth 1 --filter=blob:none origin "$AP_REF"
git -C "$ap" checkout -q --force FETCH_HEAD

piece="$ap/packages/pieces/community/mind"
mkdir -p "$piece"
find "$piece" -mindepth 1 -maxdepth 1 ! -name node_modules -exec rm -rf {} +
cp -R "$here/src" "$here/test" "$here/.eslintrc.json" "$here/tsconfig.json" "$here/tsconfig.lib.json" "$here/vitest.config.ts" "$piece/"
node -e '
  const fs = require("fs");
  const src = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
  const manifest = { ...src, name: "@activepieces/piece-mind" };
  delete manifest.private;
  fs.writeFileSync(process.argv[2], JSON.stringify(manifest, null, 2) + "\n");
  const tsPath = process.argv[3];
  const ts = fs.readFileSync(tsPath, "utf8");
  if (!ts.includes("\"@activepieces/piece-mind\"")) {
    fs.writeFileSync(tsPath, ts.replace("\"paths\": {", "\"paths\": {\n      \"@activepieces/piece-mind\": [\"packages/pieces/community/mind/src/index.ts\"],"));
  }
' "$here/package.json" "$piece/package.json" "$ap/tsconfig.base.json"

cd "$ap"
node tools/scripts/install-bun.js >/dev/null
export PATH="$HOME/.bun/bin:$PATH"
bun install
npx turbo run build lint --filter=@activepieces/piece-mind
(cd "$piece" && npx vitest run)

node -e '
  const fs = require("fs");
  const p = process.argv[1];
  const j = JSON.parse(fs.readFileSync(p, "utf8"));
  j.name = "@astramindapp/piece-mind";
  fs.writeFileSync(p, JSON.stringify(j, null, 2) + "\n");
' "$piece/package.json"
(cd "$piece" && bun run build >/dev/null)
npx ts-node -r tsconfig-paths/register --project packages/cli/tsconfig.json \
  -e "require('./packages/cli/src/lib/utils/prepare-piece-utils').preparePieceDistForPublish('$piece').catch((e: unknown) => { console.error(e); process.exit(1) })"

rm -rf "$here/dist"
mkdir -p "$here/dist"
cp -R "$piece/dist/." "$here/dist/"
cp "$here/README.md" "$here/LICENSE" "$here/dist/"
node -e '
  const fs = require("fs");
  const src = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
  const p = process.argv[2];
  const built = JSON.parse(fs.readFileSync(p, "utf8"));
  const out = {
    name: src.name,
    version: src.version,
    description: src.description,
    keywords: src.keywords,
    homepage: src.homepage,
    repository: src.repository,
    bugs: src.bugs,
    author: src.author,
    license: src.license,
    ...built,
    name: src.name,
    version: src.version,
    files: [...new Set([...(built.files || []), "README.md", "LICENSE"])],
  };
  delete out.private;
  const deps = Object.keys(out.dependencies || {});
  if (deps.some((d) => d.startsWith("@activepieces/"))) { console.error("bundle still depends on @activepieces/*"); process.exit(1); }
  fs.writeFileSync(p, JSON.stringify(out, null, 2) + "\n");
' "$here/package.json" "$here/dist/package.json"

node -e '
  const { mind } = require(process.argv[1]);
  const actions = Object.keys(mind.actions());
  const triggers = Object.keys(mind.triggers());
  const want = ["query_memory", "remember", "get_context", "create_todo", "list_projects", "custom_api_call"];
  if (want.some((a) => !actions.includes(a)) || !triggers.includes("new_todo")) { console.error("bundle is missing actions", actions, triggers); process.exit(1); }
  console.log("bundle OK:", mind.displayName, actions.join(", "), "| triggers:", triggers.join(", "));
' "$here/dist"
