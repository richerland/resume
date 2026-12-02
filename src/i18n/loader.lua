-- Resume loader for LuaLaTeX.
--
-- Reads the locale UI strings (i18n/<locale>.json) and the locale-independent
-- data (data/*.json, with translatable fields stored as {"pt-BR", "en", "es"}
-- maps) and emits TeX markup. Layout lives in template.cls, section order in
-- the components; this file only walks the data.
--
-- Paths are relative to the src/ directory, which must be the working
-- directory of the lualatex run (the Makefile takes care of that).

local json = {}

local function decode_error(pos, message)
  error(string.format("JSON decode error at byte %d: %s", pos, message), 0)
end

local function skip_whitespace(text, pos)
  return text:find("[^ \t\r\n]", pos) or #text + 1
end

local simple_escapes = {
  ['"'] = '"', ["\\"] = "\\", ["/"] = "/",
  b = "\b", f = "\f", n = "\n", r = "\r", t = "\t",
}

local function parse_string(text, pos)
  local parts, i = {}, pos + 1
  while true do
    local char = text:sub(i, i)
    if char == "" then
      decode_error(pos, "unterminated string")
    elseif char == '"' then
      return table.concat(parts), i + 1
    elseif char == "\\" then
      local escape = text:sub(i + 1, i + 1)
      if escape == "u" then
        local code = tonumber(text:sub(i + 2, i + 5), 16) or decode_error(i, "invalid \\u escape")
        i = i + 6
        if code >= 0xD800 and code <= 0xDBFF and text:sub(i, i + 1) == "\\u" then
          local low = tonumber(text:sub(i + 2, i + 5), 16)
          if low and low >= 0xDC00 and low <= 0xDFFF then
            code = 0x10000 + (code - 0xD800) * 0x400 + (low - 0xDC00)
            i = i + 6
          end
        end
        parts[#parts + 1] = utf8.char(code)
      else
        parts[#parts + 1] = simple_escapes[escape] or decode_error(i, "invalid escape")
        i = i + 2
      end
    else
      local stop = text:find('["\\]', i) or decode_error(pos, "unterminated string")
      parts[#parts + 1] = text:sub(i, stop - 1)
      i = stop
    end
  end
end

local parse_value

local function parse_object(text, pos)
  local object = {}
  pos = skip_whitespace(text, pos + 1)
  if text:sub(pos, pos) == "}" then return object, pos + 1 end
  while true do
    if text:sub(pos, pos) ~= '"' then decode_error(pos, "expected object key") end
    local key
    key, pos = parse_string(text, pos)
    pos = skip_whitespace(text, pos)
    if text:sub(pos, pos) ~= ":" then decode_error(pos, "expected ':'") end
    local value
    value, pos = parse_value(text, pos + 1)
    if value ~= json.null then object[key] = value end
    pos = skip_whitespace(text, pos)
    local char = text:sub(pos, pos)
    if char == "}" then return object, pos + 1 end
    if char ~= "," then decode_error(pos, "expected ',' or '}'") end
    pos = skip_whitespace(text, pos + 1)
  end
end

local function parse_array(text, pos)
  local array = {}
  pos = skip_whitespace(text, pos + 1)
  if text:sub(pos, pos) == "]" then return array, pos + 1 end
  while true do
    local value
    value, pos = parse_value(text, pos)
    array[#array + 1] = value
    pos = skip_whitespace(text, pos)
    local char = text:sub(pos, pos)
    if char == "]" then return array, pos + 1 end
    if char ~= "," then decode_error(pos, "expected ',' or ']'") end
    pos = pos + 1
  end
end

local literals = { ["true"] = true, ["false"] = false }

json.null = setmetatable({}, { __tostring = function() return "null" end })

parse_value = function(text, pos)
  pos = skip_whitespace(text, pos)
  local char = text:sub(pos, pos)
  if char == "{" then return parse_object(text, pos) end
  if char == "[" then return parse_array(text, pos) end
  if char == '"' then return parse_string(text, pos) end
  local number = text:match("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
  if number and number ~= "" and number ~= "-" then
    return tonumber(number), pos + #number
  end
  for word, value in pairs(literals) do
    if text:sub(pos, pos + #word - 1) == word then return value, pos + #word end
  end
  if text:sub(pos, pos + 3) == "null" then return json.null, pos + 4 end
  decode_error(pos, "unexpected character '" .. char .. "'")
end

function json.decode(text)
  local value, pos = parse_value(text, 1)
  pos = skip_whitespace(text, pos)
  if pos <= #text then decode_error(pos, "trailing content") end
  return value
end

local function read_json(path)
  local file = io.open(path, "rb")
  if not file then error("resume: cannot open " .. path, 0) end
  local content = file:read("*a")
  file:close()
  local ok, result = pcall(json.decode, content)
  if not ok then error("resume: " .. path .. ": " .. result, 0) end
  return result
end

-- TeX output -----------------------------------------------------------------

local tex_specials = {
  ["\\"] = "\\textbackslash{}", ["{"] = "\\{", ["}"] = "\\}",
  ["&"] = "\\&", ["%"] = "\\%", ["$"] = "\\$", ["#"] = "\\#", ["_"] = "\\_",
  ["^"] = "\\textasciicircum{}", ["~"] = "\\textasciitilde{}",
}

local function escape(text)
  return (tostring(text):gsub("[\\{}&%%$#_^~]", tex_specials))
end

local function emit(markup)
  tex.sprint(markup)
end

-- Data access ----------------------------------------------------------------

resume = {}

local locale, strings, data

local function lookup(root, path, origin)
  local node = root
  for part in path:gmatch("[^.]+") do
    if type(node) ~= "table" then break end
    node = node[tonumber(part) and tonumber(part) + 1 or part]
  end
  if node == nil then error("resume: missing " .. origin .. " '" .. path .. "'", 0) end
  return node
end

-- Resolves a translatable value: plain values pass through, locale maps are
-- reduced to the current locale and must contain it.
local function localize(value)
  if type(value) ~= "table" or value[1] ~= nil then return value end
  local translated = value[locale]
  if translated ~= nil then return translated end
  if next(value) ~= nil then
    error("resume: missing translation for locale '" .. locale .. "'", 0)
  end
  return value
end

local function label(key)
  return lookup(strings, key, "i18n key")
end

local function format_month(year_month)
  local year, month = tostring(year_month):match("^(%d%d%d%d)%-(%d%d)$")
  if not year then error("resume: invalid date '" .. tostring(year_month) .. "' (expected YYYY-MM)", 0) end
  local name = strings.months[tonumber(month)]
  local formatted = strings.date_format:gsub("{month}", name)
  formatted = formatted:gsub("{year}", year)
  return formatted
end

local function format_period(entry)
  local finish = entry["end"] and format_month(entry["end"]) or strings.present
  local period = format_month(entry.start) .. strings.range_separator .. finish
  return (period:gsub("^%l", string.upper))
end

-- Public API used by template.cls and the components --------------------------

function resume.init(requested_locale)
  locale = requested_locale
  strings = read_json("i18n/" .. locale .. ".json")
  data = {
    profile = read_json("data/profile.json"),
    experience = read_json("data/experience.json"),
    education = read_json("data/education.json"),
    languages = read_json("data/languages.json"),
  }
  token.set_macro("resumebabel", strings.babel, "global")
end

function resume.text(path)
  emit(escape(localize(lookup(data, path, "data path"))))
end

function resume.label(key)
  emit(escape(label(key)))
end

function resume.paragraphs(path)
  for _, item in ipairs(lookup(data, path, "data path")) do
    emit("\\resumeparagraph{" .. escape(localize(item)) .. "}")
  end
end

function resume.bullets(path, field)
  local items = lookup(data, path, "data path")
  if #items == 0 then return end
  if field == "" then field = nil end
  emit("\\begin{resumebullets}")
  for _, item in ipairs(items) do
    local value = field and item[field] or item
    emit("\\item " .. escape(localize(value)))
  end
  emit("\\end{resumebullets}")
end

-- Emits a hyperlink whose target is `prefix` .. value (e.g. "mailto:").
function resume.link(path, prefix)
  local value = localize(lookup(data, path, "data path"))
  emit("\\href{" .. escape((prefix or "") .. value) .. "}{" .. escape(value) .. "}")
end

function resume.experience()
  for _, job in ipairs(data.experience) do
    emit("\\begin{resumejob}{" .. escape(localize(job.title)) .. "}{" .. escape(job.company) .. "}")

    local period = format_period(job)
    if job.website then period = period .. " (" .. job.website .. ")" end
    emit("\\resumeline{" .. escape(period) .. "}")

    if job.work_mode then
      emit("\\resumeline{" .. escape(localize(job.work_mode)) .. "}")
    end
    if job.reports_to then
      emit("\\resumeline{" .. escape(label("labels.reports_to") .. ": " .. localize(job.reports_to)) .. "}")
    end
    for _, paragraph in ipairs(job.description or {}) do
      emit("\\resumeparagraph{" .. escape(localize(paragraph)) .. "}")
    end
    if job.contribution then
      emit("\\resumeparagraph{" .. escape(label("labels.contribution") .. ": " .. localize(job.contribution)) .. "}")
    end
    if job.highlights and #job.highlights > 0 then
      emit("\\begin{resumebullets}")
      for _, highlight in ipairs(job.highlights) do
        emit("\\item " .. escape(localize(highlight)))
      end
      emit("\\end{resumebullets}")
    end

    emit("\\end{resumejob}")
  end
end

-- Condensed experience for the one-page layout (richerland_onepage_resume.tex).
-- Consecutive roles at the same company share one heading; each role keeps at
-- most `max_items` bullets, or `max_old_items` when it started before
-- `cutoff_year`. Roles without highlights fall back to their contribution.
function resume.onepage_experience(max_items, max_old_items, cutoff_year, exclude)
  local function location(job)
    local mode = job.work_mode and localize(job.work_mode)
    local place = mode and mode:match("|%s*(.-)%s*|")
    return place or job.website or ""
  end

  -- `exclude` lists experience ids left out of the one-page version.
  local excluded = {}
  for _, id in ipairs(exclude or {}) do excluded[id] = true end

  emit("\\resumeSubHeadingListStart")
  local previous_company
  for _, job in ipairs(data.experience) do
    if not excluded[job.id] then
      local title, period = escape(localize(job.title)), escape(format_period(job))
      if job.company ~= previous_company then
        emit("\\resumeSubheading{" .. escape(job.company) .. "}{" .. escape(location(job)) .. "}{"
          .. title .. "}{" .. period .. "}")
      else
        emit("\\resumeSubSubheading{" .. title .. "}{" .. period .. "}")
      end
      previous_company = job.company

      local items = {}
      for _, highlight in ipairs(job.highlights or {}) do items[#items + 1] = localize(highlight) end
      if #items == 0 and job.contribution then items[1] = localize(job.contribution) end
      local limit = tonumber(job.start:sub(1, 4)) < cutoff_year and max_old_items or max_items
      if limit > 0 and #items > 0 then
        emit("\\resumeItemListStart")
        for i = 1, math.min(limit, #items) do
          emit("\\resumeItemPlain{" .. escape(items[i]) .. "}")
        end
        emit("\\resumeItemListEnd")
      end
    end
  end
  emit("\\resumeSubHeadingListEnd")
end
