# Puts the maps of every route on the page: writes projects/picardy-junction/routes.html, with the streets drawn once and the
# routes from walking.py, cycling.py and driving.py on top. Two controls choose which to show. Run from the top folder:
# python projects/picardy-junction/pipeline/routes.py
import sys
sys.path.insert(0,'projects/picardy-junction/pipeline')
import streets,walking,cycling,driving
O=['Leith Walk','York Place','Leith Street','Broughton Street']
PAIRS=[(NM[s],NM[t]) for NM in[walking.NM] for s,t in walking.PAIR]
foot,bike,car=walking.panels(),cycling.panels(),driving.panels()
sets=[('foot',i,foot[p]) for i,p in enumerate(PAIRS)]+[('foot','tram',foot['tram'])]
sets+=[(m,i,d[p]+d[p[::-1]]) for m,d in(('bike',bike),('car',car)) for i,p in enumerate(PAIRS)]   # there, then back
b=streets.base()
H=['<div class="pm-routes">',
 f'<svg class="pm-map pm-store" aria-hidden="true" focusable="false"><symbol id="pm-streets" viewBox="0 0 {b.w:.0f} {b.h:.0f}"><g class="pm-streets">{b.body()}</g></symbol></svg>',
 '<div class="pm-pick"><div class="pm-modes" role="group" aria-label="How you are travelling">',
 *[f'<button type="button" data-mode="{m}" aria-pressed="{str(m=="foot").lower()}">{t}</button>' for m,t in(('foot','On foot'),('bike','By bicycle'),('car','By bus or car'))],
 '</div><label>Between <select>',*[f'<option value="{i}">{s} and {t}</option>' for i,(s,t) in enumerate(PAIRS)],'<option value="tram">The streets and the tram stop</option></select></label></div>',
 *[f'<div class="pm-set" data-mode="{m}" data-pair="{i}"'+('' if (m,i)==('foot',0) else ' hidden')+f'>{"".join(p)}</div>' for m,i,p in sets],
 '''<script>
document.querySelectorAll(".pm-routes").forEach(function (box) {
  var pick = box.querySelector("select"), tram = pick.querySelector('[value="tram"]'), mode = "foot";
  function show() {
    tram.disabled = tram.hidden = mode !== "foot";                       // the tram stop is only counted on foot
    if (mode !== "foot" && pick.value === "tram") pick.value = "0";
    box.querySelectorAll(".pm-modes button").forEach(function (b) { b.setAttribute("aria-pressed", b.dataset.mode === mode); });
    box.querySelectorAll(".pm-set").forEach(function (s) { s.hidden = s.dataset.mode !== mode || s.dataset.pair !== pick.value; });
  }
  box.querySelectorAll(".pm-modes button").forEach(function (b) { b.addEventListener("click", function () { mode = b.dataset.mode; show(); }); });
  pick.addEventListener("change", show); show();
});
</script></div>''']
open('projects/picardy-junction/routes.html','w').write('\n'.join(H)+'\n')
