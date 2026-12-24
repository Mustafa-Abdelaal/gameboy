from limits import *
if __name__=='__main__':
    print('lid edges above/below iris centre (rest) per shape, mm change from rest')
    b=measure(0,0); 
    for n in ['Eye_WinkA_L','Eye_WinkB_L','Eye_WinkC_L','Eye_Ha','Eye_Jito','Eye_Wail','Eye_Hostility','Eye_Tired','Eye_WUp','Eye_WDown','Eye_Lowereyelid']:
        o=[]
        for w in (-.5,-.25,.25,.5,.75,1):
            m=measure(0,0,1,{n:w}); o.append(f"{w}: top {m['lidTop']-b['lidTop']:+.1f} bot {m['lidBot']-b['lidBot']:+.1f}" if m['lidTop'] else f'{w}: none')
        print(n,' | '.join(o))
