-- Latte (Nette templates) formatting helpers, used by lua/plugins/latte.lua.
--
-- There is no real Latte formatter, so formatting runs in three steps:
--   1. mask:   a tag alone on its line (also one written over several lines)
--              becomes an HTML comment, so Prettier keeps it on its own line
--              and does not join its lines. In other tags, whitespace becomes
--              a placeholder, so Prettier never wraps inside a tag.
--   2. Prettier with the HTML parser lays out the HTML.
--   3. indent: the tags come back, and the content of paired tags that stand
--              on their own line ({if}, {foreach}, {block}, ...) gets one
--              extra indent level.
-- Prettier copies multi-line attribute values (n:class="⏎ … ⏎") as they are, so
-- step 1 stores their lines relative to the attribute line and step 3 puts them
-- back under it. Steps 1 and 3 never touch <script> and <style>. Step 3 never
-- touches <pre> and <textarea> content. If the tags do not pair up, step 3 adds
-- no indentation.
local M = {}

-- U+E000 (Private Use Area). It is not whitespace, so Prettier keeps it inside words.
M.PLACEHOLDER = "\238\128\128"

-- Tags that open a block closed by {/name}.
-- stylua: ignore
local PAIRED_NAMES = {
  "block", "define", "snippet", "snippetArea", "embed", "capture",
  "if", "ifset", "ifchanged", "ifcontent", "switch", "try",
  "foreach", "for", "while", "iterateWhile", "first", "last", "sep",
  "form", "formContext", "formContainer", "spaceless", "translate", "syntax", "cache",
}
local PAIRED = {}
for _, name in ipairs(PAIRED_NAMES) do
  PAIRED[name] = true
end

-- Tags that close the previous branch and open a new one in the same block.
local MIDDLE = { ["else"] = true, ["elseif"] = true, ["elseifset"] = true, ["case"] = true }

-- Elements whose content Latte tags must not be read in.
local RAW = { "script", "style" }
-- Elements whose content must keep its exact whitespace.
local VERBATIM = { "pre", "textarea" }

-- A Latte tag starts with "{" followed by a non-space character. "{*" starts a comment.
local TAG = "{[^%s{}*][^{}]*}"
local TAG_START = "^{[^%s{}*]"

-- How far a tag written over several lines may reach.
local MAX_TAG_LINES = 50

--- Tracks whether a line is inside one of `names` elements.
--- Returns a function(line) -> inside_at_start, inside_at_end.
local function region_tracker(names)
  local open
  return function(line)
    local at_start = open ~= nil
    local lower = line:lower()
    local pos = 1
    while true do
      if open then
        local _, e = lower:find("</" .. open .. "%s*>", pos)
        if not e then
          break
        end
        open, pos = nil, e + 1
      else
        local first_s, first_e, first_name
        for _, name in ipairs(names) do
          local s, e = lower:find("<" .. name .. "[%s>]", pos)
          if not s then
            s, e = lower:find("<" .. name .. "$", pos)
          end
          if s and (not first_s or s < first_s) then
            first_s, first_e, first_name = s, e, name
          end
        end
        if not first_s then
          break
        end
        open, pos = first_name, first_e + 1
      end
    end
    return at_start, open ~= nil
  end
end

--- Tracks HTML start tags across lines, for example a multi-line `<input ...>`.
--- Returns a function(line) -> in_tag_at_start, in_value_at_start, in_value_at_end,
--- where "value" is a quoted attribute value.
local function start_tag_tracker()
  local in_tag, quote = false, nil
  return function(line)
    local tag_start, value_start = in_tag, quote ~= nil
    local i, n = 1, #line
    while i <= n do
      local c = line:sub(i, i)
      if not in_tag then
        if c == "<" and line:sub(i + 1, i + 1):match("%a") then
          in_tag = true
        end
      elseif quote then
        if c == quote then
          quote = nil
        end
      elseif c == '"' or c == "'" then
        quote = c
      elseif c == "{" then
        local close = line:find("}", i + 1, true)
        i = close or n
      elseif c == ">" then
        in_tag = false
      end
      i = i + 1
    end
    return tag_start, value_start, quote ~= nil
  end
end

--- Net count of "{" minus "}", ignoring braces inside Latte/PHP strings.
local function brace_delta(s)
  local d, quote, i = 0, nil, 1
  while i <= #s do
    local c = s:sub(i, i)
    if quote then
      if c == "\\" then
        i = i + 1
      elseif c == quote then
        quote = nil
      end
    elseif c == "'" or c == '"' then
      quote = c
    elseif c == "{" then
      d = d + 1
    elseif c == "}" then
      d = d - 1
    end
    i = i + 1
  end
  return d
end

--- If lines[i] starts a Latte tag that ends on a later line, and that line ends
--- with the tag, returns the index of that line.
local function multiline_tag_end(lines, i)
  local trimmed = vim.trim(lines[i])
  if not trimmed:find(TAG_START) then
    return nil
  end
  local depth = brace_delta(trimmed)
  if depth <= 0 then
    return nil
  end
  for j = i + 1, math.min(#lines, i + MAX_TAG_LINES) do
    depth = depth + brace_delta(lines[j])
    if depth <= 0 then
      return depth == 0 and vim.trim(lines[j]):sub(-1) == "}" and j or nil
    end
  end
end

--- If lines[i] holds only a Latte tag or {* comment *}, possibly continued on the
--- next lines, returns the index of its last line.
local function standalone_end(lines, i)
  local trimmed = vim.trim(lines[i])
  if trimmed:find("^{%*") then
    if trimmed:find("^{%*.-%*}$") then
      return i
    end
    if trimmed:find("%*}") then
      return nil -- "{* a *} {b}" and similar
    end
    for j = i + 1, #lines do
      if lines[j]:find("%*}") then
        return lines[j]:find("%*}%s*$") and j or nil
      end
    end
    return nil
  end
  if trimmed:match("^" .. TAG .. "$") then
    return i
  end
  return multiline_tag_end(lines, i)
end

--- Removes `lead` from the start of `line`, or all indentation if the line is
--- indented less.
local function strip_lead(line, lead)
  if line:sub(1, #lead) == lead then
    return line:sub(#lead + 1)
  end
  return (line:gsub("^%s+", ""))
end

local MARKER = "<!%-%-latte:([%w+/=]+)%-%->"

--- Step 1: hide Latte tags from Prettier.
function M.mask(lines)
  local in_raw = region_tracker(RAW)
  local in_start_tag = start_tag_tracker()
  local out = {}
  local value_lead = "" -- indentation of the line that opened a multi-line attribute value
  local i = 1
  while i <= #lines do
    local line = lines[i]
    local raw_start, raw_end = in_raw(line)
    local tag_start, value_start, value_end = in_start_tag(line)
    local lead = line:match("^%s*")
    local last = not (raw_start or raw_end or tag_start) and standalone_end(lines, i)

    if value_start then
      -- A line of a multi-line attribute value: keep only the indentation
      -- relative to the attribute line. Step 3 adds the new indentation back.
      out[#out + 1] = line:find("%S") and strip_lead(line, value_lead) or ""
    elseif raw_start or raw_end then
      out[#out + 1] = line
    elseif last then
      local block = { vim.trim(line) }
      for k = i + 1, last do
        in_raw(lines[k])
        in_start_tag(lines[k])
        block[#block + 1] = strip_lead(lines[k]:gsub("%s+$", ""), lead)
      end
      out[#out + 1] = lead .. "<!--latte:" .. vim.base64.encode(table.concat(block, "\n")) .. "-->"
      i = last
    else
      out[#out + 1] = (line:gsub(TAG, function(tag)
        return (tag:gsub("[ \t]", M.PLACEHOLDER))
      end))
    end

    if value_end and not value_start then
      value_lead = lead
    end
    i = i + 1
  end
  return out
end

--- Number of "<" and ">" characters. Prettier only moves them around, so a
--- different count means it changed the markup, for example by closing a <div>
--- that a Latte {if}/{else} opens in each branch.
function M.bracket_count(lines)
  local n = 0
  for _, line in ipairs(lines) do
    n = n + select(2, line:gsub("[<>]", ""))
  end
  return n
end

--- Reverses M.mask on Prettier's output (except for attribute values, see M.indent).
function M.unmask(lines)
  local out = {}
  for _, line in ipairs(lines) do
    line = line:gsub(M.PLACEHOLDER, " ")
    local lead, encoded = line:match("^(%s*)" .. MARKER .. "$")
    if encoded then
      local block = vim.split(vim.base64.decode(encoded), "\n", { plain = true })
      out[#out + 1] = lead .. block[1]
      for k = 2, #block do
        out[#out + 1] = block[k] == "" and "" or lead .. block[k]
      end
    else
      -- A marker that shares its line with other content, which Prettier should not produce.
      line = line:gsub(MARKER, function(encoded)
        return vim.base64.decode(encoded)
      end)
      vim.list_extend(out, vim.split(line, "\n", { plain = true }))
    end
  end
  return out
end

--- Classifies a single Latte tag: "open", "close", "middle" or nil.
local function classify(text)
  if not text:match("^" .. TAG .. "$") then
    return nil -- not exactly one tag, e.g. "{if $a}<b>x</b>{/if}" or "{* … *}"
  end
  local slash, name, rest = text:match("^{(/?)([%a_]*)(.-)}$")
  if not slash then
    return nil
  end
  if slash == "/" then
    return "close", name
  end
  if rest:find("/%s*$") then
    return nil -- {block foo /}
  end
  if MIDDLE[name] or (name == "default" and rest:match("^%s*$")) then
    return "middle", name
  end
  if PAIRED[name] or (name == "_" and rest == "") then -- {_}text{/_}, not {_'text'}
    return "open", name
  end
end

--- Step 3: unmask, then indent the content of paired Latte tags.
--- `unit` is one indent level, for example "  " or "\t".
function M.indent(lines, unit)
  lines = M.unmask(lines)
  local in_raw = region_tracker(RAW)
  local in_verbatim = region_tracker(VERBATIM)
  local in_start_tag = start_tag_tracker()
  local in_comment = false

  local stack = {} -- { name = string, structural = bool }
  local depths = {} -- extra indent levels per line, -1 = leave the line alone
  local value_of = {} -- line of a multi-line attribute value -> line that opened it
  local value_open

  local i = 1
  while i <= #lines do
    local line = lines[i]
    local raw_start, raw_end = in_raw(line)
    local verb_start = in_verbatim(line)
    local tag_start, value_start, value_end = in_start_tag(line)
    local last = i

    local depth = 0
    for _, entry in ipairs(stack) do
      if entry.structural then
        depth = depth + 1
      end
    end

    if value_start and value_open then
      value_of[i] = value_open
    else
      -- Remove {* comments *}, which may span several lines.
      local code = line
      if in_comment then
        local e = code:find("%*}")
        if e then
          code, in_comment = code:sub(e + 2), false
        else
          code = ""
        end
      end
      code = code:gsub("{%*.-%*}", "")
      local cs = code:find("{%*")
      if cs then
        code, in_comment = code:sub(1, cs - 1), true
      end

      local skip = raw_start or raw_end or verb_start or tag_start
      local text = vim.trim(code)
      if skip or text ~= vim.trim(line) then
        text = nil -- not a line with only Latte on it
      elseif not text:match("^" .. TAG .. "$") then
        local j = multiline_tag_end(lines, i)
        if j then
          local parts = { text }
          for k = i + 1, j do
            in_raw(lines[k])
            in_verbatim(lines[k])
            in_start_tag(lines[k])
            parts[#parts + 1] = vim.trim(lines[k])
          end
          text, last = table.concat(parts, " "), j
        end
      end

      local kind, name
      if text then
        kind, name = classify(text)
      end

      if kind == "close" or kind == "middle" then
        local top = stack[#stack]
        if kind == "close" and (not top or (name ~= "" and top.name ~= name)) then
          return lines -- tags do not pair up, so leave the indentation alone
        end
        if top and top.structural then
          depth = depth - 1
        end
        if kind == "close" then
          stack[#stack] = nil
        end
      elseif kind == "open" then
        stack[#stack + 1] = { name = name, structural = true }
      elseif not skip then
        -- Paired tags inside a line with other content count, but add no indent.
        for tag in code:gmatch(TAG) do
          local k, n = classify(tag)
          if k == "open" then
            stack[#stack + 1] = { name = n, structural = false }
          elseif k == "close" then
            local top = stack[#stack]
            if not top or (n ~= "" and top.name ~= n) then
              return lines
            end
            stack[#stack] = nil
          end
        end
      end

      if value_end then
        value_open = i
      end
    end

    for k = i, last do
      depths[k] = verb_start and -1 or depth
    end
    i = last + 1
  end

  if #stack > 0 then
    return lines
  end

  local out = {}
  for k, line in ipairs(lines) do
    if value_of[k] then
      out[k] = line == "" and "" or out[value_of[k]]:match("^%s*") .. line
    elseif depths[k] > 0 and line:find("%S") then
      out[k] = unit:rep(depths[k]) .. line
    else
      out[k] = line
    end
  end
  return out
end

return M
