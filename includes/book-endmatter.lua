-- Appends the end-of-page boxes to every HTML page of the book (one filter,
-- no per-chapter edits). Registered under `filters:` in _quarto.yml; the PDF
-- is left untouched.
--
--   * "Dùng cuốn sách này với trợ lý AI của bạn" (use this book with your AI
--     assistant): the Research Methods Library MCP endpoint tagged
--     ?src=book-tidy-finance-vn-vi, a copy button, and Cursor and VS Code
--     install buttons.
--
-- The box sits at the very end of the page so it never pushes chapter content
-- down on phones. Styles are in styles.css (.book-endmatter).

local ENDPOINT = "https://research-methods-mcp.vercel.app/mcp?src=book-tidy-finance-vn-vi"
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

local function ai_box()
  return table.concat({
    '<div class="book-ai-box" role="complementary" aria-label="Dùng cuốn sách này với trợ lý AI của bạn">',
    '<p class="book-endmatter-title">Dùng cuốn sách này với trợ lý AI của bạn</p>',
    '<p>Đặt câu hỏi về cuốn sách này trong Claude, Cursor, VS Code hoặc ChatGPT và nhận câu trả lời có trích dẫn đến đúng mục trong sách.</p>',
    '<p class="book-ai-endpoint"><code>' .. ENDPOINT .. '</code> '
      .. '<button type="button" class="book-ai-copy" data-copy="' .. ENDPOINT .. '">Sao chép</button></p>',
    '<p class="book-ai-install">'
      .. '<a href="' .. CURSOR_INSTALL .. '"><img src="https://cursor.com/deeplink/mcp-install-dark.svg" alt="Thêm vào Cursor" height="24" loading="lazy"></a> '
      .. '<a href="' .. VSCODE_INSTALL .. '"><img src="https://img.shields.io/badge/VS_Code-Install_server-0098FF?logo=visualstudiocode&amp;logoColor=white" alt="Cài đặt trong VS Code" height="24" loading="lazy"></a> '
      .. '<a href="' .. SERVER_SITE .. '">Hướng dẫn cho các trợ lý khác</a></p>',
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
  table.insert(parts, ai_box())

  doc.blocks:insert(pandoc.RawBlock("html",
    '<div class="book-endmatter">\n' .. table.concat(parts, "\n") .. '\n</div>'))
  return doc
end
