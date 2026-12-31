# Builds index.html from the finished renders.
import json, os, sys, html
base, out = sys.argv[1], sys.argv[2]
data = json.load(open(os.path.join(base, 'jobs.json'), encoding='utf-8'))
cards, none = [], []
for j in data['jobs']:
    i = j['id']; p = os.path.join(out, i + '.json')
    if not (os.path.exists(p) and os.path.exists(os.path.join(out, i + '.mp4'))):
        none.append((j['title'], 'not ready yet (reload the page later), or it failed')); continue
    r = json.load(open(p, encoding='utf-8'))
    buttons = ''.join('<button onclick="go(\'v%s\',%.3f)">%s</button>' % (i, c['frame'] / 30, html.escape(c['name'])) for c in r['clips'])
    cards.append('<section id="c%s"><h2>%s</h2><p>%d animations. Blender file: files\\%s.blend</p><video id="v%s" src="files/%s.mp4" poster="files/%s.png" controls preload="none" width="800"></video><div>%s</div></section>'
                 % (i, html.escape(r['title']), len(r['clips']), i, i, i, i, buttons))
nav = ''.join('<a href="#c%s">%s</a>' % (j['id'], html.escape(j['title'])) for j in data['jobs'] if os.path.exists(os.path.join(out, j['id'] + '.mp4')))
left = ''.join('<li>%s: %s</li>' % (html.escape(t), html.escape(w)) for t, w in none + [tuple(x) for x in data['skipped']])
page = '''<!doctype html><meta charset="utf-8"><title>Storm pack browser</title>
<style>body{font-family:sans-serif;background:#181a20;color:#eee;margin:20px}a{color:#8cf;margin-right:14px;display:inline-block}
button{margin:2px;padding:4px 8px;cursor:pointer}video{max-width:100%%;background:#000}section{margin-top:40px}</style>
<h1>Storm pack browser</h1><p>Click a name to jump to a character, then a button to jump to an animation.
In the names, cmb = combo hit, dsh = dash, jutsu = special skill, ultimate = finisher.</p><nav>%s</nav>%s
<h2>Not shown</h2><ul>%s</ul>
<script>function go(id,t){const v=document.getElementById(id);const f=()=>{v.currentTime=t;v.play()};if(v.readyState){f()}else{v.addEventListener('loadedmetadata',f,{once:true});v.load()}}</script>''' % (nav, ''.join(cards), left)
open(os.path.join(os.path.dirname(out), 'index.html'), 'w', encoding='utf-8').write(page)
print('characters on page', len(cards), 'failed', len(none), 'animations', page.count('<button'))
