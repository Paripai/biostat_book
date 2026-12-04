-- Filters for the "Your Turn" problems (book only; slides.lua removes
-- these divs from the slides).
--
-- 1. ::: {.answer title="Your Turn 3.1"}
--    The worked solution of a Your Turn problem. It must not sit next to
--    its problem, so that students try the problem first.
--      HTML: a collapsed callout, opened with a click
--      PDF : moved to the next ::: {.solutions-here} marker (one at the
--            end of every chapter, under the heading "Solutions to Your Turn")
--
-- 2. ::: {.workspace lines="8"}
--    Ruled lines to write on, in the PDF only (students can write on the
--    PDF). Nothing in HTML. To drop the writing space from the PDF, make
--    workspace() return {}.
--
-- 3. ::: {.solutions-here}
--    Where the PDF prints the solutions collected since the last marker.

local fmt_pdf = quarto.doc.is_format("pdf")

local pending = {}

local function workspace(div)
  if not fmt_pdf then return {} end
  local n = tonumber(div.attributes["lines"] or "") or 8
  local t = { "\\par\\medskip" }
  for _ = 1, n do
    t[#t + 1] = "\\par\\vspace{0.8cm}\\noindent{\\color{black!30}\\rule{\\linewidth}{0.4pt}}"
  end
  t[#t + 1] = "\\par\\bigskip"
  return pandoc.RawBlock("latex", table.concat(t, "\n"))
end

local function answer(div)
  local title = div.attributes["title"] or "Your Turn"
  if fmt_pdf then
    local blocks = pandoc.List({
      pandoc.Para({ pandoc.Strong(pandoc.Str("Solution: " .. title)) }),
    })
    blocks:extend(div.content)
    pending[#pending + 1] = blocks
    return {}
  end
  return quarto.Callout({
    type = "tip",
    title = "Solution: " .. title,
    collapse = true,
    content = div.content,
  })
end

local function solutions_here()
  if not fmt_pdf or #pending == 0 then return {} end
  local out = pandoc.List({
    pandoc.Header(1, pandoc.Str("Solutions to Your Turn"), pandoc.Attr("", { "unnumbered" })),
  })
  for _, blocks in ipairs(pending) do out:extend(blocks) end
  pending = {}
  return out
end

return {
  {
    Div = function(div)
      if div.classes:includes("workspace") then
        return workspace(div)
      elseif div.classes:includes("answer") then
        return answer(div)
      elseif div.classes:includes("solutions-here") then
        return solutions_here()
      end
    end,
  },
}
