import { defineRouteMiddleware } from "@astrojs/starlight/route-data";
import { hasMarkdownCopy } from "./markdown";

export const onRequest = defineRouteMiddleware((context) => {
  const { entry, head } = context.locals.starlightRoute;
  if (hasMarkdownCopy(entry)) {
    head.push({ tag: "link", attrs: { rel: "alternate", type: "text/markdown", href: `/${entry.id}.md` } });
  }
});
