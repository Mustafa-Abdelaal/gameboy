"""Writes H01-beats.json: the seven moments for Alice, in the H01 numbers."""
import json, sys
P = lambda part, shape, *keys, **k: dict(part=part, shape=shape, keys=[list(x) for x in keys], ease=k.get('ease', 'in_out'))
LR = lambda part, shape, *keys, **k: [P(part, shape+'_L', *keys, **k), P(part, shape+'_R', *keys, **k)]
B = [
 dict(beat='smile', length=116, hold=[27, 84], use='sudden joy, a win', ends_on='neutral',
  gaze=[[0,0,0]], head=[[2,0,0,0],[32,-3,0,3],[84,-2,0,4],[116,0,0,0]], blink_at=[58],
  drift=dict(shapes=['Mouth_Smile02'], amount=.06, every=77),
  parts=[P('lids','Eye_Lowereyelid',[0,'now'],[18,.8],[84,.8],[110,0]), *LR('brows','Brow_Smily',[2,'now'],[20,1],[84,1],[112,0]),
         P('mouth','Mouth_Smile02',[3,'now'],[27,.9],[86,.9],[116,0])]),
 dict(beat='surprise', length=62, hold=[9, 42], family='surprise', use='something she did not expect', ends_on='neutral (or straight into the next feeling at 42)',
  gaze=[[0,0,0]], head=[[1,0,0,0],[15,-5,0,0],[42,-4,0,0],[62,0,0,0]],
  parts=[P('lids','Eye_Ha',[0,'now'],[7,1.5],[42,1.4],[58,0]), P('lids','Eye_Tired',[0,'now'],[7,-1],[42,-1],[58,0]),
         *LR('brows','Brow_Up',[0,'now'],[8,1.4],[42,1.3],[62,0]), P('mouth','Mouth_A01',[1,'now'],[9,1],[42,.9],[60,0]), P('mouth','Mouth_Line01',[1,'now'],[9,-.8],[42,-.8],[60,0])]),
 dict(beat='anger', length=112, hold=[23, 84], use='a threat, a hard look', ends_on='neutral',
  gaze=[[0,0,0]], head=[[2,0,0,0],[34,5,0,0],[84,6,0,0],[112,0,0,0]],
  parts=[*LR('brows','Brow_Angry',[0,'now'],[16,1],[84,1],[110,0]), P('lids','Eye_Hostility',[1,'now'],[17,.9],[84,.9],[106,0]),
         P('mouth','Mouth_Angry02',[3,'now'],[23,.8],[84,.8],[112,0])]),
 dict(beat='pain', length=56, hold=[0, 14], snap=True, use='a blow lands on frame 0', ends_on='neutral',
  gaze=[[0,0,0]], head=[[0,-5,4,3],[10,6,3,4],[56,0,0,0]],
  parts=[P('lids','Eye_WinkC_R',[0,1],[14,1],[46,0]), P('lids','Eye_WinkC_L',[0,.35],[14,.35],[46,0]),
         *LR('brows','Brow_Trouble',[0,1],[16,1],[56,0]), P('mouth','Mouth_Angry03',[0,.7],[14,.7],[50,0])]),
 dict(beat='smug', length=128, hold=[30, 98], use='sure of herself', ends_on='neutral',
  gaze=[[0,0,0],[2,0,0],[14,-3,-2],[98,-3,-2],[110,0,0]], head=[[4,0,0,0],[36,-3,2,5],[98,-3,2,6],[128,0,0,0]], blink_at=[64],
  parts=[P('lids','Eye_Jito',[0,'now'],[16,.55],[98,.55],[122,0]), P('brows','Brow_Up_L',[3,'now'],[21,.8],[98,.8],[124,0]), P('brows','Brow_Down_R',[3,'now'],[21,.5],[98,.5],[124,0]),
         P('mouth','Mouth_Doya02',[8,'now'],[30,.8],[98,.8],[128,0])]),
 dict(beat='effort', length=54, hold=[9, 39], use='strain up to the blow: frame 39 is the contact', ends_on='neutral',
  gaze=[[0,0,0]], head=[[0,0,0,0],[24,5,0,0],[39,6,0,0],[54,0,0,0]],
  drift=dict(shapes=['Brow_Angry_L','Brow_Angry_R'], amount=.05, every=60),
  parts=[*LR('brows','Brow_Angry',[0,'now'],[7,1],[39,1.2],[54,0]), P('lids','Eye_Hostility',[0,'now'],[7,.8],[39,1],[53,0]), P('mouth','Mouth_Angry03',[2,'now'],[9,.7],[39,.9],[54,0])]),
 dict(beat='relief', length=132, hold=[58, 104], slow=True, use='it is over', ends_on='neutral',
  gaze=[[0,0,0]], head=[[0,0,0,0],[24,-3,0,0],[56,4,0,2],[104,2,0,3],[132,0,0,0]],
  drift=dict(shapes=['Mouth_Smile01'], amount=.05, every=77),
  parts=[*LR('lids','Eye_WinkB',[0,'now'],[10,1],[26,1],[46,0]), *LR('brows','Brow_Trouble',[2,'now'],[16,.6],[28,.6],[50,0]),
         P('mouth','Mouth_A01',[4,'now'],[18,.4],[26,.4],[42,0]), P('mouth','Mouth_Smile01',[34,'now'],[58,.7],[104,.7],[132,0])]),
]
json.dump(dict(about='H01 face timing. 60 frames a second. Weights 0 to 1 (a few go past 1, as in face_shapes.json).', beats=B), open(sys.argv[1], 'w'), indent=1)
