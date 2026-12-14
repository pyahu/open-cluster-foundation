import { defineConfig } from "astro/config";
import starlight from "@astrojs/starlight";
import starlightLlmsTxt from "starlight-llms-txt";

const site = "https://ocf.pyahu.io";
const repository = "https://github.com/pyahu/open-cluster-foundation";
const rawRepository = "https://raw.githubusercontent.com/pyahu/open-cluster-foundation/main";

const sections = [
  {
    label: "Start here",
    items: [
      { label: "Getting started", slug: "docs", about: "reach a reviewed plan without changing cloud or Kubernetes resources" },
      { label: "CLI and toolchain", slug: "docs/cli", about: "the mise tasks with their flags and safety boundaries" },
      { label: "Architecture", slug: "docs/architecture", about: "who owns which layer and how the installation is split" }
    ]
  },
  {
    label: "Operations",
    items: [
      { label: "Compatibility", path: "docs/compatibility.md", about: "upgrade modes and the migrations an existing cluster can select" },
      { label: "Lifecycle", path: "docs/lifecycle.md", about: "upgrade, interrupted applies, rollback, state recovery, uninstall and disaster recovery" },
      { label: "Production HA", path: "docs/production-ha.md", about: "the high availability profile and its topology checks" }
    ]
  },
  {
    label: "Reference",
    items: [
      { label: "Components", path: "docs/reference/components.md", about: "every pinned component with its version, generated from `versions.yaml`" },
      { label: "Azure (experimental)", path: "docs/azure.md", about: "evaluate AKS and understand the limits of this unsupported provider" },
      { label: "Provider contract", path: "docs/provider-contract.md", about: "what a cloud provider module must offer before it counts as implemented" },
      { label: "Design decisions", path: "docs/implementation-decisions.md", about: "the operational reasoning behind the defaults" }
    ]
  }
];

const sidebarItem = ({ label, slug, path }) => (slug ? { label, slug } : { label, link: `${repository}/blob/main/${path}` });
const llmsLink = ({ label, slug, path, about }) =>
  `- [${label}](${slug ? `${site}/${slug}.md` : `${rawRepository}/${path}`}): ${about}.`;

export default defineConfig({
  site,
  integrations: [
    starlight({
      title: "Pyahu OCF",
      description: "Tested building blocks for creating and operating Kubernetes clusters.",
      // The site's card when a page is shared; Starlight already sets twitter:card to summary_large_image.
      head: [
        { tag: "script", attrs: { src: "https://initializer.pyahu.io/signals-v1.js", integrity: "sha384-HMDH6Tokm836tiwsXGNZMFwBtzL/sG3DBDGUWy9Wn73QA6LpQY4644Ue7CMMgPKq", crossorigin: "anonymous", referrerpolicy: "no-referrer", defer: true } },
        { tag: "meta", attrs: { property: "og:image", content: `${site}/og.png` } },
        { tag: "meta", attrs: { property: "og:image:width", content: "1200" } },
        { tag: "meta", attrs: { property: "og:image:height", content: "630" } },
        { tag: "meta", attrs: { property: "og:image:alt", content: "Open Cluster Foundation: a Kubernetes foundation you can inspect first" } },
      ],
      logo: {
        src: "./src/assets/mark.svg",
        alt: "Pyahu OCF",
        replacesTitle: false
      },
      favicon: "/assets/mark.svg",
      components: { SiteTitle: "./src/components/SiteTitle.astro" },
      customCss: ["./src/styles/starlight.css"],
      disable404Route: true,
      lastUpdated: true,
      routeMiddleware: "./src/routeData.ts",
      social: [
        {
          icon: "github",
          label: "GitHub",
          href: repository
        }
      ],
      sidebar: sections.map((s) => ({ label: s.label, items: s.items.map(sidebarItem) })),
      plugins: [
        starlightLlmsTxt({
          description:
            "Open Cluster Foundation (OCF) creates and operates a production Kubernetes foundation with Terraform, " +
            "Helmfile and a small set of mise tasks, so operators can review every change before applying it. OCI " +
            "with OKE is the only cloud implemented today.",
          details: [
            `Read [Getting started](${site}/docs.md) first, then [CLI and toolchain](${site}/docs/cli.md) for the`,
            "tasks. The plan, check and render tasks do not change cloud or Kubernetes resources. The apply tasks do,",
            "and ask for confirmation unless they get `--yes`: never pass it for someone. Show them the plan and let",
            "them apply it.",
            `Use a tested release tag of ${repository} for a real installation, not \`main\`.`,
            "",
            "The site pages link to their Markdown copies. The other pages are Markdown files on `main` in the repository.",
            "",
            ...sections.flatMap((s) => [`**${s.label}**`, "", ...s.items.map(llmsLink), ""]),
            "The rest of Pyahu Community:",
            "",
            "- [Pyahu Community](https://pyahu.io/llms.txt): every project, which one fits which task and how they connect.",
            "- [Pyahu Initializer](https://initializer.pyahu.io/llms.txt): production guides for Spring Boot services and a generator for tested starter projects.",
            "- [Pyahu Toolchain](https://toolchain.pyahu.io/llms.txt): the development tools, by profile, managed with mise.",
            "- [Pyahu CLI](https://cli.pyahu.io/llms.txt): the local services a project declares in `pyahu.yaml`."
          ].join("\n"),
          exclude: ["404"],
          promote: ["docs", "docs/cli"],
          customSelectors: { all: [".sl-anchor-link"] }
        })
      ]
    })
  ]
});
