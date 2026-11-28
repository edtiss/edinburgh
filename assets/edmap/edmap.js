/* edmap.js: the @edtiss interactive map, as one reusable engine.
 *
 * Every map on the site is the same page (maps/<name>.html) pointed at a different
 * JSON file that R writes with edmap_write() in R/edmap.R. No map tiles, no API keys:
 * the data draws the city. Drag to pan, wheel or pinch to zoom, tap for numbers.
 *
 *   EdMap.load("#map", "bus-hotspots.json")      // fetch a config and draw it
 *   EdMap.mount(element, configObject)           // or pass the config directly
 *
 * Add ?embed=1 to the page URL to hide the title block (used inside article pages).
 * Colours are the JCO ramps from edtiss_style.R. @edtiss
 */
(function () {
  "use strict";
  const RAMPS = {
    heat: ["#FFF8E0", "#EFC000", "#CD534C", "#A73030"],
    seq:  ["#F4F8FD", "#7AA6DC", "#0073C2", "#003C67"],
    div:  ["#A73030", "#CD534C", "#F7F7F7", "#7AA6DC", "#003C67"],
    share: ["#0073C2", "#868686", "#CD534C"]          // low = blue, high = red
  };
  const hex = (h) => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
  const lerp = (a, b, t) => a + (b - a) * t;
  const rgb = (c) => "rgb(" + c.map(Math.round).join(",") + ")";
  function ramp(name, t) {
    const r = (RAMPS[name] || RAMPS.heat).map(hex);
    t = Math.max(0, Math.min(1, t)); const s = t * (r.length - 1), i = Math.min(r.length - 2, Math.floor(s)), f = s - i;
    return r[i].map((v, j) => lerp(v, r[i + 1][j], f));
  }
  const esc = (s) => String(s == null ? "" : s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);


  /* ---- map backgrounds -----------------------------------------------------------
   * Standard web-map tiles drawn on the canvas under the data. Pick one with
   * cfg.basemap ("light" default, "streets", "cycling", "dark", "none"); readers can switch
   * with the Background buttons. Tiles come from CARTO (light, dark, streets) and
   * CyclOSM (cycling); both need the attribution shown bottom-right, which is added for you.
   */
  const BASEMAPS = {
    light:   { name: "Light",   dark: false, bg: "#eceae4", url: "https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png", sub: "abcd",
               attr: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors &copy; <a href="https://carto.com/attributions">CARTO</a>' },
    streets: { name: "Streets", dark: false, bg: "#eceae4", url: "https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png", sub: "abcd",
               attr: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors &copy; <a href="https://carto.com/attributions">CARTO</a>' },
    cycling: { name: "Cycling", dark: false, bg: "#f4f2ec", url: "https://{s}.tile-cyclosm.openstreetmap.fr/cyclosm/{z}/{x}/{y}.png", sub: "abc", fade: 0.55,
               attr: '<a href="https://www.cyclosm.org">CyclOSM</a> | Map data &copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors' },
    dark:    { name: "Dark",    dark: true,  bg: "#14171c", url: "https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png", sub: "abcd",
               attr: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors &copy; <a href="https://carto.com/attributions">CARTO</a>' },
    none:    { name: "None",    dark: false, bg: "#f4f5f6", url: null, attr: "" }
  };
  const TILE_CACHE = new Map();
  function createTiles(root, cfg, redraw) {
    const order = cfg.basemaps || ["light", "streets", "cycling", "dark", "none"];
    let id = BASEMAPS[cfg.basemap] ? cfg.basemap : order[0];
    let queued = false;
    const later = () => { if (!queued) { queued = true; requestAnimationFrame(() => { queued = false; redraw(); }); } };
    const api = {
      control: '<div class="group"><span class="lab">Background</span><div class="seg" data-k="basemap">' +
        order.map(k => '<button data-v="' + k + '" aria-pressed="' + (k === id) + '">' + BASEMAPS[k].name + "</button>").join("") + "</div></div>",
      bind() {
        const seg = root.querySelector('[data-k="basemap"]');
        seg.addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return; id = b.dataset.v;
          for (const x of seg.children) x.setAttribute("aria-pressed", x === b); api.apply(); redraw(); });
        api.apply();
      },
      apply() {
        const bm = BASEMAPS[id]; root.classList.toggle("bm-dark", bm.dark);
        let a = root.querySelector(".attr"); if (!a) { a = document.createElement("div"); a.className = "attr"; root.querySelector(".stage").appendChild(a); }
        a.innerHTML = bm.attr;
      },
      dark() { return BASEMAPS[id].dark; },
      draw(ctx, W, H, v) {
        const bm = BASEMAPS[id]; ctx.fillStyle = bm.bg; ctx.fillRect(0, 0, W, H);
        if (!bm.url) return;
        const z = Math.max(9, Math.min(18, Math.round(Math.log2(156543.03 * Math.cos(v.LAT0 * Math.PI / 180) * v.k) + 0.25)));
        const n = Math.pow(2, z), rad = Math.PI / 180;
        const lon0 = v.LON0 + (v.cx - W / 2 / v.k) / v.KX, lon1 = v.LON0 + (v.cx + W / 2 / v.k) / v.KX;
        const lat1 = v.LAT0 - (v.cy - H / 2 / v.k) / v.KY, lat0 = v.LAT0 - (v.cy + H / 2 / v.k) / v.KY;
        const tx = (lon) => (lon + 180) / 360 * n, ty = (lat) => (1 - Math.asinh(Math.tan(lat * rad)) / Math.PI) / 2 * n;
        const x0 = Math.floor(tx(lon0)), x1 = Math.floor(tx(lon1)), y0 = Math.floor(ty(lat1)), y1 = Math.floor(ty(lat0));
        if ((x1 - x0 + 1) * (y1 - y0 + 1) > 120) return;
        const lonOf = (x) => x / n * 360 - 180, latOf = (y) => Math.atan(Math.sinh(Math.PI * (1 - 2 * y / n))) / rad;
        const X = (lon) => W / 2 + ((lon - v.LON0) * v.KX - v.cx) * v.k, Y = (lat) => H / 2 + ((v.LAT0 - lat) * v.KY - v.cy) * v.k;
        ctx.globalAlpha = bm.fade || 1;
        for (let x = x0; x <= x1; x++) for (let y = y0; y <= y1; y++) {
          if (y < 0 || y >= n) continue;
          const xx = ((x % n) + n) % n, key = id + "/" + z + "/" + xx + "/" + y; let im = TILE_CACHE.get(key);
          if (!im) { im = new Image(); im.crossOrigin = "anonymous"; im.onload = later; im.onerror = () => { im.failed = true; };
            im.src = bm.url.replace("{s}", bm.sub[(xx + y) % bm.sub.length]).replace("{z}", z).replace("{x}", xx).replace("{y}", y); TILE_CACHE.set(key, im); }
          if (im.complete && im.naturalWidth && !im.failed) { const ax = X(lonOf(x)), ay = Y(latOf(y)), bx = X(lonOf(x + 1)), by = Y(latOf(y + 1));
            ctx.drawImage(im, ax, ay, bx - ax + 0.6, by - ay + 0.6); }
        }
        ctx.globalAlpha = 1;
      }
    };
    return api;
  }

  function mount(root, cfg) {
    const embed = /[?&]embed=1/.test(location.search) || cfg.embed;
    const V = Object.assign({ label: "Value", unit: "", digits: 1, ramp: "heat", transform: "sqrt", ends: ["Less", "More"] }, cfg.value || {});
    const sets = cfg.sets || Object.keys(cfg.data.values);
    const D = cfg.data, n = D.lat.length;
    const hasShare = Array.isArray(D.share) && cfg.share;
    const SH = Object.assign({ label: "Share", ends: ["Low", "High"], hi: "high", lo: "low", toggle: "Share" }, cfg.share || {});
    const vmax = V.max || Math.max(...sets.flatMap(s => cfg.data.values[s]));
    const fmt = (x) => x == null ? "–" : Number(x).toFixed(V.digits);
    const F = cfg.filter;

    // ---- markup -------------------------------------------------------------
    root.classList.add("edmap"); if (cfg.theme === "light") root.classList.add("light");
    if (/[?&]fill=1/.test(location.search)) root.classList.add("fill");
    const head = embed ? "" :
      "<header><h1>" + esc(cfg.title) + "</h1>" + (cfg.lede ? '<p class="lede">' + cfg.lede + "</p>" : "") + "</header>" +
      (cfg.facts ? '<ul class="facts">' + cfg.facts.map(f => "<li>" + f + "</li>").join("") + "</ul>" : "");
    const setBtns = sets.length > 1 ? '<div class="group"><span class="lab">' + esc(cfg.setsLabel || "Show") + '</span><div class="seg" data-k="set">' +
      sets.map((s, i) => '<button data-v="' + i + '" aria-pressed="' + (i === 0) + '">' + esc(s) + "</button>").join("") + "</div></div>" : "";
    const colBtns = hasShare ? '<div class="group"><span class="lab">Colour by</span><div class="seg" data-k="col">' +
      '<button data-v="value" aria-pressed="true">' + esc(V.toggle || V.label) + '</button><button data-v="share" aria-pressed="false">' + esc(SH.toggle) + "</button></div></div>" : "";
    const filt = F ? '<div class="group"><label class="lab" for="edmin">' + esc(F.label || "Hide below") + '</label><input id="edmin" type="range" min="' + F.min + '" max="' + F.max +
      '" step="' + (F.step || 0.1) + '" value="' + (F.init != null ? F.init : F.min) + '"><span class="val"></span></div>' : "";
    const views = (cfg.views || [{ label: "Fit all", bbox: "all" }]).map((v, i) => '<button class="view" data-view="' + i + '">' + esc(v.label) + "</button>").join("");
    const tiles = createTiles(root, cfg, () => draw());
    root.innerHTML = head + '<div class="controls">' + setBtns + colBtns + filt + tiles.control + "</div>" +
      '<div class="main"><div class="stage"><canvas aria-label="' + esc(cfg.title || "Map") + '. Use the list to browse the top places."></canvas>' +
      '<div class="views">' + views + '</div><div class="zoom"><button data-z="in" aria-label="Zoom in">+</button><button data-z="out" aria-label="Zoom out">&minus;</button></div>' +
      '<div class="legend"></div><div class="tip"></div></div>' +
      '<aside class="side"><div class="detail"></div><h2>' + esc((cfg.rank && cfg.rank.title) || "Top places") + '</h2><ol class="rank"></ol></aside></div>' +
      (cfg.note ? '<p class="note">' + cfg.note + "</p>" : "") +
      '<p class="credit">' + (cfg.source ? "Data: " + cfg.source + "; " : "") + "map by @edtiss</p>";
    const $ = (s) => root.querySelector(s);
    const cv = $("canvas"), ctx = cv.getContext("2d"), stage = $(".stage"), tip = $(".tip");

    // ---- projection: local metres around the data centre ---------------------
    const LAT0 = D.lat.reduce((a, b) => a + b, 0) / n, LON0 = D.lon.reduce((a, b) => a + b, 0) / n;
    const KX = 111320 * Math.cos(LAT0 * Math.PI / 180), KY = 110574;
    const px = (lon) => (lon - LON0) * KX, py = (lat) => (LAT0 - lat) * KY;
    const pts = D.lat.map((lat, i) => ({ i, lat, lon: D.lon[i], x: px(D.lon[i]), y: py(lat),
      v: sets.map(s => D.values[s][i]), share: hasShare ? D.share[i] : null, label: D.label ? D.label[i] : null }));
    const areas = (cfg.areas || []).map(a => ({ name: a.name, v: a.v, rings: a.rings.map(r => r.map(([lo, la]) => [px(lo), py(la)])) }));

    const st = { set: 0, col: "value", min: F ? Number(F.init != null ? F.init : F.min) : -Infinity, sel: -1, hover: -1, cx: 0, cy: 0, k: 0.1 };
    let W = 0, H = 0, dpr = 1;
    const val = (p) => p.v[st.set];
    const tval = (v) => { const t = Math.max(0, v) / vmax; return V.transform === "sqrt" ? Math.sqrt(t) : t; };
    const colour = (p) => st.col === "share" ? rgb(ramp("share", p.share)) : rgb(ramp(V.ramp, tval(val(p))));
    const sz = Object.assign({ min: 2, max: 15, scale: 2.4, fixed: null }, cfg.size || {});
    const zoomF = () => Math.min(1.8, Math.max(0.7, Math.sqrt(st.k / (st.kref || st.k))));
    const radius = (v) => (sz.fixed || Math.max(sz.min, Math.min(sz.max, 1.6 + Math.sqrt(Math.max(0, v) / vmax * 12) * sz.scale))) * zoomF();
    const visible = () => pts.filter(p => val(p) != null && val(p) >= st.min);
    const sx = (x) => W / 2 + (x - st.cx) * st.k, sy = (y) => H / 2 + (y - st.cy) * st.k;
    const isDark = () => tiles.dark();

    function draw() {
      const dark = isDark();
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      tiles.draw(ctx, W, H, { cx: st.cx, cy: st.cy, k: st.k, LON0, LAT0, KX, KY });
      for (const a of areas) {                         // context polygons (wards, zones)
        ctx.beginPath();
        for (const r of a.rings) r.forEach(([x, y], j) => j ? ctx.lineTo(sx(x), sy(y)) : ctx.moveTo(sx(x), sy(y)));
        if (a.v != null) { ctx.fillStyle = rgb(ramp(cfg.areaRamp || V.ramp, tval(a.v))); ctx.globalAlpha = 0.55; ctx.fill("evenodd"); ctx.globalAlpha = 1; }
        ctx.strokeStyle = dark ? "#3a434c" : "#c9ced3"; ctx.lineWidth = 1; ctx.stroke();
      }
      const vis = visible().sort((a, b) => val(a) - val(b));
      ctx.globalAlpha = 0.88;
      for (const p of vis) {
        const x = sx(p.x), y = sy(p.y); if (x < -20 || y < -20 || x > W + 20 || y > H + 20) continue;
        ctx.beginPath(); ctx.arc(x, y, radius(val(p)), 0, 6.2832); ctx.fillStyle = colour(p); ctx.fill();
        ctx.strokeStyle = dark ? "rgba(255,255,255,.25)" : "rgba(0,0,0,.35)"; ctx.lineWidth = 0.7; ctx.stroke();
      }
      ctx.globalAlpha = 1;
      for (const id of [st.sel, st.hover]) {
        if (id < 0) continue; const p = pts[id];
        ctx.beginPath(); ctx.arc(sx(p.x), sy(p.y), radius(val(p)) + 4, 0, 6.2832);
        ctx.strokeStyle = dark ? "#ffffff" : "#1b2127"; ctx.lineWidth = id === st.sel ? 2 : 1; ctx.stroke();
      }
      ctx.font = "11px Inter, system-ui, sans-serif"; ctx.fillStyle = dark ? "#9aa6b1" : "#5d6a75"; ctx.textBaseline = "middle";
      for (const [nm, lat, lon] of (cfg.landmarks || [])) {
        const x = sx(px(lon)), y = sy(py(lat)); if (x < 0 || y < 0 || x > W || y > H) continue;
        ctx.fillRect(x - 1.5, y - 1.5, 3, 3); ctx.fillText(nm, x + 7, y);
      }
    }
    function legend() {
      const el = $(".legend");
      if (st.col === "share") {
        el.innerHTML = "<div>" + esc(SH.label) + '</div><div class="bar" style="background:linear-gradient(90deg,' + [0, .5, 1].map(t => rgb(ramp("share", t))).join(",") +
          ')"></div><div class="ends"><span>' + esc(SH.ends[0]) + "</span><span>" + esc(SH.ends[1]) + "</span></div>";
      } else {
        el.innerHTML = "<div>" + esc(V.label) + '</div><div class="bar" style="background:linear-gradient(90deg,' + [0, .25, .5, .75, 1].map(t => rgb(ramp(V.ramp, t))).join(",") +
          ')"></div><div class="ends"><span>' + esc(V.ends[0]) + "</span><span>" + esc(V.ends[1]) + "</span></div>";
      }
    }
    const where = (p) => p.label ? esc(p.label) : p.lat.toFixed(4) + ", " + p.lon.toFixed(4);
    function detail() {
      const el = $(".detail");
      if (st.sel < 0) { el.innerHTML = '<div class="none">Tap a dot or a name in the list to see its numbers.</div>'; return; }
      const p = pts[st.sel];
      const rows = sets.length > 1 ? sets.map((s, i) => "<tr><td>" + esc(s) + "</td><td>" + fmt(p.v[i]) + " " + esc(V.unit) + "</td></tr>").join("") : "";
      const sh = hasShare ? "<tr><td>" + esc(SH.label) + "</td><td>" + Math.round(p.share * 100) + "%</td></tr>" : "";
      el.innerHTML = (p.label ? '<div class="name">' + esc(p.label) + "</div>" : "") +
        '<div class="big">' + fmt(val(p)) + " " + esc(V.unit) + '</div><div class="sub">' + esc(V.label) + (sets.length > 1 ? ", " + esc(sets[st.set]) : "") + "</div>" +
        (rows || sh ? "<table>" + rows + sh + "</table>" : "") +
        '<div class="sub">' + p.lat.toFixed(4) + ", " + p.lon.toFixed(4) + "</div>";
    }
    function rank() {
      const R = cfg.rank || {}, desc = R.order !== "asc";
      const list = visible().sort((a, b) => desc ? val(b) - val(a) : val(a) - val(b)).slice(0, R.n || 15);
      $(".rank").innerHTML = list.map((p, k) => {
        const cls = hasShare ? (p.share >= 0.5 ? "hi" : "lo") : "";
        const tag = hasShare ? (p.share >= 0.5 ? SH.hi : SH.lo) + " " : "";
        return '<li><button data-i="' + p.i + '"' + (p.i === st.sel ? ' aria-current="true"' : "") + '><span class="rk">' + (k + 1) +
          '</span><span class="nm">' + where(p) + '</span><span class="pill ' + cls + '">' + esc(tag) + fmt(val(p)) + esc(V.short || "") + "</span></button></li>";
      }).join("");
    }
    function refresh() { legend(); rank(); detail(); draw(); }

    function fit(b) {
      const w = Math.max(1, b.x1 - b.x0), h = Math.max(1, b.y1 - b.y0);
      st.k = Math.min(W / w, H / h) * 0.92; st.cx = (b.x0 + b.x1) / 2; st.cy = (b.y0 + b.y1) / 2; draw();
    }
    function fitView(v) {
      if (!v || v.bbox === "all" || !v.bbox) {
        const xs = pts.map(p => p.x), ys = pts.map(p => p.y);
        return fit({ x0: Math.min(...xs), x1: Math.max(...xs), y0: Math.min(...ys), y1: Math.max(...ys) });
      }
      const [w, s, e, nn] = v.bbox; fit({ x0: px(w), x1: px(e), y0: py(nn), y1: py(s) });
    }
    function zoomAt(f, mx, my) {
      const k2 = Math.max(st.k0 / 8, Math.min(st.k0 * 60, st.k * f));
      const wx = st.cx + (mx - W / 2) / st.k, wy = st.cy + (my - H / 2) / st.k;
      st.k = k2; st.cx = wx - (mx - W / 2) / st.k; st.cy = wy - (my - H / 2) / st.k; draw();
    }
    function nearest(mx, my) {
      let best = -1, bd = 14 * 14;
      for (const p of visible()) { const dx = sx(p.x) - mx, dy = sy(p.y) - my, d = dx * dx + dy * dy;
        if (d < bd && (best < 0 || val(p) > val(pts[best]) || d < 4)) { bd = d; best = p.i; } }
      return best;
    }
    function select(i, centre) {
      st.sel = i; if (centre && i >= 0) { st.cx = pts[i].x; st.cy = pts[i].y; if (st.k < st.k0 * 3) st.k = st.k0 * 3; }
      refresh();
    }
    function resize() {
      dpr = Math.min(2, window.devicePixelRatio || 1); W = stage.clientWidth; H = stage.clientHeight;
      cv.width = W * dpr; cv.height = H * dpr; draw();
    }

    // pointer handling: drag to pan, two fingers or wheel to zoom, tap to select
    const ptrs = new Map(); let moved = 0, lastDist = 0;
    cv.addEventListener("pointerdown", e => { cv.setPointerCapture(e.pointerId); ptrs.set(e.pointerId, [e.offsetX, e.offsetY]); moved = 0;
      if (ptrs.size === 2) { const [a, b] = [...ptrs.values()]; lastDist = Math.hypot(a[0] - b[0], a[1] - b[1]); } });
    cv.addEventListener("pointermove", e => {
      const prev = ptrs.get(e.pointerId);
      if (!prev) { const i = nearest(e.offsetX, e.offsetY); if (i !== st.hover) { st.hover = i; draw(); }
        if (i >= 0) { const p = pts[i]; tip.style.display = "block";
          tip.textContent = (p.label ? p.label + ": " : "") + fmt(val(p)) + " " + V.unit + (hasShare ? ", " + Math.round(p.share * 100) + "% " + SH.hi : "");
          tip.style.left = Math.min(W - 200, e.offsetX + 12) + "px"; tip.style.top = Math.max(4, e.offsetY - 30) + "px"; }
        else tip.style.display = "none"; return; }
      ptrs.set(e.pointerId, [e.offsetX, e.offsetY]);
      if (ptrs.size === 2) { const [a, b] = [...ptrs.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]);
        if (lastDist) zoomAt(d / lastDist, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2); lastDist = d; moved += 5; return; }
      const dx = e.offsetX - prev[0], dy = e.offsetY - prev[1]; moved += Math.abs(dx) + Math.abs(dy);
      st.cx -= dx / st.k; st.cy -= dy / st.k; draw();
    });
    cv.addEventListener("pointerup", e => { const was = ptrs.has(e.pointerId); ptrs.delete(e.pointerId); lastDist = 0;
      if (was && ptrs.size === 0 && moved < 6) select(nearest(e.offsetX, e.offsetY), false); });
    cv.addEventListener("pointerleave", () => { tip.style.display = "none"; st.hover = -1; draw(); });
    cv.addEventListener("wheel", e => { e.preventDefault(); zoomAt(e.deltaY < 0 ? 1.25 : 0.8, e.offsetX, e.offsetY); }, { passive: false });
    root.querySelectorAll("[data-z]").forEach(b => b.onclick = () => zoomAt(b.dataset.z === "in" ? 1.4 : 1 / 1.4, W / 2, H / 2));
    root.querySelectorAll("[data-view]").forEach(b => b.onclick = () => fitView(cfg.views[Number(b.dataset.view)]));
    root.querySelectorAll(".seg").forEach(g => g.addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return;
      st[g.dataset.k] = g.dataset.k === "set" ? Number(b.dataset.v) : b.dataset.v;
      for (const x of g.children) x.setAttribute("aria-pressed", x === b); refresh(); }));
    const minEl = $("#edmin");
    if (minEl) { const show = () => { st.min = Number(minEl.value); root.querySelector(".val").textContent = st.min.toFixed(1) + " " + V.unit; };
      show(); minEl.addEventListener("input", () => { show(); refresh(); }); }
    $(".rank").addEventListener("click", e => { const b = e.target.closest("button"); if (b) select(Number(b.dataset.i), true); });

    tiles.bind(); resize(); fitView(null); st.k0 = st.k; fitView((cfg.views || [])[0]); st.kref = st.k;
    new ResizeObserver(resize).observe(stage);
    refresh();
  }

  /* ---- bubbles mode ------------------------------------------------------------
   * For maps where each place has circles drawn at real ground size (metres), several
   * layers per view: e.g. hangars (total demand behind, spaces filled in front, requests
   * dashed). cfg.mode = "bubbles"; cfg.sets = [{name, layers:[{lat, lon, r, fill, alpha,
   * stroke, dash, html}], rank:[{label, tag, lat, lon, html}]}]; cfg.legend = [{colour, label, dash}].
   */
  function mountBubbles(root, cfg) {
    const embed = /[?&]embed=1/.test(location.search) || cfg.embed;
    const sets = cfg.sets;
    root.classList.add("edmap"); if (/[?&]fill=1/.test(location.search)) root.classList.add("fill");
    const head = embed ? "" :
      "<header><h1>" + esc(cfg.title) + "</h1>" + (cfg.lede ? '<p class="lede">' + cfg.lede + "</p>" : "") + "</header>" +
      (cfg.facts ? '<ul class="facts">' + cfg.facts.map(f => "<li>" + f + "</li>").join("") + "</ul>" : "");
    const setBtns = '<div class="group"><span class="lab">' + esc(cfg.setsLabel || "Show") + '</span><div class="seg" data-k="set">' +
      sets.map((s, i) => '<button data-v="' + i + '" aria-pressed="' + (i === 0) + '">' + esc(s.name) + "</button>").join("") + "</div></div>";
    const views = (cfg.views || [{ label: "Fit all", bbox: "all" }]).map((v, i) => '<button class="view" data-view="' + i + '">' + esc(v.label) + "</button>").join("");
    const tiles = createTiles(root, cfg, () => draw());
    root.innerHTML = head + '<div class="controls">' + setBtns + tiles.control + "</div>" +
      '<div class="main"><div class="stage"><canvas aria-label="' + esc(cfg.title || "Map") + '. Use the list to browse the biggest places."></canvas>' +
      '<div class="views">' + views + '</div><div class="zoom"><button data-z="in" aria-label="Zoom in">+</button><button data-z="out" aria-label="Zoom out">&minus;</button></div>' +
      '<div class="legend"></div><div class="tip"></div></div>' +
      '<aside class="side"><div class="detail"></div><h2>' + esc((cfg.rank && cfg.rank.title) || "Biggest places") + '</h2><ol class="rank"></ol></aside></div>' +
      (cfg.note ? '<p class="note">' + cfg.note + "</p>" : "") +
      '<p class="credit">' + (cfg.source ? "Data: " + cfg.source + "; " : "") + "map by @edtiss</p>";
    const $ = (s) => root.querySelector(s);
    const cv = $("canvas"), ctx = cv.getContext("2d"), stage = $(".stage"), tip = $(".tip");
    const all = sets.flatMap(s => s.layers.flatMap(l => l.lat.map((la, i) => [la, l.lon[i]])));
    const LAT0 = all.reduce((a, p) => a + p[0], 0) / all.length, LON0 = all.reduce((a, p) => a + p[1], 0) / all.length;
    const KX = 111320 * Math.cos(LAT0 * Math.PI / 180), KY = 110574;
    const px = (lon) => (lon - LON0) * KX, py = (lat) => (LAT0 - lat) * KY;
    for (const s of sets) for (const l of s.layers) { l.x = l.lon.map(px); l.y = l.lat.map(py); }
    const areas = (cfg.areas || []).map(a => ({ name: a.name, rings: a.rings.map(r => r.map(([lo, la]) => [px(lo), py(la)])) }));
    const st = { set: 0, sel: null, hover: null, cx: 0, cy: 0, k: 0.1 };
    let W = 0, H = 0, dpr = 1;
    const sx = (x) => W / 2 + (x - st.cx) * st.k, sy = (y) => H / 2 + (y - st.cy) * st.k;
    const rpx = (m) => Math.max(2.5, m * st.k);
    function draw() {
      const dark = tiles.dark();
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      tiles.draw(ctx, W, H, { cx: st.cx, cy: st.cy, k: st.k, LON0, LAT0, KX, KY });
      ctx.lineWidth = 1; ctx.strokeStyle = dark ? "#3a434c" : "#c9ced3";
      for (const a of areas) { ctx.beginPath(); for (const r of a.rings) r.forEach(([x, y], j) => j ? ctx.lineTo(sx(x), sy(y)) : ctx.moveTo(sx(x), sy(y))); ctx.stroke(); }
      ctx.font = "11px Inter, system-ui, sans-serif"; ctx.textBaseline = "middle"; ctx.textAlign = "center"; ctx.fillStyle = dark ? "#6f7b86" : "#8a949d";
      if (cfg.areaLabels !== false) for (const a of areas) { if (!a.name) continue; let sxs = 0, sys = 0, n = 0; for (const [x, y] of a.rings[0]) { sxs += x; sys += y; n++; }
        const x = sx(sxs / n), y = sy(sys / n); if (x > 0 && y > 0 && x < W && y < H && st.k > 0.04) ctx.fillText(a.name, x, y); }
      ctx.textAlign = "start";
      for (const l of sets[st.set].layers) {
        for (let i = 0; i < l.lat.length; i++) {
          const x = sx(l.x[i]), y = sy(l.y[i]), r = rpx(l.r[i]); if (x < -r || y < -r || x > W + r || y > H + r) continue;
          ctx.beginPath(); ctx.arc(x, y, r, 0, 6.2832);
          ctx.globalAlpha = l.alpha == null ? 0.8 : l.alpha; ctx.fillStyle = l.fill; ctx.fill(); ctx.globalAlpha = 1;
          if (l.stroke) { ctx.setLineDash(l.dash ? [4, 4] : []); ctx.strokeStyle = l.stroke; ctx.lineWidth = 1.2; ctx.stroke(); ctx.setLineDash([]); }
        }
      }
      for (const h of [st.sel, st.hover]) { if (!h) continue; const l = sets[st.set].layers[h.l];
        ctx.beginPath(); ctx.arc(sx(l.x[h.i]), sy(l.y[h.i]), rpx(l.r[h.i]) + 3, 0, 6.2832);
        ctx.strokeStyle = dark ? "#ffffff" : "#1b2127"; ctx.lineWidth = h === st.sel ? 2 : 1; ctx.stroke(); }
      ctx.font = "11px Inter, system-ui, sans-serif"; ctx.fillStyle = dark ? "#9aa6b1" : "#5d6a75"; ctx.textBaseline = "middle";
      for (const [nm, lat, lon] of (cfg.landmarks || [])) { const x = sx(px(lon)), y = sy(py(lat)); if (x < 0 || y < 0 || x > W || y > H) continue; ctx.fillRect(x - 1.5, y - 1.5, 3, 3); ctx.fillText(nm, x + 7, y); }
    }
    function legend() {
      $(".legend").innerHTML = (cfg.legend || []).map(g => '<div><span class="sw" style="background:' + g.colour + (g.dash ? ";outline:1px dashed " + g.stroke : "") + '"></span>' + esc(g.label) + "</div>").join("");
    }
    function pick(mx, my) {   // the smallest circle under the pointer wins, so inner circles stay clickable
      let best = null, br = Infinity; const L = sets[st.set].layers;
      for (let li = 0; li < L.length; li++) { const l = L[li];
        for (let i = 0; i < l.lat.length; i++) { const dx = sx(l.x[i]) - mx, dy = sy(l.y[i]) - my, r = rpx(l.r[i]) + 3;
          if (dx * dx + dy * dy <= r * r && r < br) { br = r; best = { l: li, i }; } } }
      return best;
    }
    const htmlOf = (h) => sets[st.set].layers[h.l].html[h.i];
    function detail() {
      $(".detail").innerHTML = st.sel ? '<div class="pop">' + htmlOf(st.sel) + "</div>" : '<div class="none">Tap a circle or a name in the list to see its numbers.</div>';
    }
    function rank() {
      const R = sets[st.set].rank || [];
      $(".rank").innerHTML = R.map((p, k) => '<li><button data-k="' + k + '"><span class="rk">' + (k + 1) + '</span><span class="nm">' + esc(p.label) + '</span><span class="pill">' + esc(p.tag) + "</span></button></li>").join("");
    }
    function refresh() { legend(); rank(); detail(); draw(); }
    function fit(b) { const w = Math.max(1, b.x1 - b.x0), h = Math.max(1, b.y1 - b.y0); st.k = Math.min(W / w, H / h) * 0.92; st.cx = (b.x0 + b.x1) / 2; st.cy = (b.y0 + b.y1) / 2; draw(); }
    function fitView(v) {
      if (!v || v.bbox === "all" || !v.bbox) { const xs = [], ys = []; for (const l of sets[0].layers) { xs.push(...l.x); ys.push(...l.y); }
        return fit({ x0: Math.min(...xs), x1: Math.max(...xs), y0: Math.min(...ys), y1: Math.max(...ys) }); }
      const [w, s, e, n] = v.bbox; fit({ x0: px(w), x1: px(e), y0: py(n), y1: py(s) });
    }
    function zoomAt(f, mx, my) { const k2 = Math.max(st.k0 / 8, Math.min(st.k0 * 80, st.k * f));
      const wx = st.cx + (mx - W / 2) / st.k, wy = st.cy + (my - H / 2) / st.k; st.k = k2; st.cx = wx - (mx - W / 2) / st.k; st.cy = wy - (my - H / 2) / st.k; draw(); }
    function resize() { dpr = Math.min(2, window.devicePixelRatio || 1); W = stage.clientWidth; H = stage.clientHeight; cv.width = W * dpr; cv.height = H * dpr; draw(); }
    const ptrs = new Map(); let moved = 0, lastDist = 0;
    cv.addEventListener("pointerdown", e => { cv.setPointerCapture(e.pointerId); ptrs.set(e.pointerId, [e.offsetX, e.offsetY]); moved = 0;
      if (ptrs.size === 2) { const [a, b] = [...ptrs.values()]; lastDist = Math.hypot(a[0] - b[0], a[1] - b[1]); } });
    cv.addEventListener("pointermove", e => {
      const prev = ptrs.get(e.pointerId);
      if (!prev) { const h = pick(e.offsetX, e.offsetY); if ((h && h.l) !== (st.hover && st.hover.l) || (h && h.i) !== (st.hover && st.hover.i)) { st.hover = h; draw(); }
        if (h) { tip.style.display = "block"; tip.innerHTML = sets[st.set].layers[h.l].tip ? esc(sets[st.set].layers[h.l].tip[h.i]) : "";
          if (!tip.innerHTML) tip.style.display = "none"; tip.style.left = Math.min(W - 230, e.offsetX + 12) + "px"; tip.style.top = Math.max(4, e.offsetY - 30) + "px"; }
        else tip.style.display = "none"; return; }
      ptrs.set(e.pointerId, [e.offsetX, e.offsetY]);
      if (ptrs.size === 2) { const [a, b] = [...ptrs.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]); if (lastDist) zoomAt(d / lastDist, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2); lastDist = d; moved += 5; return; }
      const dx = e.offsetX - prev[0], dy = e.offsetY - prev[1]; moved += Math.abs(dx) + Math.abs(dy); st.cx -= dx / st.k; st.cy -= dy / st.k; draw();
    });
    cv.addEventListener("pointerup", e => { const was = ptrs.has(e.pointerId); ptrs.delete(e.pointerId); lastDist = 0;
      if (was && ptrs.size === 0 && moved < 6) { st.sel = pick(e.offsetX, e.offsetY); refresh(); } });
    cv.addEventListener("pointerleave", () => { tip.style.display = "none"; st.hover = null; draw(); });
    cv.addEventListener("wheel", e => { e.preventDefault(); zoomAt(e.deltaY < 0 ? 1.25 : 0.8, e.offsetX, e.offsetY); }, { passive: false });
    root.querySelectorAll("[data-z]").forEach(b => b.onclick = () => zoomAt(b.dataset.z === "in" ? 1.4 : 1 / 1.4, W / 2, H / 2));
    root.querySelectorAll("[data-view]").forEach(b => b.onclick = () => fitView(cfg.views[Number(b.dataset.view)]));
    root.querySelector(".seg").addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return; st.set = Number(b.dataset.v); st.sel = null; st.hover = null;
      for (const x of b.parentNode.children) x.setAttribute("aria-pressed", x === b); refresh(); });
    $(".rank").addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return; const p = sets[st.set].rank[Number(b.dataset.k)];
      st.cx = px(p.lon); st.cy = py(p.lat); if (st.k < st.k0 * 4) st.k = st.k0 * 4;
      // select the layer/circle that this list entry points at
      st.sel = null; const L = sets[st.set].layers; let bd = 1e18;
      for (let li = 0; li < L.length; li++) for (let i = 0; i < L[li].lat.length; i++) { const d = (L[li].x[i] - px(p.lon)) ** 2 + (L[li].y[i] - py(p.lat)) ** 2;
        if (d < bd - 1e-6 || (Math.abs(d - bd) < 1e-6 && L[li].r[i] < L[st.sel.l].r[st.sel.i])) { bd = d; st.sel = { l: li, i }; } }
      refresh(); });
    tiles.bind(); resize(); fitView(null); st.k0 = st.k; fitView((cfg.views || [])[0]);
    new ResizeObserver(resize).observe(stage); refresh();
  }

  function load(sel, url) {
    const el = typeof sel === "string" ? document.querySelector(sel) : sel;
    return fetch(url).then(r => { if (!r.ok) throw new Error(r.status + " " + url); return r.json(); })
      .then(cfg => { if (cfg.title && !document.title) document.title = cfg.title; (cfg.mode === "bubbles" ? mountBubbles : mount)(el, cfg); })
      .catch(err => { el.textContent = "Map data could not be loaded (" + err.message + ")."; });
  }
  window.EdMap = { mount, mountBubbles, load, RAMPS };
})();
