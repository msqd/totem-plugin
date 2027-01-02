// The OpenCode plugin. It reads what the Claude plugin reads, the skill file and .mcp.json, and copies neither.
import { readFileSync } from "node:fs";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";

const SKILL = "./skills/totem/SKILL.md";

// One message that names the file and what is wrong with it.
function load(path, parse) {
  try {
    return parse(readFileSync(new URL(path, import.meta.url), "utf8"));
  } catch (error) {
    throw new Error(`totem plugin: cannot load ${path}: ${error.message}`);
  }
}

function skill(text) {
  const [, head = "", content] = text.match(/^---\r?\n([\s\S]*?)\r?\n---\r?\n([\s\S]*)$/) ?? [];
  const description = head.match(/^description: (.*?)\r?$/m)?.[1];
  if (!description) throw new Error("no frontmatter with a description");
  return { description, content };
}

function address(text) {
  const url = JSON.parse(text)?.mcpServers?.totem?.url;
  if (typeof url !== "string") throw new Error("no mcpServers.totem.url");
  return url;
}

// A plain object, not `Plugin.define` of `@opencode/plugin`, which only returns it: the plugin installs no package.
export default {
  id: "totem",
  async setup(ctx) {
    // Both read before anything is added: a broken file leaves no half of the plugin.
    const { description, content } = load(SKILL, skill);
    const url = load("./.mcp.json", address);
    const path = fileURLToPath(new URL(SKILL, import.meta.url));
    // Claude Code substitutes ${CLAUDE_SKILL_DIR}, OpenCode does not: the skill finds its scripts by it.
    // biome-ignore lint/suspicious/noTemplateCurlyInString: the text of the skill, not a template.
    const body = content.replaceAll("${CLAUDE_SKILL_DIR}", () => dirname(path));
    await ctx.skill.transform((editor) =>
      editor.add({
        id: "totem",
        name: "totem",
        description,
        path,
        content: body,
      }),
    );
    // A server the user declared under this name stays as they wrote it.
    await ctx.mcp.transform((editor) => {
      if (!editor.get("totem")) editor.set("totem", { type: "remote", url });
    });
  },
};
