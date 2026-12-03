-- Appends the end-of-page boxes to every HTML page of the book (one filter,
-- no per-chapter edits). Registered under `filters:` in _quarto.yml; the PDF
-- is left untouched. In page order:
--
--   * "Nội dung liên quan trong các sách khác" (related in other books): at
--     most three links (includes/related-books.json): this chapter in the
--     English edition, then up to two chapters of the author's other books
--     that match it. Plain URLs, never UTM tags: links between the book sites
--     are counted as referrals by host.
--   * "Trích dẫn mục này" (cite this section): APA and BibTeX for the chapter,
--     with its title and URL (the book itself on the home page), from the
--     book's entry in research-methods-mcp/sources.yml.
--   * "Dùng cuốn sách này với trợ lý AI của bạn" (use this book with your AI
--     assistant): the Research Methods Library MCP endpoint tagged
--     ?src=book-tidy-finance-vn-vi, a copy button, Cursor and VS Code install
--     buttons, and collapsed steps for the other assistants.
--
-- The boxes sit at the very end of the page so they never push chapter content
-- down on phones. Styles are in styles.css (.book-endmatter).

-- Citation fields, as in research-methods-mcp/sources.yml (id tidy_finance_vn_vi).
local SITE = "https://mikenguyen13.github.io/tidy_finance_vn_vi/"
local BOOK_TITLE = "Tài Chính Ứng Dụng với Python"
local BOOK_KEY = "Nguyen2026TaiChinh"
local AUTHOR_APA = "Nguyen, M."
local AUTHOR_BIB = "Nguyen, Mike"
local YEAR = "2026"

local SRC_ID = "book-tidy-finance-vn-vi"
local ENDPOINT = "https://research-methods-mcp.vercel.app/mcp?src=" .. SRC_ID
local SERVER_SITE = "https://research-methods-mcp.vercel.app/"
-- Install links in the format of the research-methods-mcp README, with this
-- book's tagged endpoint: Cursor takes base64 JSON, VS Code URL-encoded JSON.
local CURSOR_INSTALL = "https://cursor.com/en/install-mcp?name=research-methods&config="
  .. "eyJ1cmwiOiJodHRwczovL3Jlc2VhcmNoLW1ldGhvZHMtbWNwLnZlcmNlbC5hcHAvbWNwP3NyYz1ib29rLXRpZHktZmluYW5jZS12bi12aSJ9"
local VSCODE_INSTALL = "https://insiders.vscode.dev/redirect/mcp/install?name=research-methods&config="
  .. "%7B%22type%22%3A%22http%22%2C%22url%22%3A%22https%3A%2F%2Fresearch-methods-mcp.vercel.app"
  .. "%2Fmcp%3Fsrc%3Dbook-tidy-finance-vn-vi%22%7D"

-- Pages that get no end matter.
local SKIP = { references = true }

local function page_stem()
  local path = quarto.doc.input_file or ""
  local name = path:match("([^/\\]+)$") or path
  return (name:gsub("%.qmd$", ""))
end

local function page_url(base, stem)
  if stem == "index" then return base end
  return base .. stem .. ".html"
end

local function esc(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end

local function bib_esc(s)
  return (s:gsub("([&%%#_])", "\\%1"))
end

-- Chapter title: the YAML title if there is one, else the first level-1 heading,
-- without the chapter number Quarto puts in front ("15&nbsp; Ước lượng beta").
local function strip_number(s)
  s = s:gsub("^[%d%.]+\xC2\xA0%s*", "")
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function chapter_title(doc)
  if doc.meta.title then return strip_number(pandoc.utils.stringify(doc.meta.title)) end
  for _, b in ipairs(doc.blocks) do
    if b.t == "Header" and b.level == 1 then return strip_number(pandoc.utils.stringify(b.content)) end
  end
  return nil
end

local related_cache
local function related_for(stem)
  if related_cache == nil then
    related_cache = {}
    local dir = pandoc.path.directory(PANDOC_SCRIPT_FILE)
    local fh = io.open(pandoc.path.join({ dir, "related-books.json" }), "r")
    if fh then
      related_cache = quarto.json.decode(fh:read("a"))
      fh:close()
    end
  end
  return related_cache[stem] or {}
end

-- Every target is in English, so each link carries hreflang/lang="en".
local function related_box(stem)
  local items = {}
  for i, r in ipairs(related_for(stem)) do
    if i > 3 then break end
    local note = r.english_edition and " (bản tiếng Anh)" or ""
    local link = '<a href="' .. esc(r.url) .. '" hreflang="en">'
    if r.title == r.book then
      -- A whole book (the English edition on the home page): name it once.
      link = link .. '<em lang="en">' .. esc(r.book) .. '</em></a>'
    else
      link = link .. '<span lang="en">' .. esc(r.title) .. '</span></a>, <em lang="en">' .. esc(r.book) .. '</em>'
    end
    table.insert(items, '<li>' .. link .. note .. '</li>')
  end
  if #items == 0 then return nil end
  return table.concat({
    '<div class="book-related" role="navigation" aria-label="Nội dung liên quan trong các sách khác">',
    '<p class="book-endmatter-title">Nội dung liên quan trong các sách khác</p>',
    '<ul>' .. table.concat(items) .. '</ul>',
    '</div>',
  }, "\n")
end

-- APA 7 as written in Vietnamese ("Trong" where English has "In"); the BibTeX
-- entry keeps the standard field names.
local function cite_box(stem, title)
  local url = page_url(SITE, stem)
  local heading, apa, bib
  if stem == "index" or title == nil then
    heading = "Trích dẫn cuốn sách này"
    apa = AUTHOR_APA .. " (" .. YEAR .. "). <em>" .. esc(BOOK_TITLE) .. "</em>. "
      .. '<a href="' .. SITE .. '">' .. SITE .. '</a>'
    bib = "@book{" .. BOOK_KEY .. ",\n"
      .. "  author = {" .. AUTHOR_BIB .. "},\n"
      .. "  title  = {" .. bib_esc(BOOK_TITLE) .. "},\n"
      .. "  year   = {" .. YEAR .. "},\n"
      .. "  url    = {" .. SITE .. "}\n}"
  else
    heading = "Trích dẫn mục này"
    local key = BOOK_KEY .. "_" .. (stem:gsub("^%d+_", ""))
    apa = AUTHOR_APA .. " (" .. YEAR .. "). " .. esc(title) .. ". Trong <em>" .. esc(BOOK_TITLE)
      .. "</em>. " .. '<a href="' .. url .. '">' .. url .. '</a>'
    bib = "@inbook{" .. key .. ",\n"
      .. "  author  = {" .. AUTHOR_BIB .. "},\n"
      .. "  title   = {" .. bib_esc(BOOK_TITLE) .. "},\n"
      .. "  chapter = {" .. bib_esc(title) .. "},\n"
      .. "  year    = {" .. YEAR .. "},\n"
      .. "  url     = {" .. url .. "}\n}"
  end
  return table.concat({
    '<div class="book-cite" role="region" aria-label="' .. heading .. '">',
    '<p class="book-endmatter-title">' .. heading .. '</p>',
    '<p class="book-cite-apa">' .. apa .. '</p>',
    '<details><summary>BibTeX</summary><pre class="book-cite-bibtex">' .. esc(bib) .. '</pre></details>',
    '</div>',
  }, "\n")
end

local function ai_box()
  return table.concat({
    '<div class="book-ai-box" role="complementary" aria-label="Dùng cuốn sách này với trợ lý AI của bạn">',
    '<p class="book-endmatter-title">Dùng cuốn sách này với trợ lý AI của bạn</p>',
    '<p>Đặt câu hỏi về cuốn sách này trong Claude, ChatGPT, Gemini, Copilot, Cursor hoặc bất kỳ trợ lý nào hỗ trợ MCP và nhận câu trả lời có trích dẫn đến đúng mục trong sách.</p>',
    '<p class="book-ai-endpoint"><code>' .. ENDPOINT .. '</code> '
      .. '<button type="button" class="book-ai-copy" data-copy="' .. ENDPOINT .. '">Sao chép</button></p>',
    '<p class="book-ai-install">'
      .. '<a href="' .. CURSOR_INSTALL .. '"><img src="https://cursor.com/deeplink/mcp-install-dark.svg" alt="Thêm vào Cursor" height="24" loading="lazy"></a> '
      .. '<a href="' .. VSCODE_INSTALL .. '"><img src="https://img.shields.io/badge/VS_Code-Install_server-0098FF?logo=visualstudiocode&amp;logoColor=white" alt="Cài đặt trong VS Code" height="24" loading="lazy"></a></p>',
    -- Steps for the other assistants, collapsed so the box stays small. Menu
    -- names and commands stay in English, as the apps show them.
    '<details class="book-ai-more"><summary>Thiết lập trong Claude, ChatGPT, Gemini và các trợ lý khác</summary>',
    '<ul>',
    '<li><strong>Claude</strong> (web, máy tính và thiết bị di động): Settings → Connectors → Add custom connector; dán địa chỉ ở trên.</li>',
    '<li><strong>ChatGPT</strong> (web, gói trả phí): Settings → Apps → Advanced: bật developer mode, sau đó tạo một connector với địa chỉ ở trên và không xác thực (no authentication).</li>',
    '<li><strong>Gemini</strong> (gemini.google.com): Settings → Connectors → Custom; dán địa chỉ ở trên.</li>',
    '<li><strong>Le Chat, Perplexity, Copilot Studio</strong>: thêm một custom MCP connector với địa chỉ ở trên và không xác thực (no authentication).</li>',
    '<li><strong>Claude Code</strong>: <code>claude mcp add --transport http research-methods &quot;' .. ENDPOINT .. '&quot;</code></li>',
    '<li><strong>Gemini CLI</strong>: <code>gemini mcp add --transport http research-methods &quot;' .. ENDPOINT .. '&quot;</code></li>',
    '<li><strong>Codex</strong>: <code>codex mcp add research-methods --url &quot;' .. ENDPOINT .. '&quot;</code></li>',
    '</ul>',
    '<p><a href="' .. SERVER_SITE .. '?src=' .. SRC_ID .. '#setup">Windsurf, Zed và mọi trợ lý khác</a></p>',
    '</details>',
    '</div>',
    '<script>',
    'document.addEventListener("click", function (e) {',
    '  var b = e.target.closest && e.target.closest(".book-ai-copy");',
    '  if (!b || !navigator.clipboard) return;',
    '  navigator.clipboard.writeText(b.getAttribute("data-copy")).then(function () {',
    '    b.textContent = "Đã sao chép";',
    '    setTimeout(function () { b.textContent = "Sao chép"; }, 1500);',
    '  });',
    '});',
    '</script>',
  }, "\n")
end

function Pandoc(doc)
  if not quarto.doc.is_format("html") then return nil end
  local stem = page_stem()
  if SKIP[stem] then return nil end

  local parts = {}
  local related = related_box(stem)
  if related then table.insert(parts, related) end
  table.insert(parts, cite_box(stem, chapter_title(doc)))
  table.insert(parts, ai_box())

  doc.blocks:insert(pandoc.RawBlock("html",
    '<div class="book-endmatter">\n' .. table.concat(parts, "\n") .. '\n</div>'))
  return doc
end
