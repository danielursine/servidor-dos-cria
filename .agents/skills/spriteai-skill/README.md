# SpriteAI.io skill for coding agents

A skill that teaches Claude Code and other coding agents to make 2D game art with [SpriteAI.io](https://spriteai.io) — characters, animated sprite sheets, true pixel art, synced sound effects, icons, tilesets and UI kits — and import it into Godot, Unity, Phaser, GameMaker or RPG Maker.

The [hosted MCP server](https://spriteai.io/agents) lists 33 tools. Free includes MCP access. Check account permissions and plan features before running a tool. Try a [CC0 sample](https://spriteai.io/free-sprite-sheets) or request a quote before generating.

## Install

```bash
npx skills add spriteai-org/spriteai-skill
```

The [skills.sh](https://skills.sh/docs) installer supports Claude Code, Codex, Cursor, Windsurf and Antigravity.

For a manual Claude Code installation, clone the repository into your personal skills directory.

```bash
git clone https://github.com/spriteai-org/spriteai-skill ~/.claude/skills/spriteai-skill
```

If you already installed the skill as `~/.claude/skills/spriteai`, rename that folder to `spriteai-skill` when updating to avoid loading two copies.

## Connect the MCP server

If SpriteAI.io is already connected, keep your existing setup. Otherwise, register the server yourself and sign in through your client’s OAuth flow. The skill leaves your settings unchanged.

For Claude Code, run this once from your project directory. It saves the connection for you in this project.

```bash
claude mcp add --transport http --scope local spriteai https://spriteai.io/api/mcp
```

If you prefer one connection across all your projects, use `--scope user` in place of `--scope local`. See the [connection guide](https://spriteai.io/agents) for other clients.

## What it does

- Checks options and prices first, reuses existing characters and quotes jobs before spending credits.
- Exports PNG sheets, TexturePacker atlas JSON and native Aseprite JSON with animation tags in `meta.frameTags`. Uses your engine’s preset and writes the import code.
- Defaults to quotes. Generation requires your approval or an explicit budget for the task. Each generation request carries a `max_credits` limit. The skill cannot approve a purchase or change your plan.

## Plans and usage rights

- **Free** includes MCP access. You can animate one move per run at Fast quality. You get welcome credits once. Daily check-in credits expire after seven days.
- **One-time credit packs** add credits that never expire. Pack credits are spent last. Buying a pack leaves your plan and its limits unchanged, including any wait before a run.
- **An active subscription** is required for Pro quality, longer animations, multiple moves per run and multi-character Batch.

See [SpriteAI.io pricing](https://spriteai.io/pricing) for current prices, credit allowances and plan limits. Check your workspace with `get_account` before starting a job. API and MCP exports share a daily limit. Downloads in the web studio do not count toward it.

You can sell games made with assets generated on any plan, including Free. Under the [SpriteAI.io terms](https://spriteai.io/terms), commercial rights are permanent, worldwide and royalty-free. No attribution is required. You need the rights to any source art you upload.

## Check the live connection

Run `node scripts/check.mjs --public` from this folder with Node 20 or later to verify OAuth discovery and the live tool directory, even if credentials are configured.

For optional authenticated diagnostics, run `node scripts/check.mjs` yourself. If your local secret manager supplies a read-only key to the process as `SPRITEAI_KEY`, it also checks MCP initialization, published schemas and free quotes over both transports. Without a key it runs the public checks. Neither mode submits a generation. Keep the key out of prompts, commands and project files.

Use the [live tool directory](https://spriteai.io/api/v1/tools) to check arguments and [options](https://spriteai.io/api/v1/options) for current prices. Read [workflow details](references/workflows.md) for original images, direction approvals, item sheets, and exports.

### Try a cost estimate in Claude

With SpriteAI.io connected through OAuth or a read-only key, ask Claude:

> I have one existing character. Use `list_characters` to find it, then call `estimate_cost` for a single Fast walk animation facing right. Show the input, the credit quote and any plan limits. Do not generate, buy credits or modify anything.

The estimate is free. If you have no saved character, use a demo from the [engine guide](https://spriteai.io/docs/engines) to test import separately. Only start generation after checking the quote and getting approval.

### Import a walk cycle in Godot 4

Download the [free character sheets](https://spriteai.io/free-sprite-sheets) and open the Pixel Wren pack. Copy the eight-frame walk PNG into your Godot project. Add an `AnimatedSprite2D` node, create a `SpriteFrames` resource, then choose **Add frames from a sprite sheet**. Set 8 columns, 1 row, select the eight cells from left to right and play the loop at 10 fps. You should see an 800 ms walk cycle. This import uses no generation credits.

## Links

- MCP & Agents guide: https://spriteai.io/agents
- REST API: https://spriteai.io/developers
- Engine import guides: https://spriteai.io/docs/engines

## License

MIT — see LICENSE.
