-- Filters that adapt the book chapters for revealjs without editing them.

-- 1. The chapters use '---' as visual separators. In revealjs a
--    horizontal rule starts a new slide, which leaves empty slides.
local function drop_rules(blocks)
  return blocks:filter(function(b) return b.t ~= "HorizontalRule" end)
end

-- 2. A level-1 heading becomes a centred section-title slide, and those
--    do not scroll, so long content under it is cut off (e.g. Key
--    Takeaways, Exercises). If a level-1 heading has content directly
--    under it, make it a normal level-2 slide, which scrolls.
local function demote_level1_with_content(blocks)
  for i, b in ipairs(blocks) do
    if b.t == "Header" and b.level == 1 then
      local nxt = blocks[i + 1]
      if nxt and nxt.t ~= "Header" then
        b.level = 2
      end
    end
  end
  return blocks
end

-- 3. Each slide file has a title slide (title, subtitle, author), so the
--    chapter's own first level-1 heading would repeat it. Drop that heading.
local function drop_chapter_title(blocks, meta)
  if meta.title == nil then return blocks end
  for i, b in ipairs(blocks) do
    if b.t == "Header" and b.level == 1 then
      blocks:remove(i)
      break
    end
  end
  return blocks
end

-- 4. Teaching-plan slides. A chapter marks where a quiz or a lab goes with
--      ::: {.quiz steps="Quiz M1 | Lab 1: SPSS, ... | Quiz M2"}
--      :::
--    The div is empty, so the book shows nothing. On the slides it becomes
--    one slide: the first step is the title (what to do now), and the
--    following steps are listed under it with arrows (what comes next).
local function escape_html(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function quiz_slide(div)
  local steps = {}
  for part in (div.attributes["steps"] or ""):gmatch("[^|]+") do
    steps[#steps + 1] = part:match("^%s*(.-)%s*$")
  end
  if #steps == 0 then return {} end
  local out = {
    pandoc.Header(2, pandoc.Str(steps[1]), pandoc.Attr("", { "plan-slide" })),
  }
  if #steps > 1 then
    local h = { '<div class="plan-flow">' }
    for i = 2, #steps do
      h[#h + 1] = '<div class="plan-step"><span class="plan-arrow">&rarr;</span> ' ..
                  escape_html(steps[i]) .. '</div>'
    end
    h[#h + 1] = '</div>'
    out[#out + 1] = pandoc.RawBlock("html", table.concat(h, "\n"))
  end
  return out
end

-- 5. Your Turn (see ../book.lua): the problem stays on the slide so the
--    class can work it with the chalkboard pen; the solution, the PDF
--    writing space and the PDF solutions marker are left out.
local drop_on_slides = { "answer", "workspace", "solutions-here" }

local function expand_quiz_markers(blocks)
  local out = pandoc.List()
  for _, b in ipairs(blocks) do
    local dropped = false
    if b.t == "Div" then
      for _, c in ipairs(drop_on_slides) do
        if b.classes:includes(c) then dropped = true end
      end
    end
    if dropped then
      -- left out
    elseif b.t == "Div" and b.classes:includes("quiz") then
      out:extend(quiz_slide(b))
    else
      out:insert(b)
    end
  end
  return out
end

function Pandoc(doc)
  local blocks = drop_chapter_title(drop_rules(doc.blocks), doc.meta)
  blocks = expand_quiz_markers(blocks)
  doc.blocks = demote_level1_with_content(blocks)
  return doc
end
