-- Renders every locale through src/i18n/loader.lua with stubbed TeX bindings
-- and checks the emitted markup. Run from src/:  lua ../tests/loader_test.lua
-- (or `make test` from the repository root).

local output
tex = { sprint = function(markup) output[#output + 1] = markup end }
local macros = {}
token = { set_macro = function(name, value) macros[name] = value end }

dofile("i18n/loader.lua")

local function render(fn, ...)
  output = {}
  fn(...)
  return table.concat(output)
end

local function expect(condition, message)
  if not condition then error(message, 2) end
end

local function contains(haystack, needle, context)
  expect(haystack:find(needle, 1, true), context .. ": expected to find " .. needle)
end

local cases = {
  ["pt-BR"] = {
    babel = "brazilian", section = "EXPERIÊNCIA PROFISSIONAL",
    period = "Julho de 2026 – o momento", contribution = "Contribuição: ",
    reports_to = "Reporte: CEO",
  },
  en = {
    babel = "english", section = "WORK EXPERIENCE",
    period = "July 2026 – Present", contribution = "Contribution: ",
    reports_to = "Report: CEO",
  },
  es = {
    babel = "spanish", section = "EXPERIENCIA PROFESIONAL",
    period = "Julio de 2026 – actualidad", contribution = "Contribución: ",
    reports_to = "Reporte: CEO",
  },
}

for locale, want in pairs(cases) do
  resume.init(locale)
  expect(macros.resumebabel == want.babel, locale .. ": babel option")

  local experience = render(resume.experience)
  local _, jobs = experience:gsub("\\begin{resumejob}", "")
  expect(jobs == 9, locale .. ": expected 9 jobs, got " .. jobs)
  contains(experience, want.period, locale)
  contains(experience, want.contribution, locale)
  contains(experience, want.reports_to, locale)
  contains(experience, "(www.pixeon.com)", locale)
  contains(experience, "P\\&L", locale)
  expect(not experience:find("[^\\]&"), locale .. ": unescaped '&' in experience")

  contains(render(resume.label, "sections.experience"), want.section, locale)
  contains(render(resume.link, "profile.personal_data.email", "mailto:"),
    "\\href{mailto:eu@richerland.com.br}", locale)
  contains(render(resume.bullets, "profile.objectives", ""),
    "\\item Chief Technology Officer (CTO)", locale)
  contains(render(resume.bullets, "education", "text"), "Unesp", locale)
  contains(render(resume.bullets, "languages", "text"), "C1", locale)
  local _, paragraphs = render(resume.paragraphs, "profile.summary"):gsub("\\resumeparagraph{", "")
  expect(paragraphs == 3, locale .. ": expected 3 summary paragraphs")
  contains(render(resume.text, "profile.name"), "Richerland Medeiros", locale)
end

local ok, err = pcall(resume.init, "fr")
expect(not ok and tostring(err):find("cannot open", 1, true), "unknown locale must fail loudly")

local ok_path, err_path = pcall(render, resume.text, "profile.missing_field")
expect(not ok_path and tostring(err_path):find("missing data path", 1, true), "missing path must fail loudly")

print("loader_test: ok")
