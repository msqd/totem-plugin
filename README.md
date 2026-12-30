# totem

A totem is a numbered list of points that a team settles together, in one or more rounds: acceptance tests, decisions,
or the findings of a retrospective. One person writes the points with an AI agent, the others answer on a web page or by
voice, and every answer comes back live.

This plugin gives your agent the `totem` skill and the connection to the totem server.

## Access

The server is open by invitation. To ask for one, [open an issue](https://github.com/msqd/totem-plugin/issues/new) with
the GitHub account you will log in with. Issues are public: write nothing confidential there.

Without an invitation the plugin installs, but the login is refused.

## Claude Code

Install, in a terminal:

```
claude plugin marketplace add msqd/totem-plugin
claude plugin install totem@totem
```

Start a new session, run `/mcp`, choose `plugin:totem:totem` and log in with GitHub. Then:

- `/totem guided <id>` takes you through a totem, point by point;
- `/totem host` creates, edits or follows one.

Update, then start a new session:

```
claude plugin marketplace update totem
claude plugin update totem@totem
```

Automatic updates are off by default. To turn them on, run `/plugin` in a session, open the **Marketplaces** tab, select
`totem` and turn on auto-update.

## Claude apps

1. On the [plugins page](https://claude.ai/customize/plugins), select **Add**, then **Add marketplace**, and enter
   `msqd/totem-plugin`.
2. Select the totem plugin, then **Add**.
3. Open it from [your plugins](https://claude.ai/customize/plugins/yours) and connect the totem server under
   **Connectors**. On Team and Enterprise plans, an Owner adds it for the organization first.

On Team and Enterprise plans, an Owner also decides whether members can add a marketplace.

To get a new version, select **Check for updates** for the marketplace, or turn on **Sync automatically**.

## Other agents

These should work. We do not promise it.

`npx skills` installs into the project of the current folder: run it, and its update, from there.

- **Any agent, with `npx skills`**: `npx skills add msqd/totem-plugin` installs the skill alone, and
  `npx skills update totem` updates it. Add the server to your agent yourself: `https://totem.makersquad.fr/mcp`, over
  HTTP, with an OAuth login.
- **Codex**: install the skill, then add the server.

  ```
  npx skills add msqd/totem-plugin --agent codex
  codex mcp add totem --url https://totem.makersquad.fr/mcp
  codex mcp login totem
  ```

- **VS Code**: with the setting `chat.plugins.enabled` on, run **Chat: Install Plugin from Source** from the Command
  Palette and enter `https://github.com/msqd/totem-plugin`.

## License

[MIT](LICENSE)
