/* edmap.js: the interactive map used on every page of this site.
 *
 * Leaflet does the mapping (smooth zoom, sharp tiles, popups); this file adds the panel
 * around it: view and year switches, a colour legend, a ranked list and a details box.
 * R writes a small JSON file per map (see R/edmap.R) and every map page is the same HTML
 * stub pointed at it:
 *
 *   EdMap.load("#map", "hangars.json")
 *
 * Three kinds of map, chosen by cfg.mode:
 *   dots     one dot per place sized and coloured by a value (cfg.data)
 *   bubbles  circles drawn at real ground size, several layers per view (cfg.sets)
 *   zones    areas filled by the group they belong to (cfg.zones, cfg.areas)
 *
 * Page options: ?embed=1 hides the title block, ?fill=1 makes the map fill the window,
 * ?theme=dark|light sets the look (otherwise it follows the reader's system setting).
 */
(function () {
  "use strict";
  const esc = (s) => String(s == null ? "" : s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);
  const lerp = (a, b, t) => a + (b - a) * t;
  const hex = (h) => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
  const rgb = (c) => "rgb(" + c.map(Math.round).join(",") + ")";
  const RAMPS = {
    heat:  ["#FFFFFF", ED.pal.yellow, ED.pal.maroon, ED.pal.purple],
    seq:   ["#FFFFFF", ED.pal.blue],
    div:   [ED.pal.maroon, "#F7F7F7", ED.pal.blue],
    share: [ED.pal.blue, ED.pal.yellow, ED.pal.maroon]
  };
  function ramp(name, t) {
    const r = (RAMPS[name] || RAMPS.heat).map(hex);
    t = Math.max(0, Math.min(1, t)); const s = t * (r.length - 1), i = Math.min(r.length - 2, Math.floor(s)), f = s - i;
    return r[i].map((v, j) => lerp(v, r[i + 1][j], f));
  }

  /* ---- background ----------------------------------------------------------------
   * One plain base map on every map: Esri's light grey map, or its dark grey map when the
   * reader uses dark mode, with Esri's matching street-name layer on top. No picker.
   * Keyless tiles checked in Nov 2026 (CARTO's free tiles now show "API key required", and
   * OpenStreetMap's own server refuses some sites). If Esri's tiles fail to load, the map
   * quietly switches to greyed-out OpenStreetMap tiles. cfg.basemap = "none" draws no tiles;
   * any other value (older JSON files say "light", "cycling" ...) means the default. */
  const OSM = '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors';
  const ESRI = "Tiles &copy; Esri, HERE, Garmin, " + OSM;
  const ESRI_URL = "https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_{v}/MapServer/tile/{z}/{y}/{x}";
  const BASEMAPS = {
    light:      { dark: false, bg: "#e8e8e6", url: ESRI_URL.replace("{v}", "Light_Gray_Base"), labels: ESRI_URL.replace("{v}", "Light_Gray_Reference"),
                  attr: ESRI, maxNative: 16, backup: "lightBackup" },
    dark:       { dark: true,  bg: "#242424", url: ESRI_URL.replace("{v}", "Dark_Gray_Base"), labels: ESRI_URL.replace("{v}", "Dark_Gray_Reference"),
                  attr: ESRI, maxNative: 16, backup: "darkBackup" },
    lightBackup:{ dark: false, bg: "#e8e8e6", url: "https://tile.openstreetmap.org/{z}/{x}/{y}.png", attr: OSM, cls: "edmap-tiles-grey" },
    darkBackup: { dark: true,  bg: "#242424", url: "https://tile.openstreetmap.org/{z}/{x}/{y}.png", attr: OSM, cls: "edmap-tiles-dark" },
    none:       { dark: false, bg: "#f4f5f6", url: null, attr: "" }
  };
  // plainBase(map, el).show("light" | "dark" | "none"): puts the base map on a Leaflet map.
  // Also used on its own by hand-built maps (maps/powderhall.html).
  function plainBase(map, el) {
    const layers = {}; let current = null, backup = false, want = "light";
    function layer(k) {
      const bm = BASEMAPS[k]; if (!bm.url) return null;
      if (layers[k]) return layers[k];
      const opt = { subdomains: bm.sub || "abc", maxZoom: 19, maxNativeZoom: bm.maxNative || 19, detectRetina: false };
      const t = L.tileLayer(bm.url, Object.assign({ attribution: bm.attr, className: bm.cls || "" }, opt));
      if (bm.backup) {               // several failed tiles and none loaded: use the backup tiles from now on
        let ok = 0, bad = 0;
        t.on("tileload", () => ok++);
        t.on("tileerror", () => { if (++bad >= 4 && ok === 0 && !backup) { backup = true; show(want); } });
      }
      // street and place names drawn as a separate layer above the base
      return (layers[k] = bm.labels ? L.layerGroup([t, L.tileLayer(bm.labels, opt)]) : t);
    }
    function show(k) {
      want = BASEMAPS[k] ? k : "light"; const bm = BASEMAPS[want];
      if (current) map.removeLayer(current);
      current = layer(backup && bm.backup ? bm.backup : want); if (current) current.addTo(map);
      if (el) el.style.background = bm.bg;
    }
    return { show };
  }
  // dark between sunset and sunrise in Edinburgh (assets/sun.js), whatever the device is set to
  const systemDark = () => window.edSun ? window.edSun.isNight() : false;
  // "Full screen": the page around the map makes the frame fill the window and tells the map
  window.addEventListener("message", e => {
    if (!e.data || typeof e.data.edmapMax !== "boolean") return;
    document.body.classList.toggle("max", e.data.edmapMax);
    setTimeout(() => window.dispatchEvent(new Event("resize")), 60);
  });
  window.addEventListener("keydown", e => { if (e.key === "Escape" && window.parent !== window) window.parent.postMessage({ edmapClose: true }, "*"); });
  const urlTheme = () => { const m = /[?&]theme=(dark|light)/.exec(location.search); return m ? m[1] : null; };

  /* ---- the shared shell: markup, Leaflet map, basemap and theme switching --------- */
  function shell(root, cfg, extra) {
    const embed = /[?&]embed=1/.test(location.search) || cfg.embed;
    root.classList.add("edmap");
    if (/[?&]fill=1/.test(location.search)) root.classList.add("fill");
    const head = embed ? "" :
      "<header><h1>" + esc(cfg.title) + "</h1>" + (cfg.lede ? '<p class="lede">' + cfg.lede + "</p>" : "") + "</header>" +
      (cfg.facts && cfg.facts.length ? '<ul class="facts">' + cfg.facts.map(f => "<li>" + f + "</li>").join("") + "</ul>" : "");
    const noTiles = cfg.basemap === "none";
    const initialDark = (urlTheme() || (systemDark() ? "dark" : "light")) === "dark";
    let id = noTiles ? "none" : (initialDark ? "dark" : "light");
    const views = (cfg.views || [{ label: "Fit all", bbox: "all" }]).map((v, i) => '<button class="view" data-view="' + i + '">' + esc(v.label) + "</button>").join("");
    root.innerHTML = head + '<div class="controls">' + extra.controls + "</div>" + '<p class="levelintro"></p>' +
      '<div class="main"><div class="stage"><div class="lmap"></div><div class="views">' + views + '</div><div class="legend"></div></div>' +
      '<aside class="side"><div class="detail"></div><h2>' + esc((cfg.rank && cfg.rank.title) || "Top places") + '</h2><ol class="rank"></ol></aside></div>' +
      '<section class="stories"></section>' +
      (cfg.note ? '<p class="note">' + cfg.note + "</p>" : "") +
      '<p class="credit">' + (cfg.source ? "Data: " + cfg.source + "; " : "") + "map by @edtiss</p>";

    const el = root.querySelector(".lmap");
    const map = L.map(el, { preferCanvas: true, zoomControl: false, zoomSnap: 0.25, zoomDelta: 0.5, wheelPxPerZoomLevel: 100, minZoom: cfg.minZoom || 9, maxZoom: 19, worldCopyJump: true });
    L.control.zoom({ position: "topright" }).addTo(map);
    map.attributionControl.setPrefix(false);
    map.createPane("edmapData").style.zIndex = 450;
    const base = plainBase(map, el);
    function setBase(k) {
      id = k; base.show(k); root.classList.toggle("bm-dark", BASEMAPS[k].dark);
    }
    function setTheme(t) {          // the map follows the reader's system setting, or the site's own switch
      root.classList.toggle("ui-dark", t === "dark"); document.body.classList.toggle("ui-dark", t === "dark");
      if (!noTiles) setBase(t === "dark" ? "dark" : "light");
    }
    window.addEventListener("message", e => { if (e.data && e.data.edmapTheme && !urlTheme()) setTheme(e.data.edmapTheme); });
    if (window.matchMedia) window.matchMedia("(prefers-color-scheme: dark)").addEventListener("change", e => { if (!urlTheme() && !/[?&]embed=1/.test(location.search)) setTheme(e.matches ? "dark" : "light"); });
    root.classList.toggle("ui-dark", initialDark); document.body.classList.toggle("ui-dark", initialDark);
    setBase(id);
    // Zone maps carry text above and stories below, so they are taller than a screen: tell the page around an embedded
    // one how tall it is (assets/edmap-frames.html sizes the frame to match), so there is no scroll bar inside it.
    // On a phone every map page does the same, so there is one thing to scroll; a filling map goes back to the window height when wide.
    if (window.parent !== window) {
      const fills = root.classList.contains("fill"), narrow = window.matchMedia("(max-width: 820px)");
      const tell = () => {
        if (document.body.classList.contains("max")) return;
        if (fills && !narrow.matches) window.parent.postMessage({ edmapFill: true }, "*");
        else if (fills || cfg.mode === "zones") window.parent.postMessage({ edmapHeight: Math.ceil(root.getBoundingClientRect().bottom + window.scrollY) + 8, edmapPhone: fills }, "*");
      };
      new ResizeObserver(tell).observe(root); narrow.addEventListener("change", tell);
    }
    // ask the page around an embedded map which way its light/dark switch is set
    if (window.parent !== window) window.parent.postMessage({ edmapReady: true }, "*");

    function fitTo(b, animate) { map.fitBounds(b, { padding: [24, 24], animate: !!animate, maxZoom: 17 }); }
    function fitView(v, allBounds, animate) {
      if (!v || v.bbox === "all" || !v.bbox) return fitTo(allBounds, animate);
      const [w, s, e, n] = v.bbox; fitTo([[s, w], [n, e]], animate);
    }
    root.querySelectorAll("[data-view]").forEach(b => b.onclick = () => fitView(cfg.views[Number(b.dataset.view)], extra.bounds, true));

    // outlines (wards, zones) and place names
    const areaLayer = L.layerGroup().addTo(map);
    for (const a of (cfg.areas || [])) {
      const rings = a.rings.map(r => r.map(([lo, la]) => [la, lo]));
      areaLayer.addLayer(L.polygon(rings, { pane: "edmapData", color: "#6b7580", weight: 1, opacity: 0.45, dashArray: "2,4", fill: false, interactive: false }));
    }
    for (const [nm, lat, lon] of (cfg.landmarks || []))
      L.circleMarker([lat, lon], { pane: "edmapData", radius: 3, color: "#444", weight: 1, fillColor: "#fff", fillOpacity: 1, interactive: false })
        .bindTooltip(nm, { permanent: true, direction: "right", className: "edmap-label", offset: [4, 0] }).addTo(areaLayer);

    fitView((cfg.views || [])[0], extra.bounds, false);
    new ResizeObserver(() => map.invalidateSize()).observe(root.querySelector(".stage"));
    return { map, fitView: (i) => fitView((cfg.views || [])[i || 0], extra.bounds, true), L, theme: setTheme, isDark: () => BASEMAPS[id].dark, q: (s) => root.querySelector(s) };
  }

  /* ---- dots: one marker per place --------------------------------------------- */
  function mountDots(root, cfg) {
    const V = Object.assign({ label: "Value", unit: "", digits: 1, ramp: "heat", transform: "sqrt", ends: ["Less", "More"] }, cfg.value || {});
    const D = cfg.data, n = D.lat.length, sets = cfg.sets || Object.keys(D.values);
    const hasShare = Array.isArray(D.share) && cfg.share;
    const SH = Object.assign({ label: "Share", ends: ["Low", "High"], hi: "high", lo: "low", toggle: "Share" }, cfg.share || {});
    const vmax = V.max || Math.max(...sets.flatMap(s => D.values[s]));
    const fmt = (x) => x == null ? "–" : Number(x).toFixed(V.digits);
    const F = cfg.filter;
    const pts = D.lat.map((lat, i) => ({ i, lat, lon: D.lon[i], v: sets.map(s => D.values[s][i]), share: hasShare ? D.share[i] : null, label: D.label ? D.label[i] : null }));
    const st = { set: 0, col: "value", min: F ? Number(F.init != null ? F.init : F.min) : -Infinity, sel: -1 };
    const val = (p) => p.v[st.set];
    const tval = (v) => { const t = Math.max(0, v) / vmax; return V.transform === "sqrt" ? Math.sqrt(t) : t; };
    const colour = (p) => st.col === "share" ? rgb(ramp("share", p.share)) : rgb(ramp(V.ramp, tval(val(p))));
    const sz = Object.assign({ min: 2, max: 15, scale: 2.4 }, cfg.size || {});
    let zref = 12;
    const zoomF = (z) => Math.min(1.8, Math.max(0.7, Math.pow(2, (z - zref) / 2)));
    const radius = (v, z) => Math.max(sz.min, Math.min(sz.max, 1.6 + Math.sqrt(Math.max(0, v) / vmax * 12) * sz.scale)) * zoomF(z);
    const where = (p) => p.label ? esc(p.label) : p.lat.toFixed(4) + ", " + p.lon.toFixed(4);

    const setBtns = sets.length > 1 ? '<div class="group"><span class="lab">' + esc(cfg.setsLabel || "Show") + '</span><div class="seg" data-k="set">' +
      sets.map((s, i) => '<button data-v="' + i + '" aria-pressed="' + (i === 0) + '">' + esc(s) + "</button>").join("") + "</div></div>" : "";
    const colBtns = hasShare ? '<div class="group"><span class="lab">Colour by</span><div class="seg" data-k="col">' +
      '<button data-v="value" aria-pressed="true">' + esc(V.toggle || V.label) + '</button><button data-v="share" aria-pressed="false">' + esc(SH.toggle) + "</button></div></div>" : "";
    const filt = F ? '<div class="group"><label class="lab" for="edmin">' + esc(F.label || "Hide below") + '</label><input id="edmin" type="range" min="' + F.min + '" max="' + F.max +
      '" step="' + (F.step || 0.1) + '" value="' + (F.init != null ? F.init : F.min) + '"><span class="val"></span></div>' : "";
    const bounds = L.latLngBounds(pts.map(p => [p.lat, p.lon]));
    const S = shell(root, cfg, { controls: setBtns + colBtns + filt, bounds });
    const map = S.map, group = L.layerGroup().addTo(map), $ = S.q;
    let ring = null, markers = [];
    zref = map.getZoom();

    function legend() {
      const grad = (name, ts) => "linear-gradient(90deg," + ts.map(t => rgb(ramp(name, t))).join(",") + ")";
      $(".legend").innerHTML = st.col === "share"
        ? "<div>" + esc(SH.label) + '</div><div class="bar" style="background:' + grad("share", [0, .5, 1]) + '"></div><div class="ends"><span>' + esc(SH.ends[0]) + "</span><span>" + esc(SH.ends[1]) + "</span></div>"
        : "<div>" + esc(V.label) + '</div><div class="bar" style="background:' + grad(V.ramp, [0, .25, .5, .75, 1]) + '"></div><div class="ends"><span>' + esc(V.ends[0]) + "</span><span>" + esc(V.ends[1]) + "</span></div>";
    }
    function build() {
      group.clearLayers(); markers = [];
      const vis = pts.filter(p => val(p) != null && val(p) >= st.min).sort((a, b) => val(a) - val(b));
      const z = map.getZoom(), dark = S.isDark();
      for (const p of vis) {
        const m = L.circleMarker([p.lat, p.lon], { pane: "edmapData", radius: radius(val(p), z), color: dark ? "rgba(255,255,255,.35)" : "rgba(0,0,0,.35)", weight: 0.7, fillColor: colour(p), fillOpacity: 0.88 });
        m.bindTooltip((p.label ? esc(p.label) + ": " : "") + fmt(val(p)) + " " + esc(V.unit) + (hasShare ? ", " + Math.round(p.share * 100) + "% " + esc(SH.hi) : ""), { direction: "top", offset: [0, -4], className: "edmap-tip" });
        m.on("click", (e) => { L.DomEvent.stopPropagation(e); select(p.i, false); });
        m._p = p; markers.push(m); group.addLayer(m);
      }
      mark();
    }
    function mark() {
      if (ring) { map.removeLayer(ring); ring = null; }
      if (st.sel >= 0) { const p = pts[st.sel]; ring = L.circleMarker([p.lat, p.lon], { pane: "edmapData", radius: radius(val(p), map.getZoom()) + 4, color: S.isDark() ? "#fff" : "#1b2127", weight: 2, fill: false, interactive: false }).addTo(map); }
    }
    function detail() {
      if (st.sel < 0) { $(".detail").innerHTML = '<div class="none">Tap a dot or a name in the list to see its numbers.</div>'; return; }
      const p = pts[st.sel];
      const rows = sets.length > 1 ? sets.map((s, i) => "<tr><td>" + esc(s) + "</td><td>" + fmt(p.v[i]) + " " + esc(V.unit) + "</td></tr>").join("") : "";
      const sh = hasShare ? "<tr><td>" + esc(SH.label) + "</td><td>" + Math.round(p.share * 100) + "%</td></tr>" : "";
      $(".detail").innerHTML = (p.label ? '<div class="name">' + esc(p.label) + "</div>" : "") +
        '<div class="big">' + fmt(val(p)) + " " + esc(V.unit) + '</div><div class="sub">' + esc(V.label) + (sets.length > 1 ? ", " + esc(sets[st.set]) : "") + "</div>" +
        (rows || sh ? "<table>" + rows + sh + "</table>" : "") + '<div class="sub">' + p.lat.toFixed(4) + ", " + p.lon.toFixed(4) + "</div>";
    }
    function rank() {
      const R = cfg.rank || {}, desc = R.order !== "asc";
      const list = pts.filter(p => val(p) != null && val(p) >= st.min).sort((a, b) => desc ? val(b) - val(a) : val(a) - val(b)).slice(0, R.n || 15);
      $(".rank").innerHTML = list.map((p, k) => {
        const cls = hasShare ? (p.share >= 0.5 ? "hi" : "lo") : "", tag = hasShare ? (p.share >= 0.5 ? SH.hi : SH.lo) + " " : "";
        return '<li><button data-i="' + p.i + '"' + (p.i === st.sel ? ' aria-current="true"' : "") + '><span class="rk">' + (k + 1) + '</span><span class="nm">' + where(p) +
          '</span><span class="pill ' + cls + '">' + esc(tag) + fmt(val(p)) + esc(V.short || "") + "</span></button></li>";
      }).join("");
    }
    function refresh() { legend(); build(); rank(); detail(); }
    function select(i, centre) {
      st.sel = i; if (centre && i >= 0) map.setView([pts[i].lat, pts[i].lon], Math.max(map.getZoom(), 15), { animate: true });
      detail(); rank(); mark();
    }
    map.on("zoomend", () => { const z = map.getZoom(); for (const m of markers) m.setRadius(radius(val(m._p), z)); mark(); });
    map.on("click", () => select(-1, false));
    root.querySelectorAll(".seg").forEach(g => { if (g.dataset.k === "basemap") return;
      g.addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return;
        st[g.dataset.k] = g.dataset.k === "set" ? Number(b.dataset.v) : b.dataset.v;
        for (const x of g.children) x.setAttribute("aria-pressed", x === b); refresh(); }); });
    const minEl = $("#edmin");
    if (minEl) { const show = () => { st.min = Number(minEl.value); $(".val").textContent = st.min.toFixed(1) + " " + V.unit; }; show();
      minEl.addEventListener("input", () => { show(); refresh(); }); }
    $(".rank").addEventListener("click", e => { const b = e.target.closest("button"); if (b) select(Number(b.dataset.i), true); });
    root.addEventListener("edmap:base", () => refresh());
    S.onBase = refresh; refresh();
    // a background change flips outline colours: rebuild once the shell has switched
    const obs = new MutationObserver(() => build()); obs.observe(root, { attributes: true, attributeFilter: ["class"] });
  }

  /* ---- bubbles: circles at real ground size, several layers per view ------------- */
  function mountBubbles(root, cfg) {
    const sets = cfg.sets, groups = cfg.groups, dims = cfg.dims;   // dims: [{label, names}]; sets in order, first dim fastest
    const seg = (k, lab, names, on) => '<div class="group"><span class="lab">' + esc(lab) + '</span><div class="seg" data-k="' + k + '">' +
      names.map((n, i) => '<button data-v="' + i + '" aria-pressed="' + (i === on) + '">' + esc(n) + "</button>").join("") + "</div></div>";
    const sliders = cfg.sliders || [];   // [{label, stops, unit}]: cfg.onSlide(k, value) narrows the sets, which are then redrawn
    const slider = (s, k) => '<div class="group"><span class="lab">' + esc(s.label) + ' <b data-s="' + k + '">' + s.stops[0] + '</b></span><input type="range" data-s="' + k + '" min="0" max="' + (s.stops.length - 1) + '" value="0" aria-label="' + esc(s.label) + '"></div>';
    const setBtns = dims ? dims.map((d, k) => seg("dim" + k, d.label, d.names, 0)).join("") + sliders.map(slider).join("")
      : groups
      ? seg("group", cfg.groupsLabel || "Show", groups.map(g => g.name), 0) + seg("set", cfg.setsLabel || "Year", groups[0].sets.map(i => sets[i].name), 0)
      : seg("set", cfg.setsLabel || "Show", sets.map(s => s.name), 0);
    const bounds = L.latLngBounds(sets[0].layers.flatMap(l => l.lat.map((la, i) => [la, l.lon[i]])));
    const S = shell(root, cfg, { controls: setBtns, bounds });
    const map = S.map, group = L.layerGroup().addTo(map), $ = S.q;
    const st = { set: 0, grp: 0, sel: null };
    let circles = [], ring = null;
    const MIN_PX = cfg.minPx || 3, GROW = cfg.pxGrow;   // pxGrow set: r is in screen pixels at zoom 12, not metres, and grows by 2^pxGrow each zoom level
    const mpp = (lat, z) => 40075016.686 * Math.cos(lat * Math.PI / 180) / (256 * Math.pow(2, z));   // metres per pixel
    const effR = (r, lat) => GROW != null ? r * Math.pow(2, GROW * (map.getZoom() - 12)) * mpp(lat, map.getZoom()) : Math.max(r, MIN_PX * mpp(lat, map.getZoom()));

    // colours can have a dark-mode twin: fillDark, strokeDark, colourDark
    const tc = (o, k) => (S.isDark() && o[k + "Dark"]) || o[k];
    function legend() {
      $(".legend").innerHTML = (sets[st.set].legend || cfg.legend || []).map(g => { const c = tc(g, "colour");
        return '<div><span class="sw" style="background:' + c + (g.dash ? ";outline:1px dashed " + (tc(g, "stroke") || c) : "") + '"></span>' + esc(g.label) + "</div>"; }).join("");
    }
    function build() {
      group.clearLayers(); circles = []; if (ring) { map.removeLayer(ring); ring = null; }
      sets[st.set].layers.forEach((l, li) => {
        const fill = tc(l, "fill"), stroke = tc(l, "stroke");
        for (let i = 0; i < l.lat.length; i++) {
          const c = L.circle([l.lat[i], l.lon[i]], { pane: "edmapData", radius: effR(l.r[i], l.lat[i]), stroke: !!stroke, color: stroke || fill, weight: l.weight || 1.4,
            dashArray: l.dash ? "4,4" : null, fillColor: fill, fillOpacity: l.alpha == null ? 0.8 : l.alpha });
          if (l.tip) c.bindTooltip(esc(l.tip[i]), { direction: "top", className: "edmap-tip", sticky: true });
          c.on("click", (e) => { L.DomEvent.stopPropagation(e); st.sel = { l: li, i }; detail(); mark(); });
          c._r = l.r[i]; c._lat = l.lat[i]; group.addLayer(c); circles.push(c);
        }
      });
    }
    function mark() {
      if (ring) { map.removeLayer(ring); ring = null; }
      if (st.sel) { const l = sets[st.set].layers[st.sel.l], i = st.sel.i;
        ring = L.circle([l.lat[i], l.lon[i]], { pane: "edmapData", radius: effR(l.r[i], l.lat[i]) * 1.15, color: S.isDark() ? "#fff" : "#1b2127", weight: 4, fill: false, interactive: false }).addTo(map); }
    }
    function detail() {
      $(".detail").innerHTML = st.sel ? '<div class="pop">' + sets[st.set].layers[st.sel.l].html[st.sel.i] + "</div>" : '<div class="none"></div>';
    }
    function rank() {
      const R = sets[st.set].rank || [];
      $(".rank").innerHTML = R.map((p, k) => '<li><button data-k="' + k + '"><span class="rk">' + (k + 1) + '</span><span class="nm">' + esc(p.label) + (p.sub ? '<small>' + esc(p.sub) + "</small>" : "") + '</span><span class="pill">' + esc(p.tag) + "</span></button></li>").join("");
      const rt = $(".side h2"); if (rt && sets[st.set].rankTitle) rt.textContent = sets[st.set].rankTitle;
    }
    function refresh() { legend(); build(); rank(); detail(); }
    map.on("zoomend", () => { for (const c of circles) c.setRadius(effR(c._r, c._lat)); mark(); });
    map.on("click", () => { st.sel = null; detail(); mark(); });
    function pickSet(i) { const was = sets[st.set].view; st.set = i; st.sel = null; refresh();
      // a set can have its own view (an index into cfg.views); leaving it goes back to the first
      const to = sets[i].view; if (to != null || was != null) S.fitView(to || 0);
      const sb = $('.seg[data-k="set"]'); if (sb) [...sb.children].forEach((x, k) => x.setAttribute("aria-pressed", groups ? Number(x.dataset.v) === groups[st.grp].sets.indexOf(i) : Number(x.dataset.v) === i)); }
    if (dims) { const at = dims.map(() => 0);
      const index = a => a.reduceRight((n, v, j) => n * dims[j].names.length + v, 0);
      const grey = () => { if (cfg.isEmpty) dims.forEach((d, k) => [...$('.seg[data-k="dim' + k + '"]').children].forEach((x, v) => { const to = at.map((a, j) => j === k ? v : a); if (cfg.adjust) cfg.adjust(to, k); x.disabled = v !== at[k] && cfg.isEmpty(index(to)); })); };
      grey();
      root.querySelectorAll('input[data-s]').forEach(x => x.addEventListener("input", () => { const k = Number(x.dataset.s), v = sliders[k].stops[Number(x.value)];
        $('b[data-s="' + k + '"]').textContent = v; cfg.onSlide(k, v); st.sel = null; refresh(); }));
      dims.forEach((d, k) => $('.seg[data-k="dim' + k + '"]').addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return;
        at[k] = Number(b.dataset.v); if (cfg.adjust) cfg.adjust(at, k);
        dims.forEach((_, j) => [...$('.seg[data-k="dim' + j + '"]').children].forEach((x, v) => x.setAttribute("aria-pressed", v === at[j])));
        st.set = index(at); st.sel = null; refresh(); grey(); })); }
    else $('.seg[data-k="set"]').addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return; pickSet(groups ? groups[st.grp].sets[Number(b.dataset.v)] : Number(b.dataset.v)); });
    if (groups) $('.seg[data-k="group"]').addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return;
      const prevYear = groups[st.grp].sets.indexOf(st.set); st.grp = Number(b.dataset.v);
      [...b.parentNode.children].forEach(x => x.setAttribute("aria-pressed", x === b));
      const g = groups[st.grp]; $('.seg[data-k="set"]').innerHTML = g.sets.map((si, k) => '<button data-v="' + k + '" aria-pressed="false">' + esc(sets[si].name) + "</button>").join("");
      pickSet(g.sets[Math.min(Math.max(prevYear, 0), g.sets.length - 1)]); });
    $(".rank").addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return; const p = sets[st.set].rank[Number(b.dataset.k)];
      map.setView([p.lat, p.lon], Math.max(map.getZoom(), sets[st.set].rankZoom || cfg.rankZoom || 16), { animate: true });
      // select the smallest circle at that spot
      st.sel = null; let best = 1e18; const L2 = sets[st.set].layers;
      L2.forEach((l, li) => l.lat.forEach((la, i) => { const d = Math.pow(la - p.lat, 2) + Math.pow(l.lon[i] - p.lon, 2);
        if (d < best - 1e-14 || (Math.abs(d - best) < 1e-14 && st.sel && l.r[i] < L2[st.sel.l].r[st.sel.i])) { best = d; st.sel = { l: li, i }; } }));
      detail(); mark(); });
    refresh();
    // light/dark switch: redraw with that mode's colours, keeping the selection
    let wasDark = S.isDark();
    new MutationObserver(() => { if (S.isDark() !== wasDark) { wasDark = S.isDark(); legend(); build(); mark(); } })
      .observe(root, { attributes: true, attributeFilter: ["class"] });
  }

  /* ---- zones: areas filled by which group they belong to ------------------------
   * cfg.zones  [{label, colour, colourDark?, html}]  one per group; html is its summary
   * cfg.levels [{name, intro?, zones}] optional: a nested classification with a "Groups" switch; then each
   *            area has zs[level] (its zone at each level) instead of z
   * cfg.areas  [{z, name, html, rings, lat?, lon?, r?}] z = index into cfg.zones; with lat, lon and r (metres)
   *            a "Show as" switch draws each area as a circle (cfg.shapes names the two views)
   * The side list is the groups: pick one to bring it forward and read its summary;
   * pick an area for its own figures. */
  function mountZones(root, cfg) {
    const A = cfg.areas;
    // cfg.levels [{name, intro?, zones}] gives a nested classification: a "Groups" switch picks the level and each
    // area's zs[level] is its zone at that level. Without levels, cfg.zones and area.z are the one and only level.
    const LV = cfg.levels || [{ name: "", zones: cfg.zones }];
    const st = { zone: -1, sel: -1, level: cfg.level || 0 };
    let Z = LV[st.level].zones;
    const zi = (a) => a.zs ? a.zs[st.level] : a.z;
    // areas with lat, lon and r (metres) can also be drawn as circles; cfg.shapes names the two views
    const canCircle = A.length && A[0].r != null, SH = cfg.shapes || ["Circles", "Areas"];
    st.circles = canCircle;
    const bounds = L.latLngBounds(A.flatMap(a => a.rings.flatMap(r => r.map(([lo, la]) => [la, lo]))));
    const seg = (k, lab, names, on) => '<div class="group"><span class="lab">' + esc(lab) + '</span><div class="seg" data-k="' + k + '">' +
      names.map((n, i) => '<button data-v="' + i + '" aria-pressed="' + (i === on) + '">' + esc(n) + "</button>").join("") + "</div></div>";
    const controls = (LV.length > 1 ? seg("level", cfg.levelsLabel || "Groups", LV.map(l => l.name), st.level) : "") +
      (canCircle ? seg("shape", "Show as", SH, 0) : "");
    const S = shell(root, Object.assign({}, cfg, { areas: [] }), { controls, bounds });
    const map = S.map, group = L.layerGroup().addTo(map), $ = S.q;
    const mpp = (lat) => 40075016.686 * Math.cos(lat * Math.PI / 180) / (256 * Math.pow(2, map.getZoom()));
    const order = A.map((a, i) => i).sort((i, j) => (A[j].r || 0) - (A[i].r || 0));   // big circles first, small on top
    const col = (z) => (S.isDark() && Z[z].colourDark) || Z[z].colour;
    let polys = [];
    function legend() {
      $(".legend").innerHTML = Z.map(g => '<div><span class="sw sq" style="background:' + ((S.isDark() && g.colourDark) || g.colour) + '"></span>' + esc(g.label) + "</div>").join("");
      const li = $(".levelintro"); if (li) li.innerHTML = LV[st.level].intro || "";   // level intro sits above the map
      stories();
    }
    // zone.story: a short paragraph per zone, shown under the map for the level on show (cfg.storiesTitle heads it)
    function stories() {
      const box = $(".stories"), items = Z.filter(g => g.story);
      box.innerHTML = items.length ? "<h2>" + esc(cfg.storiesTitle || "About each zone") + '</h2><div class="cards">' + items.map(g =>
        '<div class="story"><h3><span class="sw sq" style="background:' + ((S.isDark() && g.colourDark) || g.colour) + '"></span>' + esc(g.label) + "</h3><p>" + g.story + "</p></div>").join("") + "</div>" : "";
    }
    function style(a, i) {
      const on = st.zone < 0 || zi(a) === st.zone, picked = i === st.sel;
      const edge = S.isDark() ? "rgba(12,22,30,.7)" : "rgba(255,255,255,.75)";
      return { pane: "edmapData", fillColor: col(zi(a)), fillOpacity: (a.alpha == null ? 1 : a.alpha) * (on ? (st.circles ? 0.8 : 0.72) : (st.circles ? 0.08 : 0.12)),   // area.alpha: fainter layer (e.g. a blob under other circles)
               color: picked ? (S.isDark() ? "#fff" : "#1b2127") : edge, opacity: on || picked ? 1 : 0.3,
               weight: picked ? 2.5 : (st.circles ? 0.8 : 0.5) };
    }
    function build() {
      group.clearLayers(); polys = new Array(A.length);
      for (const i of (st.circles ? order : A.map((a, k) => k))) {
        const a = A[i];
        if (a.only && a.only !== (st.circles ? "circles" : "areas")) continue;   // area.only: draw in one view only (e.g. one blob standing for many areas)
        const p = st.circles ? L.circle([a.lat, a.lon], Object.assign({ radius: Math.max(a.r, 2 * mpp(a.lat)) }, style(a, i)))
                             : L.polygon(a.rings.map(r => r.map(([lo, la]) => [la, lo])), style(a, i));
        if (a.name) p.bindTooltip(esc(a.name) + " · " + esc(Z[zi(a)].label), { direction: "top", className: "edmap-tip", sticky: true });
        p.on("click", (e) => { L.DomEvent.stopPropagation(e); st.sel = i; restyle(); detail(); });
        group.addLayer(p); polys[i] = p;
      }
      const s = polys[st.sel]; if (s) s.bringToFront();
    }
    if (canCircle) {
      $('.seg[data-k="shape"]').addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return;
        [...b.parentNode.children].forEach(x => x.setAttribute("aria-pressed", x === b)); st.circles = b.dataset.v === "0"; build(); });
      map.on("zoomend", () => { if (st.circles) polys.forEach((p, i) => p.setRadius(Math.max(A[i].r, 2 * mpp(A[i].lat)))); });   // forEach skips areas not drawn in this view
    }
    function restyle() { polys.forEach((p, i) => p.setStyle(style(A[i], i))); const s = polys[st.sel]; if (s) s.bringToFront(); }
    function detail() {
      // "{zone}" in an area's html stands for the name of its zone at the level on show
      const h = st.sel >= 0 ? A[st.sel].html.replace("{zone}", esc(Z[zi(A[st.sel])].label)) : st.zone >= 0 ? Z[st.zone].html : (LV[st.level].intro ? (cfg.hint || "") : cfg.intro);
      $(".detail").innerHTML = h ? '<div class="pop">' + h + "</div>" : '<div class="none"></div>';
    }
    if (LV.length > 1) $('.seg[data-k="level"]').addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return;
      [...b.parentNode.children].forEach(x => x.setAttribute("aria-pressed", x === b));
      st.level = Number(b.dataset.v); Z = LV[st.level].zones; st.zone = -1; legend(); build(); rank(); detail(); });
    function rank() {
      $(".rank").innerHTML = Z.map((g, k) => '<li><button data-k="' + k + '" aria-current="' + (k === st.zone) + '"><span class="sw sq" style="background:' +
        ((S.isDark() && g.colourDark) || g.colour) + '"></span><span class="nm">' + esc(g.label) + (g.sub ? "<small>" + esc(g.sub) + "</small>" : "") +
        '</span><span class="pill">' + esc(g.tag || "") + "</span></button></li>").join("");
    }
    $(".rank").addEventListener("click", e => { const b = e.target.closest("button"); if (!b) return; const k = Number(b.dataset.k);
      st.zone = st.zone === k ? -1 : k; st.sel = -1; restyle(); rank(); detail(); });
    map.on("click", () => { st.sel = -1; restyle(); detail(); });
    legend(); build(); rank(); detail();
    let wasDark = S.isDark();
    new MutationObserver(() => { if (S.isDark() !== wasDark) { wasDark = S.isDark(); legend(); restyle(); rank(); } })
      .observe(root, { attributes: true, attributeFilter: ["class"] });
  }

  function mount(root, cfg) { (cfg.mode === "bubbles" ? mountBubbles : cfg.mode === "zones" ? mountZones : mountDots)(root, cfg); }
  function load(sel, url) {
    const el = typeof sel === "string" ? document.querySelector(sel) : sel;
    return fetch(url).then(r => { if (!r.ok) throw new Error(r.status + " " + url); return r.json(); })
      .then(cfg => { if (cfg.title && !document.title) document.title = cfg.title; mount(el, cfg); })
      .catch(err => { el.textContent = "Map data could not be loaded (" + err.message + ")."; console.error(err); });
  }
  window.EdMap = { mount, load, RAMPS, BASEMAPS, plainBase, systemDark, urlTheme };
})();
