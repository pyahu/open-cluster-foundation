import type { CollectionEntry } from "astro:content";

const index =
  "> Every page of Open Cluster Foundation: https://ocf.pyahu.io/llms.txt. " +
  "Every Pyahu Community project: https://pyahu.io/llms.txt.\n\n";

export const hasMarkdownCopy = (entry: CollectionEntry<"docs">): boolean =>
  entry.id !== "404" && !entry.data.draft && Boolean(entry.body?.trim());

export function markdownCopy(entry: CollectionEntry<"docs">): Response {
  const body = (entry.body ?? "").replace(/^<!--.*-->$\n?/gm, "").trim();
  return new Response(`${index}# ${entry.data.title}\n\n${body}\n`, {
    headers: { "Content-Type": "text/markdown; charset=utf-8" }
  });
}
