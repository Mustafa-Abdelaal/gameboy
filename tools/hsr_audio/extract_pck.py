import sys;import os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import akpk
pck,out,kind,n=sys.argv[1:5]
l,b,s,e=akpk.parse(pck)
ents={'b':b,'s':s}[kind]
for en in ents[:int(n)]:
    open(f'{out}/{en[0]}.{"bnk" if kind=="b" else "wem"}','wb').write(akpk.blob(pck,en))
