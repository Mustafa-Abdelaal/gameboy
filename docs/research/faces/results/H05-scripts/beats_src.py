"""Source of H05 beats. Writes beats.json. Frames at 60 per second. Weights are for Alice (shape names shared by Raiden and Signora).
head = [frame, nod down +, turn to her left +, tilt to her left +] degrees; gaze = [frame, to her left +, up +] degrees."""
import json, sys
B = {}
def both(n, k): return {n + '_L': k, n + '_R': k}
def shut(k): return {}   # eye_shut is worked out by the player from the lids
def beat(name, len_, tr, head=None, gaze=None, blink_at=(), auto_blink=True, enter=0, peak=0, hold=(0, 0), ref='', use=''):
    t = {}
    for d in tr: t.update(d)
    B[name] = dict(name=name, length=len_, strength=1.0, use=use, marks=dict(change=enter, peak=peak, hold=list(hold), exit=len_),
                   tracks=t, blink_at=list(blink_at), auto_blink=auto_blink, head=head or [[0, 0, 0, 0]], gaze=gaze or [[0, 0, 0]])
A = lambda **k: k
# 1 smug: eyes narrow first, mouth last. The smile is one-sided, the head tips back a little.
beat('smug_short', 60, [
  {'Eye_Jito': [[0,0],[3,.15],[10,.68],[16,.6],[40,.6],[48,.72],[60,.7]], 'Eye_Lowereyelid': [[6,0],[14,.35],[40,.35],[48,.55],[60,.55]]},
  {'Brow_Up_R': [[4,0],[12,1.1],[18,.95],[60,.95]], 'Brow_Angry_L': [[4,0],[12,.5],[60,.5]]},
  {'Mouth_Doya02': [[8,0],[17,1.0],[23,.88],[60,.88]]}],
  head=[[0,0,0,0],[4,1.5,0,0],[16,-4,3,5],[60,-3.5,3,5]], gaze=[[0,0,0],[2,0,0],[6,-3,-2],[60,-3,-2]], enter=2, peak=17, hold=(23,60), use='before a trick lands; a taunt')
beat('smug_long', 132, [
  {'Eye_Jito': [[0,0],[3,.15],[10,.68],[16,.55],[66,.55],[74,.72],[132,.68]], 'Eye_Lowereyelid': [[6,0],[14,.35],[66,.35],[74,.55],[106,.5],[114,.75],[132,.7]]},
  {'Brow_Up_R': [[4,0],[12,1.1],[18,.9],[64,.9],[72,1.25],[80,1.1],[132,1.05]], 'Brow_Angry_L': [[4,0],[12,.5],[132,.5]]},
  {'Mouth_Doya01': [[8,0],[16,.9],[62,.9],[70,0],[132,0]], 'Mouth_Doya02': [[62,0],[72,1.0],[80,.9],[132,.88]]}],
  head=[[0,0,0,0],[4,1.5,0,0],[16,-3,3,3],[62,-2.5,3,3],[78,-5,4,7],[132,-4.5,4,7]], gaze=[[0,0,0],[2,0,0],[6,4,0],[40,4,0],[44,-3,-2],[132,-3,-2]], blink_at=[42], enter=2, peak=16, hold=(80,132), use='close-up: closed smile, eyes come back, then the grin opens')
# 2 pleased
beat('pleased_short', 54, [
  {'Eye_Wail': [[2,0],[12,.5],[54,.45]], 'Eye_Lowereyelid': [[2,0],[12,1.1],[18,1],[54,1]]}, both('Brow_Smily', [[4,0],[14,1.2],[20,1],[54,1]]),
  {'Mouth_Smile01': [[4,0],[18,1.0],[24,.9],[54,.9]]}],
  head=[[0,0,0,0],[5,-1,0,-1],[20,3,0,5],[54,2.5,0,5]], gaze=[[0,0,0]], enter=2, peak=18, hold=(24,54), use='a small win, a plan going well')
beat('pleased_long', 120, [
  {'Eye_Lowereyelid': [[2,0],[14,.8],[48,.8],[56,0],[92,0],[100,.7],[120,.7]], 'Eye_Wail': [[2,0],[14,.3],[48,.3],[54,0],[120,0]]},
  both('Eye_WinkA', [[48,0],[53,1],[92,1],[99,0]]), shut([[52,0],[53,1],[92,1],[93,0]]),
  both('Brow_Smily', [[4,0],[14,.7],[48,.7],[56,1],[120,.8]]),
  {'Mouth_Smile01': [[4,0],[20,1],[46,.95],[56,0],[100,0],[110,.6],[120,.6]], 'Mouth_Smile02': [[46,0],[58,.75],[64,.65],[98,.6],[108,0]]}],
  head=[[0,0,0,0],[20,2,0,3],[46,2,0,3],[60,-3,0,7],[98,-2,0,6],[120,0,0,3]], enter=2, peak=58, hold=(64,92), auto_blink=False, use='smile, then eyes-shut smile, then eyes open again')
# 3 oh (sudden realisation): a small shut-eyed dip, then wide
# the lids pop too far for a few frames (nobody sees the skin strip that fast), then settle where the strip is thin
OH_EYE = [[5,0],[9,1.3],[11,1.3],[16,.6]]
def oh(L, last):
    return [both('Eye_WinkC', [[0,0],[3,.75],[5,.75],[7,0]]), {'Eye_Ha': OH_EYE+[[last,.6]], 'Eye_Tired': [[5,0],[9,-.8],[11,-.8],[16,-.3],[last,-.3]]},
      both('Brow_Trouble', [[0,0],[3,.4],[5,.4],[7,0]]), both('Brow_Up', [[5,0],[9,1.6],[14,1.35],[last,1.35]])]
beat('oh_short', 48, oh(48,48)+[{'Mouth_Line02': [[0,0],[3,1],[5,1],[11,.6],[48,.6]], 'Mouth_A01': [[6,0],[11,1],[16,.95],[48,.95]]}],
  head=[[0,0,0,0],[4,4,0,0],[10,-6,0,0],[16,-4,0,0],[48,-4,0,0]], gaze=[[0,0,0],[4,0,-2],[6,0,0],[28,0,0],[30,1.5,0],[38,1.5,0],[40,0,0]], auto_blink=False, enter=5, peak=9, hold=(16,48), use='the thing goes wrong')
beat('oh_long', 84, oh(84,84)+[{'Mouth_Line02': [[0,0],[3,1],[5,1],[11,.6],[84,.6]], 'Mouth_A01': [[6,0],[11,.55],[16,.45],[50,.45],[56,1],[62,.95],[84,.95]]}],
  head=[[0,0,0,0],[4,4,0,0],[10,-6,0,0],[16,-4,0,0],[50,-4,0,0],[58,-6,0,-3],[84,-5.5,0,-3]], gaze=[[0,0,0],[4,0,-2],[6,0,0],[34,0,0],[36,6,-2],[48,6,-2],[50,0,0]], auto_blink=False, enter=5, peak=9, hold=(16,84), use='close-up: looks at the thing, looks back, mouth opens more')
# 4 comic pause: dead stop, dot eyes, a small mouth, one late dry blink
beat('comic_pause_short', 48, [
  {'Eye_Ha': [[0,0],[3,.6],[48,.6]], 'Eye_Tired': [[0,0],[3,-.3],[48,-.3]]}, both('Eye_WinkB', [[30,0],[33,1],[35,1],[39,0]]), shut([[32,0],[33,1],[35,1],[36,0]]),
  both('Brow_Up', [[0,0],[3,.7],[48,.7]]), {'Mouth_Line01': [[0,0],[3,.9],[48,.9]]}],
  head=[[0,0,0,0]], auto_blink=False, enter=0, peak=3, hold=(3,48), use='nothing moves; the blink is the joke')
beat('comic_pause_long', 108, [
  {'Eye_Ha': [[0,0],[3,.6],[84,.6],[92,0]], 'Eye_Tired': [[0,0],[3,-.3],[84,-.3],[92,0]], 'Eye_Jito': [[84,0],[92,.5],[108,.5]]},
  both('Eye_WinkB', [[36,0],[39,1],[41,1],[45,0],[52,0],[55,1],[57,1],[61,0]]), shut([[38,0],[39,1],[41,1],[42,0],[54,0],[55,1],[57,1],[58,0]]),
  both('Brow_Up', [[0,0],[3,.7],[84,.7],[92,.2],[108,.2]]), both('Brow_Trouble', [[84,0],[92,.7],[108,.7]]),
  {'Mouth_Line01': [[0,0],[3,.9],[82,.9],[88,0]], 'Mouth_Wave': [[82,0],[88,1],[108,1]]}],
  head=[[0,0,0,0]], gaze=[[0,0,0],[72,0,0],[74,6,0],[108,6,0]], auto_blink=False, enter=0, peak=3, hold=(3,82), use='two blinks, eyes slide away, mouth goes wavy')
# 5 innocent smile
beat('innocent_smile_short', 66, [
  both('Eye_WinkA', [[2,0],[7,1],[66,1]]), shut([[6,0],[7,1],[66,1]]), both('Brow_Smily', [[2,0],[10,1],[66,1]]), both('Brow_Up', [[2,0],[10,.6],[66,.5]]),
  {'Mouth_Smile02': [[5,0],[13,1],[19,.9],[66,.9]]}],
  head=[[0,0,0,0],[4,2,0,-2],[16,-2,0,9],[22,-1,0,8],[66,-1,0,8]], auto_blink=False, enter=2, peak=13, hold=(19,66), use='pay-off after a disaster')
beat('innocent_smile_long', 120, [
  both('Eye_WinkA', [[2,0],[7,1],[62,1],[69,0]]), shut([[6,0],[7,1],[62,1],[63,0]]),
  {'Eye_WDown': [[62,0],[72,.6],[120,.6]], 'Eye_Lowereyelid': [[62,0],[72,.5],[120,.5]]},
  both('Brow_Smily', [[2,0],[10,1],[120,.9]]), both('Brow_Up', [[2,0],[10,.6],[62,.5],[70,.9],[120,.8]]),
  {'Mouth_Smile02': [[5,0],[13,1],[19,.9],[60,.9],[72,0]], 'Mouth_Smile01': [[60,0],[72,1],[120,.95]]}],
  head=[[0,0,0,0],[4,2,0,-2],[16,-2,0,9],[22,-1,0,8],[60,-1,0,8],[74,1,0,4],[120,1,0,4]], gaze=[[0,0,0],[86,0,0],[88,6,1],[108,6,1],[110,0,0]], auto_blink=False, enter=2, peak=13, hold=(19,62), use='smile held, one peek, glances away, back')
# 6 effort: tight on the wind-up, open on the release
beat('effort_short', 36, [
  both('Eye_WinkC', [[0,0],[4,.45],[10,.45],[12,0]]), {'Eye_Hostility': [[8,0],[12,1],[36,.7]]},
  both('Brow_Angry', [[0,0],[4,1],[12,1.3],[36,.8]]),
  {'Mouth_Angry02': [[0,0],[4,.9],[10,.9],[12,0],[26,0],[32,.6],[36,.6]], 'Mouth_Fury01': [[10,0],[13,1],[18,.85],[24,.8],[31,0]]}],
  head=[[0,0,0,0],[8,5,0,0],[14,-3,0,0],[36,0,0,0]], auto_blink=False, enter=10, peak=13, hold=(13,24), use='light or normal hit; frame 12 = contact')
beat('effort_long', 90, [
  both('Eye_WinkC', [[0,0],[8,.45],[40,.5],[44,0]]), {'Eye_Hostility': [[40,0],[44,1],[74,.9],[90,.4]]},
  both('Brow_Angry', [[0,0],[8,.9],[40,1.2],[44,1.4],[74,1.1],[90,.4]]), 
  {'Mouth_Angry02': [[0,0],[8,.8],[42,1],[44,0],[70,0],[78,.6],[90,.3]], 'Mouth_Fury01': [[42,0],[45,1],[52,.95],[66,.85],[76,0]]}],
  head=[[0,0,0,0],[20,6,0,0],[40,7,0,0],[47,-5,0,0],[66,-3,0,0],[90,0,0,0]], auto_blink=False, enter=42, peak=45, hold=(45,66), use='heavy wind-up; frame 45 = contact')
# 7 calm menace: slow, small, no blink; only the lids and one corner of the mouth
beat('calm_menace_short', 72, [
  {'Eye_Jito': [[0,0],[16,.55],[72,.55]], 'Eye_Hostility': [[0,0],[16,.35],[72,.35]]}, both('Brow_Angry', [[4,0],[20,.45],[72,.45]]),
  {'Mouth_Doya01': [[24,0],[44,.8],[72,.8]]}], head=[[0,0,0,0],[30,6,0,0],[72,6,0,0]], gaze=[[0,0,0],[8,0,0],[30,0,3],[72,0,3]], auto_blink=False, enter=0, peak=44, hold=(44,72), use='eyes stay on the target while the chin drops')
beat('calm_menace_long', 150, [
  {'Eye_Jito': [[36,0],[52,.5],[116,.5],[132,.7],[150,.7]], 'Eye_Hostility': [[36,0],[52,.35],[150,.45]]},
  both('Eye_WinkB', [[0,0],[10,1],[28,1],[44,0]]), shut([[9,0],[10,1],[28,1],[29,0]]),
  both('Brow_Angry', [[30,0],[50,.45],[150,.5]]), {'Mouth_Doya01': [[62,0],[86,.85],[150,.85]]}],
  head=[[0,0,0,0],[24,5,0,0],[60,7,0,0],[86,7,0,0],[110,6,0,5],[150,6,0,5]], gaze=[[0,0,0],[28,0,0],[30,0,3],[150,0,3]], auto_blink=False, enter=0, peak=86, hold=(86,150), use='shuts the eyes, opens them already on the target, then smiles')
# 8 pain: instant, squeezed, then lets go eye by eye
beat('pain_short', 32, [
  both('Eye_WinkC', [[0,1],[10,1],[26,.3],[32,.2]]), both('Brow_Trouble', [[0,1.2],[22,1],[32,.6]]),
  {'Mouth_Angry03': [[0,1],[22,.85],[32,.3]]}],
  head=[[0,0,0,0],[2,-5,4,3],[8,6,3,4],[32,2,0,0]], auto_blink=False, enter=0, peak=0, hold=(0,10), use='an ordinary hit; frame 0 = contact, the pose is there at once')
beat('pain_long', 84, [
  {'Eye_WinkC_L': [[0,1],[26,1],[36,.4],[60,.35],[84,.15]], 'Eye_WinkC_R': [[0,1],[48,1],[60,.35],[84,.15]]},
  both('Brow_Trouble', [[0,1.3],[48,1.1],[84,.7]]),
  {'Mouth_Fury01': [[0,.9],[10,.7],[16,0]], 'Mouth_Angry03': [[10,0],[16,.95],[48,.8],[84,.3]]}],
  head=[[0,0,0,0],[2,-7,5,4],[14,9,3,6],[48,8,2,5],[84,3,0,1]], auto_blink=False, enter=0, peak=0, hold=(16,48), use='big hit: cry, clench, one eye opens before the other')
# 9 relief: hold breath, then everything goes down
beat('relief_short', 72, [
  both('Eye_WinkB', [[2,0],[10,1],[44,1],[56,0]]), shut([[9,0],[10,1],[44,1],[45,0]]), {'Eye_Wail': [[44,0],[56,.5],[72,.5]], 'Eye_Lowereyelid': [[44,0],[56,.7],[72,.7]]},
  both('Brow_Trouble', [[0,0],[8,.8],[30,.6],[56,.2],[72,.2]]), both('Brow_Smily', [[30,0],[50,.6],[72,.6]]),
  {'Mouth_A01': [[6,0],[16,.55],[34,.42],[44,0]], 'Mouth_Smile01': [[38,0],[52,1],[72,1]]}],
  head=[[0,0,0,0],[8,-3,0,0],[36,7,0,2],[58,2,0,3],[72,2,0,3]], auto_blink=False, enter=2, peak=16, hold=(16,34), use='it is over: breath out, then a small smile')
beat('relief_long', 132, [
  {'Eye_Ha': [[0,.5],[14,.5],[22,0]]}, both('Eye_WinkB', [[14,0],[24,1],[86,1],[100,0]]), shut([[23,0],[24,1],[86,1],[87,0]]), {'Eye_Wail': [[86,0],[100,.5],[132,.5]], 'Eye_Lowereyelid': [[86,0],[100,.7],[132,.7]]},
  both('Brow_Trouble', [[0,.6],[14,.6],[24,1],[60,.6],[100,.2],[132,.2]]), both('Brow_Smily', [[60,0],[90,.7],[132,.7]]),
  {'Mouth_Line02': [[0,.8],[14,.8],[20,0]], 'Mouth_A01': [[20,0],[30,.6],[60,.42],[72,0]], 'Mouth_Smile01': [[70,0],[92,.9],[132,.85]]}],
  head=[[0,0,0,0],[20,-4,0,0],[62,9,0,2],[92,2,0,4],[132,1,0,4]], auto_blink=False, enter=14, peak=30, hold=(30,60), use='waits to be sure, long breath out, opens the eyes')
# extras
beat('determined', 60, [both('Eye_WinkB', [[0,0],[4,1],[6,1],[12,0]]), shut([[3,0],[4,1],[6,1],[7,0]]), {'Eye_Hostility': [[6,0],[13,.8],[60,.7]]}, both('Brow_Angry', [[6,0],[13,.9],[60,.8]]), {'Mouth_Angry04': [[8,0],[16,.8],[60,.7]]}],
  head=[[0,0,0,0],[5,4,0,0],[14,1,0,0],[60,1,0,0]], auto_blink=True, enter=6, peak=13, hold=(16,60), use='before a big move: blink, then a hard look')
beat('shock_tremble', 60, [{'Eye_Ha': [[0,0],[4,1.3],[6,1.3],[11,.6],[60,.6]], 'Eye_Tired': [[0,0],[4,-.8],[6,-.8],[11,-.3],[60,-.3]]}, both('Brow_Trouble', [[0,0],[5,1.2],[60,1.2]]), {'Mouth_A01': [[2,0],[7,.4],[60,.35]], 'Mouth_Wave': [[2,0],[7,.6],[60,.6]]}],
  head=[[0,0,0,0],[5,-4,0,0],[60,-4,0,0]], gaze=[[0,0,0]], auto_blink=False, enter=0, peak=4, hold=(7,60), use='real fear; the eyes shake')
B['shock_tremble']['gaze_shake'] = dict(start=8, end=60, every=3, step=1, size=.3, pattern='square'); B['shock_tremble']['pupil'] = [[0,1],[5,.8],[60,.8]]
B['oh_short']['pupil'] = [[5,1],[11,.75],[48,.75]]; B['oh_long']['pupil'] = [[5,1],[11,.75],[84,.75]]
B['comic_pause_short']['pupil'] = [[0,1],[3,.8],[48,.8]]; B['comic_pause_long']['pupil'] = [[0,1],[3,.8],[84,.8],[92,1]]
beat('wink', 48, [{'Eye_WinkA_R': [[2,0],[6,1],[28,1],[34,0]], 'Eye_Lowereyelid': [[2,0],[8,.6],[48,.4]]}, both('Brow_Smily', [[2,0],[8,.8],[48,.6]]), {'Mouth_Doya02': [[4,0],[11,.95],[16,.85],[48,.8]]}],
  head=[[0,0,0,0],[3,0,0,-2],[10,-2,0,7],[48,-1,0,5]], auto_blink=False, enter=2, peak=11, hold=(11,28), use='taunt or win pose')
beat('winded', 96, [{'Eye_Tired': [[0,0],[12,.7],[96,.6]]}, both('Brow_Trouble', [[0,0],[12,.8],[96,.7]]), {'Mouth_A01': [[4,0],[12,.6],[28,.35],[42,.6],[60,.35],[74,.6],[92,.35],[96,.35]]}],
  head=[[0,0,0,0],[12,2,0,0],[28,5,0,0],[42,2,0,0],[60,5,0,0],[74,2,0,0],[92,5,0,0],[96,5,0,0]], enter=0, peak=12, hold=(12,96), use='low health; loops from 28 to 92')
B['winded']['loop'] = [28, 92]
# how each beat lets go: total frames, and whether a blink covers it. Eyes start at once, brows 2 frames later, mouth 4 frames later.
OUT = dict(smug=(14,True), pleased=(20,False), oh=(12,True), comic_pause=(12,True), innocent_smile=(14,False), effort=(12,False), calm_menace=(28,False), pain=(18,True),
           relief=(24,False), determined=(14,True), shock_tremble=(14,True), wink=(12,False), winded=(16,True))
for n in B: k = n.replace('_short','').replace('_long',''); B[n]['out'] = dict(frames=OUT[k][0], blink=OUT[k][1])
for n in ('comic_pause_short','comic_pause_long'): B[n]['still_on_purpose'] = True
for n in ('pain_short','pain_long'): B[n]['all_at_once'] = True
chains = {
 'smug_oh_innocent': dict(about='The Alice joke: sure of herself, it goes wrong, she grins it off.', parts=[['smug_short',0],['oh_short',60],['comic_pause_short',108],['innocent_smile_short',156]], blend=[0,4,5,0]),
 'effort_winded_relief': dict(about='A heavy swing, the cost, then it worked.', parts=[['effort_long',0],['winded',90,64],['relief_short',154]], blend=[0,8,8]),
 'pain_determined': dict(about='Hit hard, then a hard look back.', parts=[['pain_long',0],['determined',84]], blend=[0,6]),
}
json.dump(dict(about='H05 acted beats. 60 frames a second.', easing='smooth (slow in, slow out) between keys', fallback=dict(Mouth_Wave='Mouth_Line01', Mouth_Angry04='Mouth_Angry01'), beats=list(B.values()), chains=chains), open(sys.argv[1], 'w'))
