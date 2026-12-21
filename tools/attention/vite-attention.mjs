// Vite plugin: marks a Hyprland workspace in Qreep's bar while a file does not compile.
//
// Usage, in vite.config: plugins: [viteAttention({ name: "eos", title: "EOS", workspace: "vite" })]
//
// It writes $XDG_RUNTIME_DIR/qreep/attention/<name>.json (contract: README.md here) and
// takes it away when every file compiles again. Without Qreep that directory does not
// exist, and the plugin does nothing. Dev server only; builds never load it.

import fs from "node:fs";
import path from "node:path";

export default function viteAttention({ name, title = name, workspace = "vite" }) {
  const directory = path.join(process.env.XDG_RUNTIME_DIR ?? "", "qreep/attention");
  const reportPath = path.join(directory, `${name}.json`);
  /** Files that do not compile: path -> { message, position }. */
  const broken = new Map();
  let server;
  let root = process.cwd();
  let retryTimer;

  const cleanId = (id) => String(id ?? "").replace(/^\0/, "").replace(/[?#].*$/, "");

  function publish() {
    if (!process.env.XDG_RUNTIME_DIR || !fs.existsSync(directory)) return;

    try {
      if (broken.size === 0) {
        fs.rmSync(reportPath, { force: true });
        return;
      }

      const [file, { message, position }] = [...broken].at(-1);
      const more = broken.size > 1 ? ` (+${broken.size - 1} more)` : "";
      const report = {
        schemaVersion: 1,
        workspace,
        level: "error",
        title,
        message: message + more,
        file: path.relative(root, file) + position,
        pid: process.pid,
        at: new Date().toISOString(),
      };
      // Renamed into place, so Qreep never reads half a file.
      const draft = `${reportPath}.${process.pid}.tmp`;
      fs.writeFileSync(draft, JSON.stringify(report, null, 2) + "\n");
      fs.renameSync(draft, reportPath);
    } catch (failure) {
      server?.config.logger.warn(`Could not write ${reportPath}: ${failure.message}`);
    }
  }

  function markBroken(error) {
    const file = cleanId(error?.loc?.file ?? error?.id);
    // Without a file there is no telling when it is fixed (a proxy hiccup, for example).
    if (!path.isAbsolute(file)) return;

    const lines = String(error.message ?? "Does not compile")
      .replace(/\x1b\[[0-9;]*m/g, "")
      .split("\n")
      .map((line) => line.trim())
      .filter(Boolean);
    // Vite 8 opens with a headline such as "Transform failed with 1 error:".
    const headline = (lines[0]?.endsWith(":") && lines[1]) || lines[0] || "Does not compile";
    // "[PARSE_ERROR] …" from Vite 8, "/path/a.ts:1:25: ERROR: …" from Vite 6.
    const message = headline.replace(/^\[[A-Z_]+\] |^\/.*?:\d+:\d+: (ERROR: )?/, "");
    // Vite 8 only draws the line number: "╭─[ src/a.ts:1:26 ]".
    const line = error.loc?.line ?? /─\[ .*:(\d+):\d+ \]/.exec(lines.join("\n"))?.[1];
    const position = line ? `:${line}` : "";

    broken.delete(file);
    broken.set(file, { message, position });
    publish();
  }

  // Vite compiles only what a browser asks for. Ask for the broken files ourselves, or
  // the mark would outlive the fix whenever no page is open.
  async function retryBroken() {
    for (const file of [...broken.keys()]) {
      if (!fs.existsSync(file)) {
        broken.delete(file);
        continue;
      }

      try {
        const inRoot = !path.relative(root, file).startsWith("..");
        await server.transformRequest(inRoot ? `/${path.relative(root, file)}` : `/@fs${file}`);
        broken.delete(file);
      } catch (error) {
        markBroken({ message: error.message, loc: { file, line: error.loc?.line } });
      }
    }
    publish();
  }

  return {
    name: "qreep-attention",
    apply: "serve",

    configResolved(config) {
      root = config.root;
      const logError = config.logger.error;
      config.logger.error = (message, options) => {
        if (options?.error) markBroken(options.error);
        logError.call(config.logger, message, options);
      };
    },

    configureServer(created) {
      server = created;
      // A report left by an earlier run.
      publish();

      const retrySoon = () => {
        if (broken.size === 0) return;
        clearTimeout(retryTimer);
        retryTimer = setTimeout(retryBroken, 150);
      };
      for (const event of ["add", "change", "unlink"]) server.watcher.on(event, retrySoon);

      const stop = () => {
        clearTimeout(retryTimer);
        broken.clear();
        publish();
      };
      server.httpServer?.once("close", stop);
      process.once("exit", stop);
    },
  };
}
