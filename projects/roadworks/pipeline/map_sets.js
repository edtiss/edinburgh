// The roadworks map: places are worked out here from one row per job, so any mix of filters can be shown.
// 07_map.R puts this in maps/roadworks.html; the drawing is the site's usual map engine.
fetch('roadworks.json?v=' + Date.now()).then(r => r.json()).then(D => {
  const esc = s => String(s).replace(/[&<>"]/g, c => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]));
  const J = D.jobs, n = J.place.length;
  const fmt = v => Number(v.toPrecision(2)).toLocaleString("en-GB");
  const count = (v, u) => fmt(v) + " " + u + (v === 1 ? "" : "s");
  const whens = ["Last 12 months", "Live now"], sizes = ["Days of works", "Number of times"];
  const wheres = ["All works", "Carriageway", "Pavement"], sectors = ["All"].concat(D.sectors), streets = ["All", "Traffic sensitive", "Other"];
  const dims = [{ label: "When", names: whens }, { label: "Circle size", names: sizes }, { label: "Where", names: wheres }, { label: "Sector", names: sectors }, { label: "Street", names: streets }];
  const parts = idx => dims.map(d => { const v = idx % d.names.length; idx = Math.floor(idx / d.names.length); return v; });
  // one colour; only the size carries meaning (pixels at zoom 12)
  const size = [d => 0.8 + 0.7 * Math.sqrt(d), t => 1.5 + 2 * (t - 1)];
  // where: bit 1 carriageway, bit 2 pavement
  const keep = (i, live, w, s, t) => (!w || (J.where[i] & w)) && (!s || J.sector[i] === s - 1) && (!t || J.sensitive[i] === (t === 1 ? 1 : 0));
  const cache = {};
  function places(w, s, t) {                               // every place under these filters, over the 12 months
    const id = w + "-" + s + "-" + t;
    if (cache[id]) return cache[id];
    const by = new Map();
    for (let i = 0; i < n; i++) if (keep(i, 0, w, s, t)) { const p = J.place[i]; if (!by.has(p)) by.set(p, []); by.get(p).push(i); }
    return cache[id] = [...by].map(([p, js]) => {
      js.sort((a, b) => J.from[a] - J.from[b]);
      let days = 0, times = 0, end = -1e9, live = false, sofar = 0; const who = {};
      for (const i of js) {
        const f = J.from[i], to = J.to[i];
        if (f > end) times++;                              // jobs that overlap are the same time
        if (to > end) end = to;
        days += to - f + 1;                                // added together: two jobs on one day count twice
        live = live || J.live[i] === 1;
        sofar = Math.max(sofar, J.sofar[i]);               // the longest-running live job there
        who[J.sector[i]] = (who[J.sector[i]] || 0) + 1;
      }
      return { road: D.places.road[p], lat: D.places.lat[p], lon: D.places.lon[p], days, times, live, sofar, jobs: js.length,
               who: Object.keys(who).sort((a, b) => who[b] - who[a]).map(k => D.sectors[k] || "Other").join(", ") };
    });
  }
  let made = {};
  const least = [1, 1];                                    // fewest days, fewest times: the two sliders
  function set(idx) {
    if (made[idx]) return made[idx];
    const [live, m, w, s, t] = parts(idx);
    // in the live view "days" means days so far on the live job; the number of times is always over the last 12 months
    const q = places(w, s, t).filter(p => !live || p.live).map(p => live ? Object.assign({}, p, { days: p.sofar }) : p)
      .filter(p => p.days >= least[0] && p.times >= least[1])
      .sort((a, b) => m ? b.times - a.times || b.days - a.days : b.days - a.days || b.times - a.times);
    const daysText = p => count(p.days, "day") + (live ? " so far" : " of works");
    const timesText = p => "Works here " + count(p.times, "separate time") + " in the last 12 months";
    const seen = new Set(), top = [];
    for (const p of q) if (!seen.has(p.road)) { seen.add(p.road); top.push(p); if (top.length === 15) break; }
    const key = m ? "more separate times" : live ? "more days so far" : "more days of works";
    // one colour for each view, so it is plain which one is showing: blue for the 12 months, red for live works
    const [fill, fillDark] = live ? ["#CD534C", "#E8716A"] : ["#0073C2", "#7AA6DC"];
    return made[idx] = { name: String(idx), rankTitle: q.length ? (m ? "Most separate times" : live ? "Most days so far" : "Most days of works") + (live ? ", live now" : "") : "No places match",
      legend: [{ colour: fill, colourDark: fillDark, label: "Bigger circle: " + key }],
      layers: q.length ? [{ lat: q.map(p => p.lat).reverse(), lon: q.map(p => p.lon).reverse(), r: q.map(p => size[m](m ? p.times : p.days)).reverse(),
        fill, fillDark, alpha: live ? 0.75 : 0.55, stroke: "#ffffff", strokeDark: "#1b1d20", weight: 0.5,
        html: q.map(p => "<strong>" + esc(p.road) + "</strong><br/>" + daysText(p) + "<br/>" + timesText(p) + "<br/>" + count(p.jobs, "job") + " in that time: " + esc(p.who)).reverse(),
        tip: q.map(p => p.road + ": " + (m ? count(p.times, "time") : daysText(p))).reverse() }] : [],
      rank: top.map(p => ({ label: p.road, sub: p.who, tag: m ? count(p.times, "time") : count(p.days, "day"), lat: p.lat, lon: p.lon })) };
  }
  const sets = [], total = dims.reduce((a, d) => a * d.names.length, 1);    // built only when first shown
  for (let i = 0; i < total; i++) Object.defineProperty(sets, i, { get: () => set(i), enumerable: true });
  EdMap.mount(document.querySelector('#map'), { mode: "bubbles", title: D.title, lede: D.lede, note: D.note, source: D.source, basemap: "auto",
    views: D.views, rank: { title: "Most days of works" }, legend: [], dims, sets, pxGrow: 0.25,
    sliders: [{ label: "Days, at least", stops: [1, 2, 3, 5, 7, 10, 14, 21, 30, 45, 60, 90, 120, 180, 270, 365] },
              { label: "Times, at least", stops: [1, 2, 3, 4, 5, 6, 7] }],
    onSlide: (k, v) => { least[k] = v; made = {}; },
    // pavement and carriageway are not yet recorded for live jobs, so "Live now" goes back to all works and greys them out
    adjust: (at, k) => { if (k === 0 && at[0] === 1) at[2] = 0; },
    isEmpty: idx => { const [live, , w, s, t] = parts(idx); if (live && w) return true; for (let i = 0; i < n; i++) if ((!live || J.live[i]) && keep(i, live, w, s, t)) return false; return true; } });
}).catch(err => { document.querySelector('#map').textContent = "Map data could not be loaded (" + err.message + ")."; console.error(err); });
