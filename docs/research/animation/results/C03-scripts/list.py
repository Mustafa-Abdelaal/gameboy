import os as _os
_HERE=_os.path.dirname(_os.path.abspath(__file__))
_REPO=_os.environ.get('GAMEBOY_REPO', _os.path.abspath(_os.path.join(_HERE,'..','..','..','..','..')))

import sys; sys.path.insert(0,_HERE)
from rsrc import load
import os
base=_os.path.join(_REPO,'assets','characters')+'/'
for cid in sorted(os.listdir(base)):
    p=base+cid+f'/{cid}_imported.res'
    if not os.path.exists(p): continue
    try:
        _,_,res=load(p); data=res[-1][2]['_data']
    except Exception as e: print(cid,'ERR',e); continue
    names=[n for n in data if any(k in n for k in ('Hit','Stun','Break','Die','Dead','Death','Down','Weak','Block','Guard','Revive','Dodge','Defend','Parry'))]
    print(cid, len(data), names)
