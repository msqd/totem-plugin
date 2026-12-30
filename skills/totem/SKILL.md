---
name: totem
description: Team rituals on a totem (a cahier de recette, an arbitrage of decisions, a retro) through the totem MCP server. Use to go through a totem point by point (guided), or to create, follow or read one (host).
---

# totem

The rules of totem are in the manual its server serves, at the server's version: read it there, never from memory.

Arguments: $ARGUMENTS

## 1. The mode

- `guided [id]`: walk the user through a totem. `host`: create, edit or follow one.
- No mode in the arguments (empty, or a placeholder left as written): `guided` when the user asks to go through a
  totem, or a totem page (`/totems/<owner>/<product>/<version>`) is open. `host` when they ask to create or follow
  one, or this session wrote the totem. « On fait la recette » means they test on their side: `host`.
- Neither, or both: ask which, in one question. Never guess.

Announce it in one line before anything else: `totem: guided` or `totem: host`, then the id once you know it.

## 2. The manual

Call the `manual` tool of the totem server with the mode as `subject`, and follow that text. The tool is
`mcp__totem__manual`, `mcp__plugin_totem_totem__manual`, or named after the user's connector. Never call it in a voice
conversation, for `guided` without browser tools, nor on « lis-moi les points »: the server's instructions carry the
conduct.

Tools of more than one totem server: ask which to use before any call, then keep its prefix for every call.

A totem that should exist, to walk through, follow or edit, and an id the server does not know: say so, show
`list_totems` and ask which. Never take another by guess, never create one in its place. An id to create is new.

## 3. The version of this plugin

The answer of `manual` starts with a header. Its second line, `minimum plugin version <v>`, is the oldest plugin the
server's manual works with. Yours is `version` in `${CLAUDE_SKILL_DIR}/../../.claude-plugin/plugin.json`. Older,
number by number: say in one line to update the totem plugin, then go on. No such line (server 0.16 or earlier), or no
such file: say nothing.

## Scripts

`follow.sh` and `review.sh` are beside this file, in `${CLAUDE_SKILL_DIR}`: the skill's folder, where the manual
speaks of it. Run them from there; on a machine that cannot reach that folder, get them from `manual` as it says.

## No `manual` tool

The totem server is not connected, or asks for a login. Stop and tell the user how to connect; reach the server by no
other way.

- The address no longer answers: the server may have moved, update the totem plugin first.
- Claude Code: `/mcp`, choose the totem server (`plugin:totem:totem` when the plugin brought it), log in with GitHub.
- Claude apps: installing the plugin does not connect the server. Connect it under Connectors on the plugin's page, or
  add a custom connector with the address `https://totem.makersquad.fr/mcp`.

Access is by invitation: a login refused means the GitHub account is not on the server's list.
