"""Alice's face colours through Godot 4.8's AgX: how far apart skin, line, iris and shadow stay
   as exposure, key energy, light colour and glow veil change. L* = lightness 0-100 (CIE)"""
import sys, numpy as np
from face_render import Hero, View, picture, sample, expressions, save, FACE_PARTS
repo = sys.argv[1]
h = Hero(repo, "alice")
v = View(h, expressions(repo)["half_smile"], 0, 0, .7, 22, size=(700, 700), only=FACE_PARTS)
alb = np.zeros((700, 700, 3))
for i, p in enumerate(h.parts):
    m = v.id == i
    if m.any(): alb[m] = sample(h.tex[p["tex"]], v.at[m][:, 6], v.at[m][:, 7])[:, :3]
lum = alb @ [.2126, .7152, .0722]
face, iris, brow = v.mask("Face"), v.mask("Pupil"), v.mask("Brow")
q = lambda m, a, b: np.median(alb[m & (lum >= np.quantile(lum[m], a)) & (lum <= np.quantile(lum[m], b))], 0)
C = {"skin": q(face, .4, .6), "mouth/lash line": q(face, 0, .01), "brow": q(brow, .3, .7), "iris": q(iris, .3, .7), "iris light": q(iris, .97, 1.)}
eyew = v.mask("Face_Eye"); 
print("linear base colours", {k: np.round(c, 3).tolist() for k, c in C.items()})
def Ls(c):
    c = np.clip(c, 0, 1); l = np.where(c <= .04045, c/12.92, ((c+.055)/1.055)**2.4); y = float(l @ [.2126, .7152, .0722])
    return 116*np.cbrt(y) - 16 if y > .008856 else 903.3*y
SH = np.array([.875, .749, .776])
def row(name, key, color, amb, exp, con, sat=1., veil=0., lit=1.):
    o = {}
    for k, c in C.items():
        light = np.asarray(color)*key*(SH + (1-SH)*lit) + np.asarray(amb)
        o[k] = picture((c*light + veil)[None], exp, 16.29, con, sat)[0]
    s = C["skin"]*(np.asarray(color)*key*SH + np.asarray(amb))
    shade = picture((s + veil)[None], exp, 16.29, con, sat)[0]
    L = {k: Ls(x) for k, x in o.items()}
    print("%-34s skin L %3.0f  line gap %3.0f  brow gap %3.0f  iris gap %3.0f  shadow gap %4.1f  skin rgb %s clip %d" % (name, L["skin"], L["skin"]-L["mouth/lash line"], L["skin"]-L["brow"], L["skin"]-L["iris"], L["skin"]-Ls(shade), np.round(o["skin"]*255).astype(int).tolist(), int((o["skin"] > .995).sum())))
    return L
row("plain", 1, (1, 1, 1), np.array([.6, .6, .7])*.5, 1, 1.25)
row("alice_ultimate lit", .35, (1, .97, .94), np.array([.16, .19, .29])*.3, .7, 1.4, 1.05)
row("alice_ultimate in cast shadow", .35, (1, .97, .94), np.array([.16, .19, .29])*.3, .7, 1.4, 1.05, lit=0)
row("welt_ultimate", 1.35, (.66, .52, 1), np.array([.17, .09, .3])*.2, .7, 1.4, 1.12)
print("total light on the face (key + fill) x exposure, white light, contrast 1.25")
for t in (.1, .2, .35, .5, .75, 1, 1.5, 2, 3, 5, 8, 12, 16): row("  %.2f" % t, t, (1, 1, 1), (0, 0, 0), 1, 1.25)
print("veil: light added over the whole face by glow, fog or a flash, as a share of the lit skin's own light")
base = (C["skin"] @ [.2126, .7152, .0722])
for t in (0, .05, .1, .2, .35, .5, .75, 1, 2): row("  %.0f%%" % (100*t), 1, (1, 1, 1), (0, 0, 0), 1, 1.25, veil=t*base)
print("coloured light at the same luminance as white 1.0: share of pure hue")
for nm, hue in (("purple", (.45, .1, 1)), ("red", (1, .05, .05)), ("orange", (1, .55, .22)), ("blue", (.1, .3, 1))):
    hue = np.array(hue); hue = hue/(hue @ [.2126, .7152, .0722])
    for a in (.25, .5, .75, 1): row("  %s %.0f%%" % (nm, 100*a), 1, 1-a + a*hue, (0, 0, 0), 1, 1.25)
