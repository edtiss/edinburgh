# The energy model draws its map dark only, in its own colours. This gives the website's copy
# (maps/energy.html) light and dark, switching with the rest of the site, in the JCO colours.
# copy_data.R runs it after every copy. Run from the repository root. @edtiss
local({
  f <- "maps/energy.html"
  x <- paste(readLines(f, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  if (grepl("const THEMES", x, fixed = TRUE)) return(invisible())          # already done
  swap <- function(old, new, all = FALSE) {
    if (!grepl(old, x, fixed = TRUE)) stop("energy map has changed, not found: ", old)
    x <<- if (all) gsub(old, new, x, fixed = TRUE) else sub(old, new, x, fixed = TRUE)
  }
  # ---- styles ----
  swap(":root { --panel: rgba(14,20,30,.93); color-scheme: dark; --ink: #e8eef6; --muted: #8d9bb0; --line: #263246; }",
       paste0(":root { color-scheme: light; --panel: rgba(255,255,255,.95); --ink: #1b2127; --muted: #58593F; --line: #D6D6CE; --map: #dfe5ea; --box: #f4f5f6; --hover: #e4eef8; }\n",
              "  body.ui-dark { color-scheme: dark; --panel: rgba(26,26,26,.93); --ink: #e8ecef; --muted: #B3B3B3; --line: #4A4A4A; --map: #222222; --box: #1A1A1A; --hover: #22303f; }\n",
              "  body.ui-dark .leaflet-control-zoom a { background: #1A1A1A; color: #e8ecef; border-color: #4A4A4A; }\n",
              "  body.ui-dark .leaflet-control-attribution { background: rgba(26,26,26,.8); color: #B3B3B3; }\n",
              "  body.ui-dark .leaflet-control-attribution a { color: #D6D6CE; }"))
  swap("background: #0b1018; color: var(--ink);", "background: var(--map); color: var(--ink);")
  swap("#map { position: absolute; inset: 0; background: #0b1018; }", "#map { position: absolute; inset: 0; background: var(--map); }")
  swap("background: #0b1119;", "background: var(--box);", all = TRUE)
  swap("background: #1f6fd1; color: #fff;", "background: #155F83; color: #fff;")
  swap("border: 1px solid #3c5f91; background: #132036;", "border: 1px solid #155F83; background: var(--hover);")
  swap("background: #1a2536;", "background: var(--hover);")
  swap("background: #1c3050;", "background: var(--hover);")
  swap("background: #111a28;", "background: var(--box);")
  swap(".town { color: #6f819d;", ".town { color: var(--muted);")
  swap("border: 1.5px solid #0b1018;", "border: 1.5px solid var(--map);")
  swap("color: #fff; font-size: 12px; text-shadow: 0 0 6px #000, 0 0 3px #000;", "color: var(--ink); font-size: 12px; text-shadow: 0 0 6px var(--map), 0 0 3px var(--map);")
  swap("color: #fff; font-weight: 700; text-shadow: 0 0 6px #000, 0 0 3px #000;", "color: var(--ink); font-weight: 700; text-shadow: 0 0 6px var(--map), 0 0 3px var(--map);")
  # ---- fuel colours (JCO, as on the Energy page) and the two looks ----
  a <- regexpr("const COL = \\{[^}]*\\};", x)
  swap(regmatches(x, a), paste0(
    'const COL = {"Wind":"#155F83","Gas":"#800000","Nuclear":"#FFA319","Biomass & waste":"#8A9045","Solar":"#C16622","Hydro":"#5B8FA8",\n',
    '             "Storage":"#0F425C","Mixed":"#767676","Other":"#767676","Imports from abroad":"#767676","Coal":"#58593F"};\n',
    '// light by day, dark by night, or as the website\'s own switch says\n',
    'const THEMES = {\n',
    '  light: { map: "#dfe5ea", ink: "#1b2127", coast: "#b6c0ca", scot: "#ffffff", other: "#f0f2f4", edge: "#8d9aa8", faint: "#D6D6CE",\n',
    '           kv: { 400: "#66788f", 275: "#8090a3", 220: "#97a4b4", 132: "#aeb8c4" }, cable: "#155F83", sub: "#800000" },\n',
    '  dark:  { map: "#222222", ink: "#ffffff", coast: "#2a3440", scot: "#1b212a", other: "#14181e", edge: "#4a5868", faint: "#242c36",\n',
    '           kv: { 400: "#5a6d85", 275: "#4a5a6e", 220: "#3f4c5d", 132: "#333e4c" }, cable: "#5B8FA8", sub: "#B3B3B3" }\n',
    '};\n',
    'const urlTheme = (/[?&]theme=(dark|light)/.exec(location.search) || [])[1];\n',
    'let dark = urlTheme ? urlTheme === "dark" : !!(window.edSun && edSun.isNight()), T = THEMES[dark ? "dark" : "light"];\n',
    'document.body.classList.toggle("ui-dark", dark);'))
  swap("<script>\nconst ", '<script src="../assets/sun.js"></script>\n<script>\nconst ')
  # ---- drawing ----
  swap('L.geoJSON(LAND, { pane: "land", interactive: false,', 'const landStyle = f => ({ color: T.coast, weight: .6, fillColor: f.properties.scot ? T.scot : T.other, fillOpacity: 1 });\nconst land = L.geoJSON(LAND, { pane: "land", interactive: false,')
  swap('style: f => ({ color: "#233149", weight: .6, fillColor: f.properties.scot ? "#162133" : "#10161f", fillOpacity: 1 }) }).addTo(map);', 'style: landStyle }).addTo(map);')
  swap('color: on ? "#fff" : "#3d4d68"', "color: on ? T.ink : T.edge")
  swap('fillColor: "#5b7bb0"', 'fillColor: "#800000"')
  swap('{ color: "#1d2838", weight: .5, fillOpacity: 0 }', "{ color: T.faint, weight: .5, fillOpacity: 0 }")
  swap('color: chosen === d ? "#fff" : "#0b1018"', "color: chosen === d ? T.ink : T.map")
  swap('const kv = { 400: "#47618a", 275: "#3b5071", 220: "#33435e", 132: "#27354b" };', "const kv = T.kv;")
  swap('"#ffb02e"', '"#FFA319"')
  swap('fillColor: "#9fb2cf"', "fillColor: T.sub")
  swap('color: "#8fe3ff", weight: chosen', "color: T.cable, weight: chosen")
  swap('color: "#8fe3ff", weight: 2, fillColor: "#0b1018"', "color: T.cable, weight: 2, fillColor: T.map")
  swap('radius: 8, color: "#fff", weight: 3, fillColor: "#0b1018"', "radius: 8, color: T.ink, weight: 3, fillColor: T.map")
  swap("\nrender();\nconst wide", paste0(
    "\nrender();\n",
    "window.addEventListener(\"message\", e => {\n",
    "  if (!e.data || !e.data.edmapTheme || urlTheme) return;\n",
    "  dark = e.data.edmapTheme === \"dark\"; T = THEMES[e.data.edmapTheme]; document.body.classList.toggle(\"ui-dark\", dark); land.setStyle(landStyle); render();\n",
    "});\n",
    "if (window.parent !== window) window.parent.postMessage({ edmapReady: true }, \"*\");\n",
    "const wide"))
  # ?thumb=1: just the map, for the page's picture (R/map_thumbnails.R)
  swap("</style>", "  body.thumb #panel, body.thumb .leaflet-control-container { display: none; }
  body.thumb #map { bottom: 0; }
</style>")
  swap("const wide = window.innerWidth > 720;", 'const thumb = /[?&]thumb=1/.test(location.search); if (thumb) { document.body.classList.add("thumb"); map.invalidateSize(); }
const wide = !thumb && window.innerWidth > 720;')
  con <- file(f, "wb"); writeLines(enc2utf8(x), con, useBytes = TRUE); close(con)
})
