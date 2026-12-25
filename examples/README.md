# Examples

Everything here is made up. No server, password or survey data is needed.

- `example.do` runs the offline commands on 18 synthetic interviews. Start Stata in the
  package folder and type `do examples/example.do`. The pages, data and log go to
  `examples/generated/`; open `suite.html` in a browser.
- `synthetic/` holds the three input files: `paradata.tab`, `questionnaire.html` and
  `final-data.csv`. `python tools/make_demo_fixtures.py` writes them again.
- `preview/` holds ready pages made from the report templates, to look at without Stata.
  Their numbers are illustrative and differ from those of `example.do`.

Commands that need a server are in `suso_examples.do` in the package folder. Replace the
parts in `<...>` with your own server, workspace, API user and password before you run them.