import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { builtinProviders } from "@earendil-works/pi-ai/providers/all";
import { readFile, writeFile } from "node:fs/promises";
import { homedir } from "node:os";
import { join } from "node:path";

// Limit OpenRouter to the models OpenRouter itself flags as open weight.
// Replacing the built-in provider also drops Pi's online catalog updates, so
// pi.dev's catalog is fetched here too. Both are cached for a day. With no
// open-weight list at all (offline on first run), no OpenRouter model is shown.

const CACHE = join(homedir(), ".pi/agent/openrouter-open-weights.json");
const MAX_AGE_MS = 24 * 60 * 60 * 1000;

type Cache = { at: number; ids: string[]; catalog: any[] };

async function getJson(url: string): Promise<any> {
  const res = await fetch(url, { signal: AbortSignal.timeout(5000) });
  if (!res.ok) throw new Error(`HTTP ${res.status} from ${url}`);
  return res.json();
}

async function load(): Promise<Cache> {
  let cached: Cache | undefined;
  try {
    cached = JSON.parse(await readFile(CACHE, "utf8"));
  } catch {}
  if (cached?.catalog && Date.now() - cached.at < MAX_AGE_MS) return cached;

  try {
    const [openrouter, catalog] = await Promise.all([
      getJson("https://openrouter.ai/api/v1/models"),
      getJson("https://pi.dev/api/models/providers/openrouter?types=chat,image,classifier"),
    ]);
    const fresh: Cache = {
      at: Date.now(),
      ids: openrouter.data.filter((m: any) => m.is_open_weight).map((m: any) => m.id),
      catalog: Object.values(catalog.models ?? catalog),
    };
    await writeFile(CACHE, JSON.stringify(fresh)).catch(() => {});
    return fresh;
  } catch (error) {
    console.warn(`openrouter-open-weights: could not refresh the model list (${error})`);
    return { at: 0, ids: cached?.ids ?? [], catalog: cached?.catalog ?? [] };
  }
}

export default async function (pi: ExtensionAPI) {
  const { ids, catalog } = await load();
  const open = new Set(ids);
  const base = builtinProviders().find((p) => p.id === "openrouter")!;

  // Catalog entries override built-in ones with the same type and ID.
  const merge = (builtin: readonly any[], remote: any[]) => {
    const models = new Map<string, any>();
    for (const m of [...builtin, ...remote]) {
      if (open.has(m.id)) models.set(`${m.type ?? "chat"} ${m.id}`, { ...m, provider: "openrouter" });
    }
    return [...models.values()];
  };
  const chat = merge(base.getModels(), catalog.filter((m) => (m.type ?? "chat") === "chat"));
  const all = merge(base.getAllModels?.() ?? base.getModels(), catalog);

  pi.registerProvider({ ...base, getModels: () => chat, getAllModels: () => all });
}
