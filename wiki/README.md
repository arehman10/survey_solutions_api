# Project wiki

Open **[index.html](index.html)** in a browser. This is the primary project wiki: a self-contained, light-theme guide with search, navigation, topic filters, expandable reference sections, and copyable Stata examples. Reading it needs no server, installation, or internet connection. Links to project examples and source files require keeping it in the `wiki/` folder.

## Maintain the wiki

The concise guide and interface are maintained in `tools/wiki/template.html`. The detailed reference is generated from the topic Markdown files in this folder. Update those sources, then regenerate `index.html`; avoid editing the generated HTML directly. Examples must contain placeholders, never real servers, workspaces, logins, credentials or survey records.

From the project root, with Node 22.13 or newer:

```powershell
npm --prefix tools/wiki install
npm --prefix tools/wiki run build
```

The `marked` package is used only to rebuild documentation. It is not loaded by the HTML or needed by Stata.
