# Resume — Richerland Medeiros

Multilingual resume (pt-BR, en, es) built with LuaLaTeX from a single data source.

## Layout

| Path | Role |
|---|---|
| `src/data/*.json` | Content. Translatable fields are `{"pt-BR": …, "en": …, "es": …}` maps; everything else is shared. |
| `src/i18n/<locale>.json` | UI strings per locale: section titles, labels, month names, date format, babel language. |
| `src/i18n/loader.lua` | Reads the JSON, resolves the locale, escapes text and emits TeX. |
| `src/template.cls` | Visual layout (fonts, colors, spacing, list style). |
| `src/components/*.tex` | One file per section; defines what goes where. |
| `src/resume.tex` | Entry point; selects the locale and orders the components. |
| `dist/` | Generated PDFs (`resume-<locale>.pdf`). |

Job periods are derived from `start`/`end` (`YYYY-MM`, `end` omitted for the current role) using the locale's month names, so dates are written once.

## Build

Requirements: LuaLaTeX (TeX Live / MacTeX / BasicTeX) with `fontspec`, `babel`, `enumitem`, `xcolor`, `hyperref`, `geometry`; the Lato font (falls back to Latin Modern Sans); Lua 5.3+ for the tests.

```sh
make            # dist/resume-pt-BR.pdf, dist/resume-en.pdf, dist/resume-es.pdf
make test       # loader test, no TeX needed
make clean
```

CI (`.github/workflows/build.yml`) runs the test, builds all locales and uploads the PDFs as an artifact.

## Adding a locale

1. Create `src/i18n/<locale>.json` (copy `en.json` and translate).
2. Add the `<locale>` key to every translatable map in `src/data/*.json`.
3. Append the locale to `LOCALES` in the `Makefile`.

The loader fails loudly on a missing translation or data path.
