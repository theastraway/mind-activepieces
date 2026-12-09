# @astramindapp/piece-mind

[![CI](https://github.com/theastraway/mind-activepieces/actions/workflows/ci.yml/badge.svg)](https://github.com/theastraway/mind-activepieces/actions/workflows/ci.yml)
[![npm](https://img.shields.io/npm/v/@astramindapp/piece-mind)](https://www.npmjs.com/package/@astramindapp/piece-mind)

[MIND](https://m-i-n-d.ai) piece for [Activepieces](https://www.activepieces.com).

MIND is a persistent memory and knowledge graph for AI agents: people, projects, decisions, to-dos and past outcomes that carry over between sessions, tools and agents. This piece lets an Activepieces flow, or an Activepieces AI agent, read from and write to your MIND.

## Install

In Activepieces, open **Settings → My Pieces → Install Piece**, choose npm, and enter:

```
@astramindapp/piece-mind
```

Then add a **MIND** step to a flow and connect it with a MIND API key. Get the key (it starts with `mind_`) at [m-i-n-d.ai](https://m-i-n-d.ai) → Settings → Developer → API Keys. The connection is checked with one call to `GET /developer/v1/profile`.

## Actions

| Action | What it does |
| --- | --- |
| **Query Memory** | Searches your knowledge graph and returns the matching context and source titles. Retrieval only: no MIND LLM call and no credits. A blank result that MIND did not flag as empty is retried once. |
| **Remember** | Saves a **private** entry (content, optional title, tags and folder). Nothing is posted publicly. |
| **Get Context** | Loads soul, user, rules, priorities and recent activity, optionally steered by a task description. |
| **Create To-do** | Adds a to-do to a project, picked from workspace and project dropdowns, with optional priority and due date. |
| **List Projects** | Lists projects with their ids across your active workspaces, or in one workspace. |
| **Custom API Call** | Any other [MIND Developer API](https://m-i-n-d.ai/developer) endpoint, with the key added for you. |

Every action is also available to Activepieces AI agents (`audience: both`).

## Trigger

| Trigger | What it does |
| --- | --- |
| **New To-do** | Polls MIND and fires once for each to-do created after the trigger was turned on, optionally limited to one workspace or project. |

## Key permissions

Query Memory and Remember work with a standard key. Create To-do, List Projects and New To-do read your workspaces and projects, so the key needs the `life:read` scope, and Create To-do also needs permission to write to-dos. If a scope is missing, the step fails with a message that names it.

## Development

The piece is written against the Activepieces piece framework and is built the way Activepieces builds its own community pieces: inside the monorepo, then bundled into one self-contained file with no `@activepieces/*` dependencies.

```bash
bash scripts/build.sh
```

The script checks out a pinned Activepieces commit (`AP_REF`) into a temp directory, copies this piece into `packages/pieces/community/mind`, runs the Activepieces build, lint and the Vitest suite in `test/`, and writes the publishable bundle to `dist/`. CI runs the same script on every push.

Source layout:

```
src/index.ts              piece definition
src/lib/auth.ts           API key auth and validation
src/lib/common/client.ts  MIND API client, errors, retrieve-only query with one blank retry
src/lib/common/props.ts   workspace and project dropdowns
src/lib/actions/          one file per action
src/lib/triggers/         New To-do polling trigger
test/                     unit tests (HTTP mocked)
```

## License

MIT © Astra AI
