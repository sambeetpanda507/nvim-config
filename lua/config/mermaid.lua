-- GitHub-style mermaid diagram viewer.
--
-- markdown-preview.nvim renders mermaid, but its page is a prebuilt bundle that
-- exposes only CSS injection points, so zoom/pan controls cannot be added to it
-- without patching files that plugin updates overwrite. This builds a separate,
-- self-contained set of HTML files instead.

local M = {}

local DIR = vim.fs.joinpath(vim.fn.stdpath("data"), "mermaid-viewer")
local LIB = vim.fs.joinpath(DIR, "mermaid.min.js")
-- Pinned exactly, not a floating major, so the served file is reproducible.
local CDN = "https://cdn.jsdelivr.net/npm/mermaid@11.4.1/dist/mermaid.min.js"

-- Vendored in this repo so every machine renders with the same audited file
-- and nothing is fetched at runtime. Refresh it with :MermaidVendor.
local VENDORED = vim.fs.joinpath(vim.fn.stdpath("config"), "vendor", "mermaid.min.js")

--- Resolve the mermaid bundle. Returns a path relative to DIR, or the CDN URL.
--- The vendored copy is authoritative: it is re-copied when it differs from the
--- cached one, so a `git pull` that updates the bundle takes effect.
local function ensure_lib()
  local vend, cached = vim.uv.fs_stat(VENDORED), vim.uv.fs_stat(LIB)

  if vend then
    if not cached or cached.size ~= vend.size or cached.mtime.sec < vend.mtime.sec then
      vim.fn.mkdir(DIR, "p")
      vim.uv.fs_copyfile(VENDORED, LIB)
    end
    return "mermaid.min.js"
  end

  if cached then
    return "mermaid.min.js"
  end

  vim.notify(
    "mermaid: no local bundle, loading from CDN.\nRun :MermaidVendor to fetch it into vendor/.",
    vim.log.levels.INFO
  )
  return CDN
end

--- Refresh the vendored bundle from the pinned CDN URL. Only needed when
--- bumping the mermaid version; the result is meant to be committed.
local function vendor()
  vim.fn.mkdir(vim.fs.dirname(VENDORED), "p")
  vim.notify("mermaid: downloading " .. CDN)
  vim.system({ "curl", "-fsSL", "-o", VENDORED, CDN }, { text = true }, function(res)
    vim.schedule(function()
      if res.code == 0 and vim.uv.fs_stat(VENDORED) then
        vim.fn.delete(LIB)
        vim.notify("mermaid: vendored at " .. VENDORED .. "\nReview and commit it.")
      else
        vim.notify("mermaid: download failed: " .. (res.stderr or "?"), vim.log.levels.ERROR)
      end
    end)
  end)
end

--- Collect ```mermaid fenced blocks from a buffer.
--- @return table[] list of { code = string, line = integer, kind = string }
local function collect(bufnr, around_cursor)
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local blocks, open, start, fence = {}, false, nil, nil

  for i, line in ipairs(lines) do
    if open then
      if line:match("^%s*" .. fence .. "`*%s*$") then
        local code = table.concat(vim.list_slice(lines, start + 1, i - 1), "\n")
        if vim.trim(code) ~= "" then
          table.insert(blocks, {
            code = code,
            line = start,
            last = i,
            kind = vim.trim(code):match("^(%a[%w]*)") or "diagram",
          })
        end
        open = false
      end
    else
      local ticks, info = line:match("^%s*(``` *`*)%s*(.*)$")
      if ticks and info:lower():match("^mermaid%f[%W]") then
        open, start, fence = true, i, ticks:gsub("%s", ""):sub(1, 3)
      end
    end
  end

  if around_cursor then
    local cur = vim.api.nvim_win_get_cursor(0)[1]
    for n, b in ipairs(blocks) do
      if cur >= b.line and cur <= b.last then
        b.index = n
        return { b }, n
      end
    end
    return {}, nil
  end

  return blocks, nil
end

-- Pan/zoom shared by the grid and the full-screen page. Zoom anchors on the
-- pointer, the way GitHub's diagram viewer does.
local VIEWER_JS = [==[
function attachPanZoom(stage, pan, readout) {
  let scale = 1, x = 0, y = 0;

  function apply() {
    pan.style.transform = `translate(${x}px, ${y}px) scale(${scale})`;
    if (readout) readout.textContent = Math.round(scale * 100) + '%';
  }
  function zoomAt(cx, cy, factor) {
    const next = Math.min(2000, Math.max(0.05, scale * factor));
    const r = stage.getBoundingClientRect();
    const px = cx - r.left, py = cy - r.top;
    x = px - (px - x) * (next / scale);
    y = py - (py - y) * (next / scale);
    scale = next;
    apply();
  }
  function fit() {
    const svg = pan.querySelector('svg');
    if (!svg) return;
    const bb = svg.getBoundingClientRect();
    const w = bb.width / scale, h = bb.height / scale;
    if (!w || !h) return;
    const r = stage.getBoundingClientRect();
    scale = Math.min((r.width - 32) / w, (r.height - 32) / h, 1);
    x = (r.width - w * scale) / 2;
    y = (r.height - h * scale) / 2;
    apply();
  }

  stage.addEventListener('wheel', e => {
    e.preventDefault();
    zoomAt(e.clientX, e.clientY, e.deltaY < 0 ? 1.12 : 1 / 1.12);
  }, { passive: false });

  let drag = null;
  stage.addEventListener('pointerdown', e => {
    drag = { px: e.clientX, py: e.clientY };
    stage.setPointerCapture(e.pointerId);
    stage.classList.add('grabbing');
  });
  stage.addEventListener('pointermove', e => {
    if (!drag) return;
    x += e.clientX - drag.px;
    y += e.clientY - drag.py;
    drag.px = e.clientX;
    drag.py = e.clientY;
    apply();
  });
  const stop = () => { drag = null; stage.classList.remove('grabbing'); };
  stage.addEventListener('pointerup', stop);
  stage.addEventListener('pointercancel', stop);
  stage.addEventListener('dblclick', fit);

  return {
    fit: fit,
    zoom: f => {
      const r = stage.getBoundingClientRect();
      zoomAt(r.left + r.width / 2, r.top + r.height / 2, f);
    },
  };
}

function initMermaid() {
  mermaid.initialize({
    startOnLoad: false,
    theme: 'dark',
    securityLevel: 'antiscript', // allows <br/>, strips <script>
    maxTextSize: 500000,
    // Wider spacing than mermaid's defaults (50/50). Dense flowcharts with
    // subgraphs otherwise lay out very flat — on a 13-diagram document this
    // took the worst case from a 3.03 to a 2.68 width:height ratio, which
    // stops subgraph titles being overlapped by the boxes beneath them.
    flowchart: { useMaxWidth: false, rankSpacing: 80, nodeSpacing: 80 },
    sequence: { useMaxWidth: false },
    er: { useMaxWidth: false },
  });
}
]==]

local CSS = [==[
:root{--bg:#16161e;--panel:#1a1b26;--border:#2f334d;--fg:#c0caf5;--muted:#565f89;--accent:#7aa2f7;--red:#f7768e}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--fg);
     font:14px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif}
button{background:transparent;border:1px solid var(--border);color:var(--fg);
       border-radius:6px;min-width:30px;height:28px;padding:0 8px;cursor:pointer;
       font-size:13px;line-height:1}
button:hover{border-color:var(--accent);color:var(--accent)}
.zoom{min-width:52px;text-align:center;color:var(--muted);font-size:12px;
      line-height:28px;font-variant-numeric:tabular-nums}
.stage{overflow:hidden;cursor:grab;background:var(--bg);position:relative}
.stage.grabbing{cursor:grabbing}
.pan{transform-origin:0 0;will-change:transform}
.pan svg{display:block;max-width:none!important;height:auto}
.err{padding:16px;color:var(--red);font-family:ui-monospace,Menlo,monospace;
     font-size:12px;white-space:pre-wrap}
]==]

local GRID_HTML = [==[
<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>__TITLE__ — mermaid</title>
<style>
__CSS__
header{position:sticky;top:0;z-index:5;background:var(--panel);
       border-bottom:1px solid var(--border);padding:12px 20px;
       display:flex;align-items:center;gap:12px}
header h1{font-size:14px;font-weight:600;margin:0}
header .count{color:var(--muted);font-size:12px}
header .hint{margin-left:auto;color:var(--muted);font-size:12px}
main{padding:20px;display:flex;flex-direction:column;gap:20px}
.card{background:var(--panel);border:1px solid var(--border);border-radius:8px;overflow:hidden}
.bar{display:flex;align-items:center;gap:6px;padding:8px 12px;border-bottom:1px solid var(--border)}
.bar .label{font-size:12px;color:var(--muted);
            font-family:ui-monospace,SFMono-Regular,Menlo,monospace}
.bar .spacer{flex:1}
.card .stage{height:460px}
</style></head>
<body>
<header>
  <h1>__TITLE__</h1><span class="count" id="count"></span>
  <span class="hint">scroll = zoom · drag = pan · double-click = fit</span>
</header>
<main id="root"></main>
<script src="__LIB__"></script>
<script src="__DATA__"></script>
<script src="viewer.js"></script>
<script>
document.addEventListener('DOMContentLoaded', async () => {
  const root = document.getElementById('root');
  document.getElementById('count').textContent =
    BLOCKS.length + (BLOCKS.length === 1 ? ' diagram' : ' diagrams');

  if (typeof mermaid === 'undefined') {
    root.innerHTML = '<div class="err">mermaid.js failed to load.</div>';
    return;
  }
  initMermaid();

  for (let n = 0; n < BLOCKS.length; n++) {
    const b = BLOCKS[n];
    const card = document.createElement('div');
    card.className = 'card';
    card.innerHTML =
      '<div class="bar">' +
        '<span class="label">#' + (n + 1) + ' · ' + b.kind + ' · line ' + b.line + '</span>' +
        '<span class="spacer"></span>' +
        '<button data-a="out">−</button><span class="zoom">100%</span>' +
        '<button data-a="in">+</button><button data-a="fit">Fit</button>' +
        '<button data-a="full" title="Open full screen in a new tab">⤢</button>' +
      '</div><div class="stage"><div class="pan"></div></div>';
    root.appendChild(card);

    const pan = card.querySelector('.pan');
    try {
      const out = await mermaid.render('m' + n + '_' + Date.now(), b.code);
      pan.innerHTML = out.svg;
    } catch (err) {
      card.querySelector('.stage').outerHTML =
        '<div class="err">' + (err && err.message ? err.message : String(err)) + '</div>';
      continue;
    }

    const ctl = attachPanZoom(card.querySelector('.stage'), pan, card.querySelector('.zoom'));
    card.querySelector('[data-a="in"]').onclick = () => ctl.zoom(1.25);
    card.querySelector('[data-a="out"]').onclick = () => ctl.zoom(1 / 1.25);
    card.querySelector('[data-a="fit"]').onclick = ctl.fit;
    // A real file in this directory, not a blob: Safari and Firefox both
    // treat blob popups inconsistently.
    card.querySelector('[data-a="full"]').onclick =
      () => window.open('__FULL__#' + n, '_blank');
    requestAnimationFrame(ctl.fit);
  }
});
</script></body></html>
]==]

local FULL_HTML = [==[
<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>__TITLE__ — diagram</title>
<style>
__CSS__
html,body{height:100%;overflow:hidden}
#stage{position:fixed;inset:0}
#ui{position:fixed;top:12px;right:12px;z-index:9;display:flex;gap:6px;align-items:center;
    background:#1a1b26e6;padding:6px;border-radius:8px;border:1px solid var(--border)}
#label{position:fixed;top:12px;left:12px;z-index:9;color:var(--muted);font-size:12px;
       font-family:ui-monospace,Menlo,monospace;background:#1a1b26e6;padding:7px 10px;
       border-radius:8px;border:1px solid var(--border)}
</style></head>
<body>
<div id="label"></div>
<div id="ui">
  <button id="out">−</button><span class="zoom" id="z">100%</span>
  <button id="in">+</button><button id="fit">Fit</button>
</div>
<div class="stage" id="stage"><div class="pan" id="pan"></div></div>
<script src="__LIB__"></script>
<script src="__DATA__"></script>
<script src="viewer.js"></script>
<script>
document.addEventListener('DOMContentLoaded', async () => {
  const i = Math.max(0, Math.min(BLOCKS.length - 1,
    parseInt((location.hash || '#0').slice(1), 10) || 0));
  const b = BLOCKS[i];
  const pan = document.getElementById('pan');

  document.getElementById('label').textContent =
    '#' + (i + 1) + ' · ' + b.kind + ' · line ' + b.line;
  document.title = b.kind + ' · line ' + b.line;

  if (typeof mermaid === 'undefined') {
    pan.innerHTML = '<div class="err">mermaid.js failed to load.</div>';
    return;
  }
  initMermaid();

  try {
    const out = await mermaid.render('full_' + Date.now(), b.code);
    pan.innerHTML = out.svg;
  } catch (err) {
    pan.innerHTML = '<div class="err">' +
      (err && err.message ? err.message : String(err)) + '</div>';
    return;
  }

  const ctl = attachPanZoom(document.getElementById('stage'), pan, document.getElementById('z'));
  document.getElementById('in').onclick = () => ctl.zoom(1.25);
  document.getElementById('out').onclick = () => ctl.zoom(1 / 1.25);
  document.getElementById('fit').onclick = ctl.fit;
  requestAnimationFrame(ctl.fit);
  window.addEventListener('hashchange', () => location.reload());
});
</script></body></html>
]==]

local function write(path, text)
  local fd, err = io.open(path, "w")
  if not fd then
    error("mermaid: cannot write " .. path .. ": " .. tostring(err))
  end
  fd:write(text)
  fd:close()
end

--- Escape text that is interpolated into HTML. The filename reaches <title>
--- and <h1>, and a filename is attacker-controllable: a file called
--- `</h1><img src=x onerror=...>.md` would otherwise inject into the page.
local function esc(text)
  return (text:gsub("[&<>\"']", {
    ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&#39;",
  }))
end

--- Substitute __NAME__ placeholders. `raw` names the keys that are trusted
--- markup (our own CSS and generated filenames); everything else is escaped.
local function render(tpl, vars, raw)
  raw = raw or {}
  return (tpl:gsub("__(%u+)__", function(key)
    local v = vars[key]
    if v == nil then
      return "__" .. key .. "__"
    end
    if not raw[key] then
      v = esc(v)
    end
    return (v:gsub("%%", "%%%%"))
  end))
end

--- @param opts? { cursor?: boolean }
function M.preview(opts)
  opts = opts or {}
  local bufnr = vim.api.nvim_get_current_buf()
  local blocks = collect(bufnr, opts.cursor)

  if #blocks == 0 then
    vim.notify(
      opts.cursor and "No mermaid block under the cursor" or "No mermaid blocks in this buffer",
      vim.log.levels.WARN
    )
    return
  end

  vim.fn.mkdir(DIR, "p")
  local lib = ensure_lib()

  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t")
  local title = name ~= "" and name or "[No Name]"
  local slug = ("buf%d"):format(bufnr)
  local data_js, full_html = slug .. "-data.js", slug .. "-full.html"

  local payload = {}
  for _, b in ipairs(blocks) do
    table.insert(payload, { code = b.code, line = b.line, kind = b.kind })
  end

  local vars = { TITLE = title, CSS = CSS, LIB = lib, DATA = data_js, FULL = full_html }
  -- TITLE is the buffer's filename and is escaped; the rest are ours.
  local raw = { CSS = true, LIB = true, DATA = true, FULL = true }

  write(vim.fs.joinpath(DIR, "viewer.js"), VIEWER_JS)
  write(vim.fs.joinpath(DIR, data_js), "const BLOCKS = " .. vim.json.encode(payload) .. ";")
  write(vim.fs.joinpath(DIR, full_html), render(FULL_HTML, vars, raw))

  local grid = vim.fs.joinpath(DIR, slug .. ".html")
  write(grid, render(GRID_HTML, vars, raw))

  vim.ui.open(grid)
  vim.notify(("Opened %d mermaid diagram%s"):format(#blocks, #blocks == 1 and "" or "s"))
end

function M.setup()
  vim.api.nvim_create_user_command("MermaidPreview", function()
    M.preview()
  end, { desc = "Preview all mermaid diagrams in the buffer" })

  vim.api.nvim_create_user_command("MermaidPreviewBlock", function()
    M.preview({ cursor = true })
  end, { desc = "Preview the mermaid diagram under the cursor" })

  vim.api.nvim_create_user_command("MermaidVendor", vendor, {
    desc = "Refresh the vendored mermaid bundle from the pinned CDN URL",
  })

  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("mermaid_viewer", { clear = true }),
    pattern = "markdown",
    callback = function(args)
      local function map(lhs, fn, desc)
        vim.keymap.set("n", lhs, fn, { buffer = args.buf, desc = desc })
      end
      map("<leader>md", function() M.preview() end, "Mermaid: all diagrams")
      map("<leader>mb", function() M.preview({ cursor = true }) end, "Mermaid: block under cursor")
    end,
  })
end

return M
