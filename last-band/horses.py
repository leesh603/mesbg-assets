# Finds the horse under a rider in the ten large poses (game/details/<id>.png), so that another coat can be laid on it.
#   python3 horses.py look <id> ...   overlay of what was found, for the eye (/tmp/horse_<id>.png)
import sys, json, os
import numpy as np, cv2
from PIL import Image
W,H=320,240
def load(i):
    p='game/details/%s.png'%i
    return np.asarray(Image.open(p if os.path.exists(p) else 'game/%s.png'%i).convert('RGBA')).astype(np.float32)
def hsv(a):
    c=a[...,:3]; mx=c.max(-1); mn=c.min(-1); d=np.maximum(mx-mn,1e-3)
    r,g,b=c[...,0],c[...,1],c[...,2]
    h=np.where(mx==r,((g-b)/d)%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))*60
    return h,(mx-mn)/np.maximum(mx,1),mx
def lum(a): return a[...,0]*.3+a[...,1]*.59+a[...,2]*.11
def comps(m):
    n,l,s,c=cv2.connectedComponentsWithStats(m.astype(np.uint8),connectivity=4); return n,l,s,c
KIND={ # what the coat looks like in the painting
 'rohan_rider':'umber','rohan_redshield':'brown','arnor_knight':'brown','gondor_knight':'black',
 'aragorn_mounted':'brown','eomer':'brown','eowyn_mounted':'brown','grimbold_mounted':'brown',
 'glorfindel_mounted':'white','theoden':'white','gandalf_white_mounted':'white','elrond_mounted':'white','erkenbrand_mounted':'white','elfhelm_mounted':'white','gandalf_mounted':'grey',
 'aragorn_blackgate_mounted':'black','gamling_mounted':'black','deorwine_mounted':'black'}
def coat(a,kind):
    h,s,v=hsv(a); on=a[...,3]>128; L=lum(a)
    if kind=='brown': return on&(((h<38)|(h>350))&(s>.38)&(v>62)&(L>38))
    if kind=='umber': return on&((h<42)|(h>345))&(s>.24)&(v>36)&(L>24)
    if kind=='white': return on&(s<.30)&(L>88)
    if kind=='grey': return on&(s<.22)&(L>62)
    green=(h>62)&(h<185)&(s>.13)
    return on&(s<.40)&(L>30)&(L<150)&~green
# The pieces that are horse, per pose: numbers of `label`, or a place on that picture as it was read (x,y at 2576 wide).
KEEP={
'theoden':[[29,89,25,46,53,56,69,117,118,126,150,151,152,153],[37,83,34,52,54,65,74,122,136,172,173,196],[37,71,36,51,52,66,74,126,127,169,170,181],[23,109,51,60,66,69,107,116,124,131,141,171,172],[33,78,30,51,54,63,76,112,116,135,161,169,174,175],
 [58,103,61,67,78,80,85,98,139,143,152,174,175,176],[40,88,38,63,66,79,94,141,145,185,186,187],[40,94,33,57,60,74,86,112,117,121,150,155,156,158],[45,126,57,75,78,79,117,127,132,146,147,165,166],[40,54,60,71,76,93,98,101,105,114,125,126,128]],
'gandalf_white_mounted':[[39,53,50,70,66,82,102,120,125,131,137,152,160,191,165,183],[55,98,105,122,127,124,139,151,166,182,213,203],[69,97,98,110,114,116,133,127,150,187,196],[21,22,49,52,61,59,89,106,119,154,166,197],[51,76,103,102,125,113,120,101,148,153],
 [70,90,104,109,121,129,137,148,163,169,203,167,197],[(868,198),75,98,70,125,95,110,149,160,191,193,121],[(1370,183),74,85,102,108,123,125,144,156,165,177,179],[40,(1904,139),65,64,94,92,158,186,200],[34,66,80,90,74,122,128,108,134,135]],
'erkenbrand_mounted':[[18,13,55,58,56,67,79,86,143,157,138,144],[19,11,49,50,54,62,69,75,122,127,123,114,135],[43,40,67,68,81,85,88,148,152,139],[6,2,23,25,16,18,65,104,99,97,126,146],[21,30,51,67,62,83,76,117,138,131,143],
 [37,25,65,67,69,73,96,132,154,170,165],[37,43,68,70,82,94,105,167,157,172],[27,19,61,62,69,85,105,141,159,134,138],[15,14,48,50,31,32,83,117,99,111,148,167],[38,68,75,98,104,123,73,120,124,121,63]],
'elrond_mounted':[[57,47,136,139,131,177,247,282,277,301,349,333],[42,49,102,132,120,172,187,197,305,369,271,393],[92,88,139,163,180,217,212,221,317,353,394,421],[10,14,44,45,68,71,148,314,347,363,266,267],[63,92,120,178,171,255,202,138,284,373,330,326],
 [90,100,160,177,170,226,243,272,376,421,367,381],[58,69,124,159,155,202,206,199,317,375,329,350],[35,34,108,144,130,193,218,238,341,424,289,325],[49,26,73,63,59,68,149,331,344,368,254,215],[69,134,119,176,188,259,141,132,246,280,310]],
'elfhelm_mounted':[[38,57,58,74,86,100,155,170,134,132],[35,51,45,52,75,62,(683,291),163,135,133],[(1414,199),73,57,85,119,59,74,127,136,164],[17,31,26,47,48,60,127,167,180,107,90],[19,41,58,56,88,59,68,147,122,124],
 [61,80,69,81,97,102,115,147,181,136,165],[25,50,40,52,80,74,89,139,138],[32,50,46,52,65,67,78,126,134,149,119,109],[29,49,40,47,65,123,162,177,110,105],[26,49,59,67,84,109,68,74,129,103]],
'gandalf_mounted':[[48,42,70,90,105,118,128,123,156,150],[43,56,68,81,117,100,113,137,192,194],[57,95,72,98,118,130,131,132,124,200,178],[(1860,160),62,77,89,93,101,114,139,144,158,186,163],[26,50,53,61,73,55,81,111,84,67,139,126],
 [98,129,134,150,161,180,192,203,210,250,255,258],[43,70,105,115,114,106,81,130,185,193,195],[66,93,97,101,137,122,168,131,95,146,183,193,205],[51,50,54,64,69,76,78,102,103,99,111,107],[25,49,54,74,100,53,(2231,292),95,69]],
'glorfindel_mounted':[[17,25,66,71,74,85,105,134,180,214,164,205,251],[18,22,63,74,81,108,71,198,244,190,217],[43,48,81,93,112,128,113,176,218,180,230],[1,14,39,34,50,56,184,204,227,139,117],[47,90,107,118,161,134,181,211,174,195],
 [41,37,83,90,102,114,89,217,189,223,171,199,206],[26,38,59,83,94,147,123,170,180,221,190,253],[33,42,78,90,101,129,97,202,241,248,201,233],[15,(1899,38),11,35,40,71,78,92,101,126,208,247,217,267,153,173,135,319],[41,61,107,134,148,191,125,137,129,203]]}
MORE={
'eomer':[[293,180,186,267,286,356,384,393],[290,165,298,387,433,439],[266,188,278,304,403,422],[382,192,284,416,434],[251,163,322,418,449],
 [285,167,269,377,381],[324,218,384,414,429,450],[295,190,301,359,395,399],[306,40,216,312,344],[114,169,246,266,283]],
'eowyn_mounted':[[120,131,179,117,176,54,64,103,88,75,158],[113,126,187,145,189,117,55,56,65],[97,111,165,110,145,55,63,90,75,71],[156,155,217,146,148,40,41,68,91,125],[88,110,179,112,160,39,50],
 [137,140,211,127,192,67,64,100,76],[112,128,180,148,138,144,59,64,75,96,72],[119,131,166,121,34,35,81,44,(1394,185)],[161,162,205,132,124,26,27,46,119],[96,98,164,113,52,72,154]],
'grimbold_mounted':[[230,335,361,358,352,276,50,116,113,148,217,254],[235,365,346,382,334,31,95,109,144,225,253,273],[198,368,402,401,359,88,119,125,167,223,271,296,315],[304,365,364,247,236,15,37,29,70,136,317],[156,294,358,323,362,45,99,(2464,222),159,205],
 [265,398,426,384,428,101,145,150,173,277,308,317],[140,316,353,315,36,88,97,127,204],[210,332,327,276,312,29,90,107,126,196,228,231,286],[270,309,308,211,208,21,62,40,96,160,279],[124,307,275,63,110,185,198,137]],
'aragorn_blackgate_mounted':[[276,315,414,424,461,431,442,66,92,63,146,224,123],[270,414,499,424,426,70,82,101,105,167,140,235,268],[220,363,401,402,364,385,406,146,151,168,216,213,253],[409,465,517,410,402,46,41,104,134,186,135,200,291],[155,306,394,454,413,406,84,93,116,138,214,158,215],
 [313,400,432,422,401,162,163,179,225,223,197,283],[187,250,335,380,433,386,419,431,81,79,96,118,180,170,176],[290,401,419,421,375,368,65,71,93,155,255,271],[273,295,299,301,246,182,39,52,80,117,165,171],[126,289,245,278,75,117,112,135,176,184,173,119]],
'gamling_mounted':[[459,482,563,573,556,574,272,260,337,305,334],[467,484,603,571,620,306,261,251,321,343,292],[483,496,687,610,615,350,324,311,317,426,383],[516,480,547,577,390,393,251,195,261,322],[401,420,574,556,569,632,361,323,326,488],
 [527,528,586,596,572,289,287,269,342],[486,458,559,530,568,224,223,219,275,298],[437,501,528,489,499,232,207,208,278],[533,502,585,364,323,206,167,140,207,294],[426,392,501,516,298,259,268,281,340,384,412,414,561,570]],
'deorwine_mounted':[[578,801,791,855,822,826,798,211,279,317,330,246,331,369,533],[568,826,819,864,815,192,328,390,419,533],[560,778,859,856,785,307,361,341,490,581],[718,856,674,846,834,575,627,528,85,136,185,376],[402,431,658,756,763,700,741,143,175,289,511],
 [760,706,917,975,868,969,336,376,442,547,478,530,775,703],[450,683,741,730,690,144,248,267,343,417],[570,702,744,661,785,817,805,722,119,136,237,302,202,312,471],[816,690,835,497,99,110,227,351],[589,419,461,716,736,767,722,208,321,372,556]],
'aragorn_mounted':[[89,214,119,206,22],[133,245,177,256,29,111],[122,232,172,217,45,115],[191,276,120,123,21,3,80],[71,185,193,117,181,21],[120,214,155,216,53,124],[95,238,162,243,13,72],[124,214,133,184,16,96],[161,250,110,107,126,42,21,92],[71,110,26,178]]}
KEEP.update(MORE)
KEEP.update({ # ordinary cavalry
'rohan_rider':[[240,193,79,319],[203,238,5,215,311],[285,294,114,185,413],[279,144,190,225,341,349,254,(1848,125)],[218,258,188],[274,269,49,356,387,377,371],[262,277,41,333,363,354],[248,301,82,367],[212,231,15,302],[223,241,156]],
'rohan_redshield':[[272,396,439,366,427,71,160,196,220,271,332],[274,383,94,258],[205,450,443,420,200,234,251,304],[306,385,442,270,29,145,197,233],[277,392,383,192,326],[257,461,453,422,186,254,283,502],[249,412,459,377,148,185,70,346,496],[331,379,303,363,137,117,222],[337,438,516,453,361,65,253,47],[166,354,373,335,(2447,290)]],
'arnor_knight':[[430,541,614,555,608,609,224,295,277,439],[434,459,590,635,554,648,215,272,451,491],[377,390,520,599,532,295,296,400],[679,558,732,765,532,569,162,248],[431,386,523,558,580,412,369,429,448,283],[414,378,501,557,468,523,205,229],[361,356,481,559,518,562,367,228,355,295],[454,429,606,565,632,202,203,590],[690,604,718,719,728,453,66,67],[349,434,466,490,162,411,420,329]],
'gondor_knight':[[533,730,819,825,806,251,178,141,165,355,314,434],[502,757,834,840,783,275,202,215,187,360,470],[193,184,388,361,374,158,136,151,195,214,163],[585,687,719,599,594,148,83,117,193,52,60,335],[260,675,573,678,720,224,168,213,190,335,270,444],
 [518,669,737,680,656,284,225,222,221,348,381,494],[336,651,582,638,669,266,192,242,204,340,337,398],[424,613,682,635,673,212,165,293,162,177,399,328],[604,689,701,549,497,209,137,232,118,115,327,581],[236,473,541,170,107,228,181,305,230,577]]})
# Mane and tail among them.
HAIR={
'theoden':[[29,89],[37,83],[37,71],[23,109],[33,78],[58,103],[40,88],[40,94],[45,126],[40,54]],
'erkenbrand_mounted':[[86,18],[75,19],[88,43],[104,6],[76,21],[96,37],[105,37],[105,27],[117,15],[73,120,38]],
'eomer':[[293],[290],[266],[382],[251],[285],[324],[295],[306],[169]],
'eowyn_mounted':[[120,64],[113,55],[97,55],[156,40],[88,39],[137,67],[112,59],[119,34],[161,26],[96,52]],
'grimbold_mounted':[[230,50],[235,31],[198,88],[304,15],[156,45],[265,101],[140,36],[210,29],[270,21],[124,63]],
'elfhelm_mounted':[[86,38],[62,35],[59,(1414,199)],[127,17],[59,19],[102,61],[74,25],[67,32,126],[123,29],[68,26]],
'elrond_mounted':[[247,57],[197,42],[221,92],[314,14],[138,63],[272,100],[199,58],[238,35],[331,49],[132,69]],
'glorfindel_mounted':[[134,25],[71,18],[113,43],[184,14],[134,47],[89,217,41],[123,170,26],[97,33],[208,247,15],[125,41]],
'gandalf_white_mounted':[[137,39],[151,55],[127,69],[166,21],[120,51],[148,70],[121,(868,198)],[144,(1370,183)],[186,40],[108,34]],
'gandalf_mounted':[[123],[100,43],[124,57],[158,(1860,160)],[67,26],[203,98],[81,43],[131,66],[102,51],[69,25]],
'gamling_mounted':[[459],[467],[483],[516],[401],[527],[486],[437],[533],[426]],
'deorwine_mounted':[[578,801],[568],[560],[718,856],[402],[760,706],[450],[570,702,744],[816],[589,419]],
'aragorn_blackgate_mounted':[[276,315,414,66],[270,70,101],[220,146],[409,46,134],[155,84],[313,162],[187,250,335,81],[290,65],[273,295,52],[126,289,75]]}
HAIR.update({'arnor_knight':[[439],[459],[377],[679],[431],[414],[361],[454],[690],[349]],
'gondor_knight':[[533,178],[502,202],[193,136],[585,83],[260,168],[518,225],[336,192],[424,165],[604,137],[236,107]]})
# Where cloth or a staff runs into the horse without a line between: boxes of a pose (x0,y0,x1,y1) that are not horse.
NOT={'eomer':{0:[(0,0,204,128),(102,118,160,155)],1:[(0,0,200,125)],2:[(0,0,200,130)],3:[(0,0,176,130)],4:[(0,0,183,130),(108,118,175,156),(177,97,222,162)],7:[(106,115,161,160)],8:[(152,75,198,139)],9:[(0,0,190,109),(128,100,206,153),(90,141,148,178)]},
 'rohan_redshield':{9:[(160,30,218,120)]},'gandalf_mounted':{3:[(112,96,152,141)],5:[(135,100,179,152)],8:[(90,112,160,152)]},'glorfindel_mounted':{1:[(80,92,137,133)],5:[(70,90,140,134)]},'gandalf_white_mounted':{5:[(180,70,196,97)]}}
# The same for a blade: (pose, from, to, width) in the pose's own pixels.
CUT={'rohan_rider':[(1,(104,175),(168,129),8),(1,(168,129),(272,42),8),(2,(170,138),(312,141),8),(3,(148,115),(281,58),8),(4,(164,141),(299,181),8),(5,(152,134),(291,109),8),(7,(174,136),(110,177),8),(8,(110,169),(258,9),8),(9,(164,156),(284,230),8)],
 'arnor_knight':[(4,(190,138),(262,157),6),(6,(195,121),(262,152),6)],
 'rohan_redshield':[(4,(168,142),(290,190),8),(3,(175,90),(262,44),7),(9,(170,154),(285,217),8)],'gandalf_mounted':[(1,(153,126),(109,174),8),(3,(137,116),(109,170),7),(4,(157,147),(202,177),7),(7,(153,114),(112,150),7)],'gandalf_white_mounted':[(6,(185,147),(244,190),8)]}

def pick(q,f,l,n,s):
    if isinstance(q,int): return q
    x,y=q[0]*.6211-f%5*W,q[1]*.6211
    return min((np.min(np.hypot(*(np.argwhere(l==j)-(y,x)).T)),j) for j in range(1,n) if s[j][4]>=40)[1]
def find(i,f,a,parts=False):
    k=KIND[i]; m=coat(a,k); n,l,s,c=comps(m); on=a[...,3]>128; L=lum(a); hh,ss,vv=hsv(a)
    keep={pick(q,f,l,n,s) for q in KEEP[i][f]}; hair={pick(q,f,l,n,s) for q in HAIR.get(i,[[]]*10)[f]}
    good=np.isin(l,list(keep)); mane=np.isin(l,list(hair)); bad=np.isin(l,[j for j in range(1,n) if s[j][4]>=40 and j not in keep])
    far=lambda z: cv2.distanceTransform((~z).astype(np.uint8),cv2.DIST_L2,5)
    dg,db=far(good),far(bad)
    for j in range(1,n): # crumbs belong to whatever lies nearest
        if s[j][4]<40:
            p=l==j
            if dg[p].min()<5 and dg[p].min()<=db[p].min(): good|=p
    # What lies between the pieces: shadow, and the cream in a white tail, but no strap, gold or cloth.
    if k in('white','grey'): soft=on&(L>34)&((ss<.34)|((hh>18)&(hh<56)&(ss<.56)&(L>95)))
    elif k in('brown','umber'): soft=on&(L>22)&(((hh<40)|(hh>345))&(ss>.3)&(vv<190))
    else: soft=on&(L>14)&(ss<.45)&(L<120)&~((hh>62)&(hh<185)&(ss>.13))
    dg,db=far(good),far(bad); good|=soft&~bad&(dg<3.2)&(dg<db)
    # The extended foreleg shares a connected patch with the saddlecloth.
    if i=='eomer' and f in (1,2):
        x,y=(193,164) if f==1 else (192,178)
        good[y:,x:] |= soft[y:,x:] | m[y:,x:]
    for c in CUT.get(i,[]):
        if c[0]==f:
            z=np.zeros((H,W),np.uint8); cv2.line(z,c[1],c[2],1,c[3]); good&=z==0
    for x0,y0,x1,y1 in NOT.get(i,{}).get(f,[]): good[y0:y1,x0:x1]=False
    if not parts: return good
    rest=np.isin(l,list(keep-hair))
    hair_mask=good&(far(mane)<=far(rest)) if hair else good&False
    if i=="eomer" and f in (4,5):
        # Tail and hind leg share one label here. Follow the diagonal edge,
        # so the pale tail never changes the stocking in just one stride.
        y,x=np.ogrid[:H,:W]
        hair_mask &= (x < 104-.57*(y-130)) & (y < 198)
    if i=="theoden" and f!=9:
        # Shadowed far legs are less bright than the white coat selection.
        good[174:] |= soft[174:] & (ss[174:]<.27) & (L[174:]>48)
    return good,hair_mask
# Coats from shadow to light, then mane and tail.
def ramp(t): return np.array([[int(h[k:k+2],16) for k in (0,2,4)] for h in t.split()],np.float32)
COATS={
 'shadowfax':(ramp('4a5464 8794a6 bcc8d4 e4ebf1 ffffff'),ramp('6e7a8c a9b6c6 dbe4ec f6fafc ffffff')),
 'brego':(ramp('1c0c07 47200f 783a1a a55f2e d39a5e'),ramp('0b0807 1c1512 352a25 54463d 7d6c5e')),
 'firefoot':(ramp('360d04 7e2608 bd450e e6752a ffb566'),ramp('6b3d10 b07a2c dcb260 f5dc9c fff6d8')),
 'hasufel':(ramp('14171c 30353e 525964 7f8894 b6bec8'),ramp('08090c 14161b 262a31 3f444d 666d78')),
 'grey':(ramp('26262d 50515c 7f818d adb0ba d8dadf'),ramp('4c4d56 83848e b5b6bd dcdde0 f6f6f6')), # plain horses under those whose painting shows the white one
 'chestnut':(ramp('2c1207 63300f 97552a c48b4f e8c391'),ramp('3a1c0a 7a4a1e b98544 e0b878 f6e0b4')),
 'dun':(ramp('35200f 73502a ab7f47 d3aa74 efd6ae'),ramp('0c0908 201813 3a2d26 5b4b41 85756a')),
 'bay':(ramp('190e09 3c2215 64402a 916445 c09672'),ramp('0c0908 201813 3a2d26 5b4b41 85756a'))}
WEAR={'shadowfax':['gandalf_mounted'],'brego':['theoden','eomer','eowyn_mounted','aragorn_blackgate_mounted','gamling_mounted'],'firefoot':['eomer'],
 'hasufel':['theoden','eomer','eowyn_mounted','elfhelm_mounted','deorwine_mounted','grimbold_mounted','gamling_mounted','erkenbrand_mounted'],
 'plain':{'gandalf_white_mounted':'grey','glorfindel_mounted':'chestnut','elrond_mounted':'bay','aragorn_mounted':'dun'},
 # ordinary riders draw one of three horses by their own name: the painted one, 1 or 2
 '1':{'rohan_rider':'chestnut','rohan_redshield':'bay','arnor_knight':'bay','gondor_knight':'bay'},'2':{'rohan_rider':'grey','rohan_redshield':'grey','arnor_knight':'grey','gondor_knight':'grey'}}
def scale(A,M):
    """light of every pose on one scale, half by rank, so that a white and a black horse fill the same ramp"""
    L=lum(A); v=np.sort(L[M]); lo,hi=np.percentile(v,[3,98]); t=np.clip((L-lo)/(hi-lo),0,1)
    return .55*t+.45*np.searchsorted(v,L)/len(v)
def lay(A,M,Z,coat):
    out=A.copy()
    for m,r in ((M&~Z,COATS[coat][0]),(Z,COATS[coat][1])):
        if m.sum()<50: continue
        t=scale(A,m)*(len(r)-1); k=np.minimum(t.astype(int),len(r)-2); w=(t-k)[...,None]; c=r[k]*(1-w)+r[k+1]*w; out[m,:3]=c[m]
    return out
def masks(i,A):
    M=np.zeros(A.shape[:2],bool); Z=M.copy()
    for f in range(10): M[:,f*W:f*W+W],Z[:,f*W:f*W+W]=find(i,f,A[:,f*W:f*W+W],True)
    return M,Z
if __name__=='__main__' and sys.argv[1]=='look':
    for i in sys.argv[2:]:
        A=load(i); im=Image.new('RGB',(W*5,H*2),(70,76,70))
        for f in range(10):
            a=A[:,f*W:f*W+W]; m,z=find(i,f,a,True); b=a.copy(); b[m]=b[m]*.35+np.array([255,0,220,255])*.65; b[z]=b[z]*.6+np.array([0,200,255,255])*.4
            c=Image.fromarray(b.astype(np.uint8),'RGBA'); im.paste(c,(f%5*W,f//5*H),c)
        im.save('/tmp/horse_%s.png'%i)

if __name__=='__main__' and sys.argv[1]=='label':
    from PIL import ImageDraw
    for i in sys.argv[2:]:
        A=load(i); im=Image.new('RGB',(W*5*2,H*2*2),(70,76,70)); d=ImageDraw.Draw(im)
        rng=np.random.RandomState(3)
        for f in range(10):
            a=A[:,f*W:f*W+W]; m=coat(a,KIND[i]); n,l,s,c=comps(m); b=a.copy()
            for j in range(1,n):
                if s[j][4]>=40: b[l==j]=b[l==j]*.45+np.append(rng.randint(60,256,3),255)*.55
            t=Image.fromarray(b.astype(np.uint8),'RGBA').resize((W*2,H*2),0); at=(f%5*W*2,f//5*H*2); im.paste(t,at,t)
            for j in range(1,n):
                if s[j][4]>=40:
                    ys,xs=np.where(l==j); k=np.argmin((xs-c[j][0])**2+(ys-c[j][1])**2); d.text((at[0]+xs[k]*2-6,at[1]+ys[k]*2-6),str(j),fill=(255,255,255),stroke_width=2,stroke_fill=(0,0,0))
        im.crop((0,0,3200,480)).save('/tmp/lab_%s_0.png'%i); im.crop((0,480,3200,960)).save('/tmp/lab_%s_1.png'%i)

if __name__=='__main__' and sys.argv[1]=='try':
    for i in sys.argv[2:]:
        A=load(i); M,Z=masks(i,A); todo=[c for c in ('shadowfax','brego','firefoot','hasufel') if i in WEAR[c]]+[WEAR[k][i] for k in ('plain','1','2') if i in WEAR[k]]
        im=Image.new('RGB',(W*5,H*2*len(todo)),(70,76,70))
        for n,c in enumerate(todo):
            B=lay(A,M,Z,c)
            for f in range(10):
                t=Image.fromarray(B[:,f*W:f*W+W].astype(np.uint8),'RGBA'); im.paste(t,(f%5*W,(n*2+f//5)*H),t)
        im.save('/tmp/coat_%s.png'%i)

if __name__=='__main__' and sys.argv[1]=='bake':
    # One strip of ten poses for each rider and coat, beside the other sheets, and a table of who wears what. A steed that
    # is not in the table is the horse of the painting itself (Asfaloth, Aragorn's Brego, the white wizard's Shadowfax).
    book={}
    for c,w in WEAR.items():
        for i in w:
            coat_name=w[i] if isinstance(w,dict) else c; A=load(i); M,Z=masks(i,A); B=lay(A,M,Z,coat_name)
            Image.fromarray(np.clip(B,0,255).astype(np.uint8),'RGBA').save('game/field/coat_%s_%s.png'%(i,coat_name),optimize=True)
            book.setdefault(i,{})['' if c=='plain' else c]=coat_name
    json.dump(book,open('game/coats.json','w'),indent=1,sort_keys=True); print(sum(map(len,book.values())),'strips')
