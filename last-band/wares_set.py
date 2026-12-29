# What each icon is made of. Read by wares.py.
@icon('relics/relic_mathom.png')
def _(p):
    p.put(rect(40,36,14,30),PARCH,6,'cloth'); p.put(ell(47,36,7,3),PARCH,3,'cloth')
    p.put(line([(66,60),(76,24)],7,6),STEEL,3); p.put(ell(77,21,8,6,15),STEEL,5)
    p.put(ell(92,46,12),BLUE,12,'none',0,.8); p.put(line([(28,58),(34,32),(26,24)],4,3),GOLD,2)
    p.put(poly([(12,58),(100,52),(118,62),(30,70)]),hexes('0a0503','160b06','22120a','2e1a0e','3a2414'),1,'none',0,0)
    p.put(poly([(12,58),(30,70),(30,112),(14,96)]),WOOD,3,'wood',.12,.05,-.12)
    p.put(poly([(30,70),(118,62),(114,104),(30,112)]),WOOD,3,'wood',.13,.08)
    for a,b in (((30,84),(116,76)),((30,98),(115,90))): p.flat(line([a,b],1.2),(28,14,6),.8)
    for x in (36,104):
        k=-(x-30)*8/88; p.put(poly([(x,69.5+k),(x+9,68.7+k),(x+9,110+k),(x,111+k)]),GOLD,2.4,gloss=.4)
        for y in (74,90,106): p.put(ell(x+4.5,y+k,1.8),GOLD,1.8,base=.15,cast=1)
    p.put(rect(66,64,15,19,3),GOLD,3,gloss=.5); p.flat(ell(73.5,71,2.4),(20,10,4)); p.flat(rect(72.4,71,2.2,7),(20,10,4))

@icon('relics/relic_pipeweed.png')
def _(p):
    for a,l in ((-150,40),(-118,44),(-88,40),(-60,36)): leaf(p,44,64,a,l,9)
    p.put(line([(38,96),(60,92),(84,74),(112,44)],8,4.5),WOOD,3.5,'wood',.1,.45)
    p.put(line([(104,53),(114,42)],5.6,5),BLACK,2.5)
    p.put(blob([(20,66),(18,92),(28,108),(44,108),(54,92),(54,66)]),CLAY,14,'leather',.05,.5,-.03)
    p.put(ell(37,66,18,6),CLAY,3,gloss=.4); p.put(ell(37,66,13,4),hexes('140604','3a1206','8a2c0a','e06a1a','ffd070'),3,'leather',.4,.2)
    p.glow(37,65,12,(120,50,0),.8)
    for q,w in (([(37,58),(30,46),(40,34),(32,20)],3.2),([(41,56),(48,44),(42,30)],2.2)): p.flat(line(q,w,.8),(214,218,224),.75)

def tome(p,cover,trim,ang=-10,worn=False):
    def r(m): return spin(m,ang)
    p.put(r(rect(26,18,78,94,3)),cover,3,'leather',.05,.05,-.25)
    p.put(r(rect(30,100,72,9)),PARCH,1,'wood',.16,.0,.0); p.put(r(rect(96,20,7,88)),PARCH,1,'woodv',.16,.0,-.05)
    p.put(r(rect(24,14,74,88,3)),cover,4,'leather',.035 if worn else .06,.18)
    p.put(r(rect(24,14,11,88,3)),cover,5,'leather',.08,.2,-.06)
    for y in (26,46,68,88): p.put(r(rect(23,y,13,4,2)),trim,2)
    for x,y in ((82,14),(82,86)): p.put(r(poly([(x,y),(x+16,y),(x+16,y+16)] if y<50 else [(x+16,y),(x+16,y+16),(x,y+16)])),trim,2.4,gloss=.5)
    return r
@icon('relics/relic_red_book.png')
def _(p):
    r=tome(p,RED,GOLD)
    p.put(cut(r(rect(42,24,46,68,3)),r(rect(44.5,26.5,41,63,2))),GOLD,1.4,cast=1)
    p.put(cut(r(ell(65,58,15)),r(ell(65,58,12))),GOLD,1.6,cast=1); p.put(r(poly([(65,47),(68,55),(76,58),(68,61),(65,69),(62,61),(54,58),(62,55)])),GOLD,2,cast=1)
    p.put(r(rect(92,50,14,16,2)),GOLD,3,gloss=.6); p.put(r(line([(70,102),(72,118)],5,4)),RED,2,'cloth',base=.1)
@icon('relics/relic_mazarbul.png')
def _(p):
    r=tome(p,hexes('120e0c','2e2620','50443a','766658','aa9a86'),IRON,8,True)
    p.put(cut(r(rect(42,22,48,72,2)),r(rect(45,25,42,66,2))),IRON,1.6,cast=1)
    for q in ([(56,38),(56,76)],[(56,38),(66,48)],[(56,50),(66,60)],[(74,38),(74,76)],[(74,56),(82,46)],[(74,56),(82,66)]): p.put(r(line(q,3.2)),STEEL,1.6,cast=1)
    p.flat(r(line([(34,22),(58,54),(50,70),(92,100)],3,1)),(10,6,5)); p.flat(r(line([(35,21),(59,53),(51,69),(92,98)],1)),(170,150,130),.7)
    for x,y,q in ((84,84,8),(74,92,5),(90,70,3.5),(46,88,4)): p.flat(ell(x,y,q,q*.8,20),(84,10,8),.75,True)
    p.flat(cut(blank()+0,blank()),(0,0,0),0); m=r(poly([(98,14),(80,13),(90,24),(98,40)])); k=1-m.astype(np.float32)/255; p.a*=k

@icon('relics/relic_thrush.png')
def _(p):
    p.put(blob([(12,112),(22,92),(52,88),(92,92),(116,110),(90,120),(36,121)]),STONE,14,'stone',.14,.1)
    for x in (56,66): p.put(line([(x,82),(x+1,96)],2.8),CLAY,1.4); p.put(line([(x-5,97),(x+7,97)],2),CLAY,1)
    p.put(poly([(28,82),(8,104),(18,106),(44,88)]),LEATHER,4,'fur',.1,.05)
    p.put(blob([(28,78),(36,54),(58,34),(84,34),(92,52),(84,76),(60,88),(38,88)]),PARCH,18,'fur',.05,.05,.02)
    p.put(blob([(22,86),(30,58),(50,42),(66,46),(62,68),(42,82)]),LEATHER,10,'fur',.12,.08)
    for i in range(3): p.flat(line([(28+i*6,82-i*3),(46+i*5,66-i*5),(58+i*2,52-i)],1.2),(34,18,8),.8,True)
    p.put(blob([(62,40),(66,20),(82,12),(98,20),(100,34),(88,46)]),LEATHER,12,'fur',.08,.1)
    p.put(blob([(80,42),(88,32),(100,32),(96,44),(86,52)]),PARCH,8,'fur',.05,.05)
    p.put(poly([(97,24),(116,31),(97,33)]),GOLD,3)
    p.flat(ell(90,24,3.4),(14,10,10)); p.flat(ell(89,22.8,1.2),(255,255,255))
    for x,y in ((72,54),(80,60),(70,64),(78,70),(66,74),(74,79),(86,50),(62,82),(84,68)): p.flat(ell(x,y,2,2.8,20),(66,38,20),.85,True)

@icon('relics/relic_druedain_drum.png')
def _(p):
    p.put(poly([(22,44),(106,44),(94,104),(34,104)]),WOOD,16,'woodv',.16,.1); p.put(ell(64,104,30,9),WOOD,8,'wood',base=-.15)
    p.put(both(join(ell(64,104,30,9),rect(20,50,90,54)),poly([(22,44),(106,44),(94,104),(94,114),(34,114),(34,104)])),WOOD,16,'woodv',.16,.1)
    for i in range(7):
        x=26+i*12.7; b=36+i*9.3; q=36+(i+.5)*9.3
        p.put(line([(x,50),(q,104)],2),BONE,1.2,cast=1); 
        if i: p.put(line([(x,50),(b-4,104)],2),BONE,1.2,cast=1)
    for y,rx in ((74,37),): p.put(both(line([(26,y),(64,y+8),(102,y)],5),poly([(22,44),(106,44),(94,104),(34,104)])),RED,2,'cloth')
    p.put(ell(64,46,44,15),HIDE,3,'fur',.1,.1,-.1); p.put(ell(64,42,43,14),BONE,3,'leather',.07,.1,-.02)
    p.flat(cut(ell(64,42,26,8),ell(64,42,22,6.4)),(120,34,20),.85); p.flat(ell(64,42,6,2.4),(120,34,20),.85)
    p.put(line([(78,40),(114,14)],4.4,3.6),WOOD,2,'wood'); p.put(ell(77,40,8,6.4,-30),BONE,7,'leather')
    p.put(line([(104,58),(112,78)],2),LEATHER,1); p.put(spin(poly([(112,76),(107,92),(112,102),(117,92)]),-10,112,78),PALE,4,'cloth')

@icon('relics/relic_troll_purse.png')
def _(p):
    for x,y,a in ((22,108,10),(36,114,-8),(104,110,20),(92,116,0)): coin(p,x,y,10,5.4,a)
    p.put(blob([(48,40),(26,60),(16,88),(30,110),(64,115),(98,110),(112,88),(102,60),(80,40)]),LEATHER,24,'leather',.13,.1,-.02)
    p.put(blob([(48,42),(36,24),(48,18),(58,24),(66,15),(76,24),(90,20),(92,28),(80,42)]),LEATHER,8,'leather',.12,.1,.02)
    for x in (54,64,73): p.flat(line([(x,24),(x+(64-x)*.1,40)],1.6),(30,14,6),.8,True)
    p.put(line([(44,43),(64,47),(84,43)],6),HIDE,3,'cloth',.1); p.put(line([(80,45),(98,52),(94,68)],3.4),HIDE,1.7,'cloth'); p.put(line([(80,46),(88,58),(82,70)],3.4),HIDE,1.7,'cloth')
    p.put(poly([(38,70),(60,66),(64,88),(42,92)]),HIDE,2,'leather',.1)
    for i in range(5): t=i/4; p.flat(line([(36+t*21,68.5-t*4),(38+t*21,72.5-t*4)],1.3),(20,10,6)); p.flat(line([(41+t*21,90-t*4),(43+t*21,94-t*4)],1.3),(20,10,6))
    p.flat(line([(84,68),(94,84),(88,100)],1.4),(28,12,6),.7,True)

@icon('relics/relic_dragon_gold.png')
def _(p):
    for i in range(46):
        t=rng.random(); y=112-t*44; w=54*(1-(112-y)/62)+4; coin(p,64+(rng.random()*2-1)*w,y,8.5,4.6+rng.random()*2,(rng.random()-.5)*50)
    p.put(spin(join(poly([(50,34),(78,34),(74,56),(64,62),(54,56)]),rect(61.5,60,5,14),ell(64,76,12,4)),16,64,60),GOLD,7,gloss=.7); p.put(spin(ell(64,34,14,4),16,64,60),GOLD,2,base=-.25,cast=1)
    p.gem(68,48,4,5,RED,16)
    for x,y,q in ((36,88,GREEN),(92,92,BLUE),(58,102,RED)): p.gem(x,y,5.5,4.4,q)
    for x,y in ((26,104),(80,84),(48,78)): p.flat(join(line([(x-4,y),(x+4,y)],1.4,.6),line([(x,y-4),(x,y+4)],1.4,.6)),(255,255,230))
    p.glow(64,116,46,(-60,30,-40),.9)

@icon('relics/relic_bard_string.png')
def _(p):
    p.put(line([(26,112),(100,20)],4.4,3.6),BLACK,2,'wood',.1,.3); p.put(poly([(97,26),(112,6),(105,31),(101,25)]),IRON,3,gloss=.7)
    for k in (-1,1): p.put(poly([(20,118),(36,98),(36+k*9,98-6+k*4+6),(22+k*10,114-2+k*5)]),BLACK,3,'cloth',.16,.1,.08)
    p.put(spin(rect(38,42,52,44,3),-12),WOOD,10,'wood',.1,.1)
    m=spin(rect(43,46,42,36,2),-12)
    p.put(m,BONE,15,'none',0,.15,add=1.1*np.sin((yy*math.cos(.21)+xx*math.sin(.21))*2.5))
    for x in (34,82): p.put(spin(rect(x,36,12,56,5),-12),WOOD,5,'woodv',.14,.3)
    for x in (40,88): p.put(spin(ell(x,64,3),-12),GOLD,3)
    p.put(line([(80,82),(96,96),(88,108),(104,112),(116,100)],2),BONE,1); p.put(cut(ell(116,97,4),ell(116,97,2)),BONE,1)

@icon('relics/relic_beacon.png')
def _(p):
    p.put(poly([(34,66),(94,66),(104,118),(24,118)]),STONE,5,'stone',.12,.05)
    for y in (78,91,104): p.flat(line([(18,y),(110,y)],1.4),(24,24,26),.85,True)
    for y,o in ((66,0),(78,9),(91,2),(104,11)):
        for x in range(20,112,20): p.flat(line([(x+o,y),(x+o,y+13)],1.4),(24,24,26),.8,True)
    p.put(rect(26,58,76,11,2),STONE,4,'stone',.1,.1,.06)
    for a,b in (((34,58),(88,42)),((94,58),(42,40)),((50,58),(66,36)),((78,58),(60,38))): p.put(line([a,b],7,6),WOOD,3,'wood',.12,.05,-.05)
    fire(p,64,58,1.)
    p.glow(64,66,30,(120,46,0),.7)
def fire(p,x,y,k):
    f=lambda q:poly(curve([(x+a*k,y+b*k) for a,b in q],True))
    p.flat(f([(-24,-4),(-30,-22),(-18,-34),(-16,-48),(-6,-38),(2,-56),(12,-40),(20,-46),(22,-30),(30,-18),(22,-3),(0,2)]),(196,52,10))
    p.flat(f([(-18,-4),(-21,-18),(-11,-28),(-7,-38),(1,-30),(4,-44),(11,-30),(17,-32),(17,-18),(20,-10),(14,-2),(0,1)]),(250,136,22))
    p.flat(f([(-11,-3),(-12,-14),(-4,-24),(1,-32),(6,-20),(11,-14),(9,-3),(0,0)]),(255,214,82)); p.flat(f([(-5,-2),(-5,-10),(0,-19),(5,-9),(4,-2)]),(255,250,214))
    for a,b in ((-22,-52),(18,-56),(28,-40),(-30,-38)): p.flat(ell(x+a*k,y+b*k,1.7),(255,190,60))

@icon('relics/relic_thrain_key.png')
def _(p):
    r=lambda m:spin(m,42)
    p.put(r(rect(60,46,8,68,2)),STEEL,4,gloss=.6)
    p.put(r(join(rect(67,92,19,6),rect(67,102,24,7),rect(80,86,5,12),rect(86,103,5,13))),STEEL,2.4,gloss=.5)
    p.put(r(rect(56,48,16,6,2)),GOLD,3); p.put(r(rect(57,60,14,4,2)),GOLD,2)
    p.put(r(cut(poly([(64,2),(88,18),(84,40),(64,50),(44,40),(40,18)]),poly([(64,14),(77,23),(75,34),(64,39),(53,34),(51,23)]))),STEEL,5,gloss=.6)
    p.put(r(poly([(64,16),(72,26),(64,37),(56,26)])),BLUE,6,'none',0,.8,.05)
    for x,y in ((64,7),(83,20),(45,20),(80,38),(48,38)): p.put(r(ell(x,y,2.4)),GOLD,2.4,cast=1)
    p.put(line([(88,20),(104,12),(116,26),(108,46),(114,62)],3,2),LEATHER,1.5,'cloth')

@icon('relics/relic_shelob_silk.png')
def _(p):
    c=np.array((62,62)); arms=[(8,30),(40,6),(88,8),(120,40),(116,88),(82,120),(38,118),(8,84)]
    p.put(line([(4,40),(22,16),(54,6),(96,4),(122,16)],7,4),WOOD,3.5,'wood',.14,.05,-.08); p.put(line([(2,34),(6,76),(20,108),(44,124)],6,4),WOOD,3,'woodv',.14,.05,-.08)
    dark=poly(arms); p.flat(dark,(22,22,30),.93)
    for a in arms: p.put(line([a,tuple(c)],2),PALE,1,'none',0,.3,cast=0)
    for k in (.2,.36,.53,.72,.9):
        q=[tuple(c+(np.array(a)-c)*k) for a in arms]
        for i in range(8):
            m=(np.array(q[i])+np.array(q[(i+1)%8]))/2; m=m+(c-m)*.14
            p.put(line([q[i],tuple(m),q[(i+1)%8]],1.7),PALE,1,'none',0,.3,cast=0)
    for x,y in ((40,40),(90,44),(84,86),(36,84),(62,28),(100,66)): p.flat(ell(x,y,2.4),(214,240,255)); p.flat(ell(x-.8,y-.8,.9),(255,255,255))
    for k in (-1,1):
        for a,b,d in (((8,-4),(26,-20),(34,-2)),((9,0),(28,-6),(36,12)),((8,4),(24,8),(28,26)),((6,-6),(16,-26),(26,-32))):
            p.put(line([(62+k*a[0],68+a[1]),(62+k*b[0],68+b[1]),(62+k*d[0],68+d[1])],4,1.6),BLACK,2,'fur',.1,.4,.08)
    p.put(ell(62,82,14,17),BLACK,14,'fur',.08,.5,.06); p.put(ell(62,64,9.5),BLACK,9,'fur',.06,.5,.08)
    p.put(poly([(62,74),(66,82),(62,92),(58,82)]),hexes('201804','5c5410','a8a020','e0e050','ffffc0'),3,'none')
    for x in (58,66): p.flat(ell(x,59,1.8),(180,255,90))

@icon('relics/relic_ent_draught.png')
def _(p):
    p.put(blob([(12,56),(18,88),(40,112),(64,116),(88,112),(110,88),(116,56)]),WOOD,26,'wood',.18,.1)
    for q in ([(26,72),(40,98),(60,110)],[(102,70),(90,94),(72,106)]): p.flat(line(q,1.6),(40,22,10),.7,True)
    p.put(ell(64,55,53,17),WOOD,5,'wood',.14,.15,.03); p.flat(ell(64,56,44,12.6),(12,40,24))
    p.put(ell(64,58,43,11.4),GHOST,10,'cloth',.12,.5,.12); p.glow(64,58,34,(40,90,30),.7)
    for r in (32,20): p.flat(cut(ell(60,58,r,r*.27),ell(60,58,r-1.6,r*.27-1.2)),(220,255,220),.55)
    leaf(p,96,46,-60,30,8); leaf(p,96,46,-108,26,7); p.put(line([(97,44),(96,60)],3),WOOD,1.5)
    leaf(p,22,96,150,20,6)
    for x,y in ((44,34),(62,24),(76,38),(54,14)): p.flat(ell(x,y,1.8),(180,255,190),.95)

@icon('relics/relic_fireworks.png')
def _(p):
    for a in range(0,360,30):
        r=30 if a%60 else 40; x,y=80+r*math.cos(math.radians(a)),42+r*math.sin(math.radians(a))
        p.flat(line([(80+9*math.cos(math.radians(a)),42+9*math.sin(math.radians(a))),(x,y)],3.4,1),((255,190,60),(255,110,50),(150,220,255))[a//30%3]); p.flat(ell(x,y,2.6),(255,246,200))
    p.flat(poly([(80+(16 if i%2 else 7)*math.cos(i*math.pi/8),42+(16 if i%2 else 7)*math.sin(i*math.pi/8)) for i in range(16)]),(255,240,170))
    p.put(line([(12,122),(60,64)],3),WOOD,1.5,'wood')
    r=lambda m:spin(m,40,48,78)
    p.put(r(rect(37,56,22,46,2)),RED,11,'cloth',.05,.3); p.put(r(poly([(34,57),(48,34),(62,57)])),GOLD,8,gloss=.5)
    for y in (62,76,92): p.put(r(rect(36,y,24,4.6,1)),GOLD,2.3,gloss=.5)
    p.put(r(poly([(48,68),(50,71.4),(53.5,72),(51,74.6),(51.6,78),(48,76.4),(44.4,78),(45,74.6),(42.5,72),(46,71.4)])),GOLD,1.6,base=.15,cast=0)
    p.put(line([(32,96),(22,96),(24,106)],2),BONE,1)

@icon('relics/relic_erech_stone.png')
def _(p):
    p.put(blob([(10,106),(24,90),(64,84),(104,90),(119,106),(98,118),(30,118)]),STONE,12,'stone',.15,.05,-.06)
    p.put(both(ell(64,58,42),rect(0,0,128,100)),BLACK,42,'none',.0,.9,.02,.6)
    p.put(blob([(18,98),(34,88),(52,94),(72,88),(94,90),(112,100),(90,110),(40,110)]),LEAF,8,'leather',.14,.05,-.1)
    m=ell(64,58,41); band=np.exp(-((yy-(74+6*np.sin(xx*.09)))/7)**2)*(m/255.)*255
    p.flat(band.astype(np.uint8),(56,170,130),.38)
    for q,w in (([(14,92),(30,78),(24,62),(38,50)],6),([(112,94),(100,78),(108,60),(96,46)],6),([(50,100),(62,86),(56,72)],5)): p.flat(line(q,w,1),(130,250,200),.5)
    for x in (52,72): p.flat(ell(x,52,5,3.4,12 if x<60 else -12),(130,250,200),.5)
    p.flat(ell(48,36,9,5,-40),(230,240,255),.7)

def band(p,ramp,cy=70,rx=44,ry=25,w=15,a=-14,th=7,gloss=.6):
    f=lambda m:spin(m,a)
    outer=join(ell(64,cy,rx,ry),ell(64,cy+w,rx,ry),rect(64-rx,cy,2*rx,w)); hole=ell(64,cy,rx-th,ry-th*.62)
    back=both(ell(64,cy,rx-th,ry-th*.62),cut(ell(64,cy,rx,ry),ell(64,cy+w*.8,rx-th,ry-th*.5)))
    p.put(f(cut(outer,hole)),ramp,9,amt=.02,gloss=gloss,base=.1,add=-.012*(xx-50)**2); p.put(f(back),ramp,6,amt=.02,gloss=.2,base=-.1,cast=0)
    p.put(f(cut(ell(64,cy,rx,ry),hole)),ramp,3.4,amt=.02,gloss=gloss,base=.2,cast=0); p.flat(f(line([(34,cy+w*.9+ry*.42),(44,cy+w*.9+ry*.72)],3.4,1.6)),(255,252,226),.85); return f
@icon('relics/relic_one_ring.png')
def _(p):
    f=band(p,GOLD,56,46,27,18,-12,8,.8)
    for i in range(15): # strokes of fire, no letters of any alphabet
        t=math.radians(20+i*10); x,y=64+46*math.cos(t),66+27*math.sin(t); h=5+3*(i%3)
        p.flat(f(line([(x,y-h/2),(x+2.4*math.sin(i*2.1),y),(x-1,y+h/2)],1.9,1.2)),(255,92,16),.95); 
        if i%2: p.flat(f(line([(x-2,y+3),(x+5,y+2)],1.4,.8)),(255,170,50),.95)
    p.glow(64,92,30,(90,24,0),.7); p.glow(64,40,26,(70,16,0),.5)
@icon('relics/relic_thror_ring.png')
def _(p):
    f=band(p,GOLD,66,42,24,17,8,9,.5)
    for i in range(7):
        t=math.radians(30+i*20); x,y=64+42*math.cos(t),75+24*math.sin(t); p.flat(f(poly([(x,y-4),(x+3.4,y),(x,y+4),(x-3.4,y)])),(70,34,8),.8,True)
    p.put(f(poly([(40,30),(88,30),(98,46),(88,62),(40,62),(30,46)])),GOLD,6,amt=.02,gloss=.6,base=.12)
    p.put(f(poly([(46,34),(82,34),(90,46),(82,58),(46,58),(38,46)])),hexes('1c0a00','6a2a00','c8640a','ffae38','fff0b8'),5,'none',0,.9)
    p.put(f(poly([(51,39),(77,39),(82,46),(77,53),(51,53),(46,46)])),hexes('3a1400','9a4600','e88a1c','ffc858','fff6cc'),2,'none',0,.3,.08,cast=0)
    p.flat(f(poly([(52,40),(62,40),(56,46),(49,46)])),(255,250,224),.85)
@icon('relics/relic_barahir.png')
def _(p):
    p.old('relics/relic_narya.png',True).remap(hexes('02180a','06522a','14a050','6ae89a','e6fff0'),lambda h,s,v,x,y:((h<14)|(h>335))&(s>.6),1.7,.05).remap(STEEL,lambda h,s,v,x,y:(h>14)&(h<70),1.05)
    for x,y in ((66,52),(33,42)): p.flat(ell(x,y,1.6),(90,255,150))

@icon('relics/relic_amon_hen.png')
def _(p):
    p.put(blob([(6,112),(20,96),(64,88),(108,96),(122,112),(96,122),(30,122)]),LEAF,12,'leather',.16,.05,-.05)
    p.put(rect(18,94,92,14,1),STONE,3,'stone',.12); p.put(rect(28,82,72,14,1),STONE,3,'stone',.12,.05,.03)
    p.put(poly([(38,84),(38,26),(50,10),(64,4),(78,10),(90,26),(90,84)]),STONE,5,'stone',.13,.08,.02)
    p.put(poly([(46,72),(46,32),(64,16),(82,32),(82,72)]),STONE,3,'stone',.1,.02,-.16)
    p.put(rect(32,50,13,34,2),STONE,4,'stone',.12,.1,.04); p.put(rect(83,50,13,34,2),STONE,4,'stone',.12,.1,.04)
    p.put(rect(43,64,42,12,1),STONE,4,'stone',.1,.1,.08)
    p.put(blob([(46,40),(64,29),(82,40),(64,51)]),STONE,2,'stone',.05,.1,.12,cast=1); p.put(ell(64,40,8),BLUE,7,'none',0,.9,.1); p.flat(ell(64,40,2.6),(10,14,30)); p.glow(64,40,16,(40,80,120),.8)
    p.flat(line([(40,20),(46,40),(41,62)],1.4),(40,42,40),.7,True); p.flat(line([(92,96),(84,106)],1.2),(40,42,40),.7,True)
    for x,y in ((22,98),(100,99),(48,80)): p.put(ell(x,y,8,4),LEAF,4,'leather',.2,.05,cast=1)

@icon('relics/relic_white_sapling.png')
def _(p):
    p.put(blob([(38,84),(42,110),(52,118),(76,118),(86,110),(90,84)]),CLOTH,18,'cloth',.06,.4); p.put(ell(64,84,27,7),STEEL,3,gloss=.6); p.put(ell(64,84,22,5),LEATHER,4,'leather',.2,.0,-.1)
    p.put(line([(66,96),(70,98)],1),GOLD,1)
    for q,w,w2 in (([(64,86),(62,66),(66,48),(64,24)],7,3),([(64,66),(48,54),(36,36)],4.4,2),([(65,58),(82,46),(94,30)],4.4,2),([(65,44),(54,30),(50,16)],3.4,1.6),([(65,42),(76,28),(80,14)],3.4,1.6),([(50,56),(36,58),(26,52)],3,1.4),([(80,48),(96,52),(106,46)],3,1.4)): p.put(line(q,w,w2),PALE,2.4,'woodv',.1,.1)
    for i,(x,y) in enumerate(((36,34),(28,50),(46,18),(64,18),(80,14),(94,28),(106,46),(54,34),(76,32),(44,50),(90,46),(64,38),(98,38),(36,22))):
        for k in range(5):
            a=k*72+i*23; p.put(ell(x+4*math.cos(math.radians(a)),y+4*math.sin(math.radians(a)),3.7,2.8,a),PALE,3,'none',0,.3,.1,cast=1)
        p.flat(ell(x,y,1.7),(240,200,90))
    for x,y,a in ((30,40,200),(100,34,-20),(58,26,-100),(86,38,30),(40,60,170)): leaf(p,x,y,a,11,3.4,hexes('0c2418','2c5a40','5a9a70','a0d4a8','e0ffe4'))
    p.flat(join(line([(64,94),(64,110)],2),line([(56,102),(72,102)],2),line([(58,96),(70,108)],1.4),line([(70,96),(58,108)],1.4)),(220,232,244),.9)

@icon('relics/relic_nauglamir.png')
def _(p):
    L=[(18,14),(16,40),(26,66),(44,86),(64,94),(84,86),(102,66),(112,40),(110,14)]
    q=curve(L)
    p.put(line(L,8),GOLD,3,gloss=.6)
    for i in range(3,len(q)-2,7):
        x,y=q[i]; p.put(ell(x,y,5.6),GOLD,3,gloss=.6)
        p.put(ell(x,y,3.4),(RED,PALE,GREEN,BLUE)[i//7%4],3.4,'none',0,.9,.08,cast=0)
    for i,(x,y,l) in enumerate(((30,72,12),(42,84,16),(86,84,16),(98,72,12))): p.put(poly([(x-4,y),(x+4,y),(x+(64-x)*-.06,y+l)]),GOLD,3); p.gem(x,y+l*.4,2.6,3.6,(BLUE,RED,RED,BLUE)[i])
    p.put(poly([(64,82),(80,98),(64,124),(48,98)]),GOLD,5,gloss=.6); p.gem(64,102,8,11,hexes('4a5a80','8cb0e0','d0e8ff','f4fcff','ffffff'))
    p.glow(64,102,20,(70,80,100),.8)
    for x,y in ((64,98),): p.flat(join(line([(x-9,y),(x+9,y)],1.4),line([(x,y-10),(x,y+10)],1.4)),(255,255,255),.9)

@icon('relics/relic_luthien_cloak.png')
def _(p):
    p.old('gear/elven_cloak_eq.png',True).remap(hexes('04050c','0e1230','1e2658','42529a','a6b6ee'),lambda h,s,v,x,y:s>.12,1.5,.02)
    for x,y,r in ((38,60,3),(52,88,4),(76,70,3),(88,96,4),(66,104,2.4),(44,104,2.6),(94,68,2.6),(60,56,2.2),(30,86,2.2),(80,48,2)):
        p.flat(join(line([(x-r,y),(x+r,y)],1.1,.5),line([(x,y-r),(x,y+r)],1.1,.5),ell(x,y,r*.32)),(240,244,255),.95,True)
@icon('relics/relic_helm_horn.png')
def _(p):
    p.old('gear/war_horn.png',True).remap(IRON,lambda h,s,v,x,y:(s>.55)&(v>.35)&(h>25),1.2).remap(hexes('0c0806','2c1e14','584030','8c6c50','cdb08c'),lambda h,s,v,x,y:s<.56,.95)
    p.glow(98,30,24,(60,40,10),.6)
@icon('relics/relic_valaroma.png')
def _(p):
    p.old('gear/horn_gondor.png',True).remap(hexes('5a3c10','b48a3c','ecd690','fff6d6','ffffff'),gain=1.15).remap(GOLD,lambda h,s,v,x,y:(x+y*.35<74)&(x<60),1.3,.05)
    p.put(ell(84,60,11.5),GOLD,4,amt=.02,gloss=.6,base=.08); p.put(poly([(84+(8.5 if i%2==0 else 3.4)*math.cos(i*math.pi/8),60+(8.5 if i%2==0 else 3.4)*math.sin(i*math.pi/8)) for i in range(16)]),GOLD,2,amt=0,base=.3,cast=1)
    p.glow(28,34,30,(90,70,20),.8)
    for x,y in ((14,16),(36,8),(8,44)): p.flat(join(line([(x-5,y),(x+5,y)],1.6,.6),line([(x,y-5),(x,y+5)],1.6,.6)),(255,250,210))

@icon('relics/relic_morgul_shard.png')
def _(p):
    G=hexes('060c0c','1a2c2c','3c5c56','7cae98','e4fff0')
    for q in ([(18,96),(54,56),(104,14),(94,40),(68,72),(40,104)],[(86,78),(104,66),(110,84),(92,98)],[(56,108),(74,100),(70,116)]): p.put(poly(q),G,7,'metal',.1,.7)
    p.flat(line([(28,98),(66,58),(98,24)],2),(10,30,26),.8,True)
    for q in ([(50,80),(56,72),(62,74)],[(70,58),(76,48),(82,50)]): p.flat(line(q,2.2,1),(140,255,170),.95)
    p.glow(66,58,34,(10,90,46),.7); p.glow(98,82,16,(10,90,46),.7)
    for q,w in (([(30,84),(22,66),(32,52),(24,36)],5),([(84,30),(74,20),(80,8)],4),([(104,62),(114,50),(108,36)],4)): p.flat(line(q,w,1),(110,240,150),.6)
    p.flat(line([(18,97),(41,104)],2),(200,255,220))

@icon('gear/iron_boots.png')
def _(p):
    p.old('gear/ranger_boots.png').remap(STEEL,lambda h,s,v,x,y:(y>24)&~((h>45)&(h<100)&(s>.3)),1.5,.02).remap(LEATHER,lambda h,s,v,x,y:(h>45)&(h<100)&(s>.3),1.3)
    for x,y in ((34,98),(44,104),(24,104),(84,98),(94,104),(104,100)): p.put(ell(x,y,2.4),GOLD,2.4,amt=0,base=.1,cast=1)
@icon('gear/woses_belt.png')
def _(p):
    for i in range(22):
        t=i/21; x=14+t*100; y=60+16*math.sin(math.pi*t); l=34+8*math.sin(i*2.3); p.put(poly([(x-4,y),(x+4,y),(x+math.sin(i*1.7)*6,y+l)]),HIDE if i%3 else LEAF,3,'fur',.14,.05)
    p.put(line([(8,48),(36,62),(64,68),(92,62),(120,48)],15),HIDE,6,'leather',.14,.1); p.put(line([(8,48),(36,62),(64,68),(92,62),(120,48)],4),RED,2,'cloth',.12,cast=1)
    for x,y in ((24,57),(42,64),(86,64),(104,57)): p.put(ell(x,y,4.4,5.6),BONE,4,'leather',.06,.3)
    p.put(blob([(64,50),(80,56),(80,72),(72,86),(56,86),(48,72),(48,56)]),BONE,12,'leather',.07,.15)
    for x in (57,71): p.flat(ell(x,67,4,4.8),(24,14,8))
    p.flat(poly([(64,72),(67,78),(61,78)]),(24,14,8)); [p.flat(line([(x,81),(x,86)],1.1),(50,32,18)) for x in (59,64,69)]
@icon('gear/gondolin_charm.png')
def _(p):
    p.put(line([(28,8),(40,34),(64,48),(88,34),(100,8)],2.6),STEEL,1.3,gloss=.5)
    p.put(cut(ell(64,52,6),ell(64,52,3)),STEEL,1.6)
    p.put(ell(64,84,32),STEEL,5,amt=.03,gloss=.5,base=.03); p.put(ell(64,84,26),BLUE,4,'none',0,.3,-.04)
    for i in range(12): p.put(spin(poly([(61.4,66),(64,56),(66.6,66)]),i*30,64,84),GOLD,1.6,amt=0,base=.1,cast=1)
    p.put(poly([(55,102),(57,80),(53,78),(53,72),(57,72),(57,75),(61,75),(61,70),(64,64),(67,70),(67,75),(71,75),(71,72),(75,72),(75,78),(71,80),(73,102)]),PALE,3,amt=.03,gloss=.4,base=.1)
    p.flat(both(ell(64,92,3.2),rect(50,60,30,60)),(36,60,110)); p.flat(rect(60.8,92,6.4,10),(36,60,110))
@icon('gear/thief_pouch.png')
def _(p):
    p.old('gear/wizard_powder.png',True).remap(GOLD,lambda h,s,v,x,y:(h>150)&(h<280)&(v>.25),1.25,.02).remap(hexes('0c100a','222c1c','40503a','66785a','a0b090'),lambda h,s,v,x,y:(h<60)&(s>.3)&(x+y*.0>0)&~((y>58)&(x>60)),1.35,.02)
@icon('gear/warg_fang.png')
def _(p):
    p.put(line([(20,8),(30,36),(56,50),(84,46),(104,28),(110,8)],4),LEATHER,2,'cloth',.14)
    for x,y in ((34,40),(94,38)): p.put(ell(x,y,5),(RED if x<60 else GREEN),5,'none',0,.7)
    p.put(rect(48,44,34,14,5),IRON,5,gloss=.5); p.put(rect(52,40,26,6,2),GOLD,3,gloss=.5)
    p.put(blob([(48,58),(50,78),(44,100),(28,120),(52,116),(72,100),(82,78),(82,58)]),BONE,14,'woodv',.07,.4)
    p.flat(line([(62,62),(62,84),(52,102)],1.4,.6),(120,92,60),.6); p.flat(line([(72,62),(70,80)],1.2,.6),(120,92,60),.5)
    p.put(poly([(46,56),(84,56),(80,68),(72,62),(64,70),(56,62),(50,68)]),IRON,3,gloss=.4)
@icon('gear/spider_venom.png')
def _(p):
    p.old('items/anduin_mist.png').remap(hexes('041004','124018','2c8a26','8ae04a','f0ffc0'),lambda h,s,v,x,y:(y>50)&(((x-64)/22)**2+((y-82)/22)**2<1.1),1.05,.0).remap(IRON,lambda h,s,v,x,y:~((y>50)&(((x-64)/22)**2+((y-82)/22)**2<1.1)),1.)
    p.glow(64,84,22,(20,80,10),.6)
    p.put(ell(64,80,4.6,5.6),BLACK,4,'none',0,.6); p.put(ell(64,73,3.4),BLACK,3,'none',0,.6)
    for k in (-1,1):
        for a,b,c,d in ((8,-10,13,-4),(10,-3,15,5),(9,5,12,13)): p.flat(line([(64+k*3,77),(64+k*a,77+b),(64+k*c,77+d)],1.8,.9),(14,14,20))
@icon('gear/red_arrow.png')
def _(p):
    p.old('gear/lorien_arrow.png').remap(hexes('2a0202','7a0a0a','c81c18','f2604a','ffd0c0'),lambda h,s,v,x,y:x+(128-y)>62,1.05).remap(IRON,lambda h,s,v,x,y:x+(128-y)<=62,1.15)
@icon('gear/khazad_shield.png')
def _(p):
    p.put(ell(64,64,56),IRON,6,gloss=.4); p.put(ell(64,64,47),hexes('0a1018','1c3044','2e5470','5688a0','a8d0e0'),8,'metal',.06,.25)
    for i in range(8):
        r=lambda m:spin(m,i*45)
        p.put(r(poly([(61,20),(67,20),(69,46),(64,52),(59,46)])),GOLD,2.4,amt=.03,gloss=.4,base=.05,cast=2); p.put(r(ell(64,12.4,3.4)),GOLD,3,amt=0,gloss=.5,base=.08,cast=1)
        p.put(r(poly([(76,24),(84,32),(76,40),(68,32)])),STEEL,2.4,gloss=.4,cast=1) if i%1==0 else 0
    p.put(cut(ell(64,64,29),ell(64,64,25)),GOLD,2,amt=.03,gloss=.5); p.put(ell(64,64,18),STEEL,14,amt=.04,gloss=.7); p.put(ell(64,64,5),GOLD,4,amt=0,gloss=.6,base=.05)
@icon('gear/mumak_lance.png')
def _(p):
    p.put(line([(10,120),(76,50)],7,6),WOOD,3,'wood',.1,.2)
    for t in (.1,.22,.62,.8): x,y=10+66*t,120-70*t; p.put(spin(rect(x-5,y-3.5,10,7,1),-47,x,y),RED if t in(.22,.8) else GOLD,3,amt=.02,gloss=.4)
    p.put(blob([(68,48),(80,60),(98,46),(112,26),(118,6),(100,16),(84,28)]),BONE,9,'leather',.05,.6,.04)
    p.put(spin(rect(62,46,22,10,2),-47,73,51),GOLD,4,amt=.02,gloss=.6,base=.05)
    for q in ([(86,50),(80,40)],[(94,43),(88,32)],[(102,33),(97,25)]): p.flat(line(q,1.8),(130,40,24),.85,True)
    p.put(line([(66,60),(84,72),(82,92)],2.4),RED,1.2,'cloth'); p.put(line([(66,60),(76,80),(68,98)],2.4),RED,1.2,'cloth')
    for x,y in ((82,92),(68,98)): p.put(poly([(x-4,y),(x+4,y),(x+5,y+16),(x-5,y+16)]),RED,3,'fur',.16)
@icon('gear/galvorn.png')
def _(p):
    p.old('gear/plate.png').remap(hexes('040408','0e0f1c','202440','50588c','ccd4ff'),lambda h,s,v,x,y:s<.42,1.02).remap(IRON,lambda h,s,v,x,y:s>=.42,1.1)
@icon('gear/numenor_bow.png')
def _(p):
    p.old('gear/hunting_bow.png').remap(STEEL,lambda h,s,v,x,y:(s>.35)&~((abs(x-66)<13)&(abs(y-56)<16)&(x+y<128)),1.9,.05).remap(hexes('0a1430','1e3a70','3c6cb0','86b4e4','e4f4ff'),lambda h,s,v,x,y:(abs(x-58)<13)&(abs(y-50)<14)&(s>.2),1.7)
@icon('gear/eored_spurs.png')
def _(p):
    for dx,dy,q in ((-20,-14,0),(16,16,1)):
        m=lambda a:spin(a,-24,64,64,1,dx,dy)
        p.put(m(cut(ell(50,64,30,24),ell(48,64,22,17),rect(10,30,24,70))),GOLD,3.5,amt=.03,gloss=.6,base=.06)
        p.put(m(rect(78,60,18,8,2)),GOLD,4,amt=.03,gloss=.5,base=.06)
        p.put(m(poly([(102+(13 if i%2==0 else 5)*math.cos(i*math.pi/8),64+(13 if i%2==0 else 5)*math.sin(i*math.pi/8)) for i in range(16)])),STEEL,3,gloss=.6); p.put(m(ell(102,64,3)),GOLD,3,amt=0,base=.1,cast=1)
        for y in (43,85): p.put(m(line([(34,y),(22,y+(4 if y<64 else -4))],7)),LEATHER,3,'leather'); p.put(m(cut(rect(24,y-6,11,12,2),rect(27,y-3,5,6))),STEEL,1.6)
@icon('gear/orc_draught.png')
def _(p):
    p.put(line([(38,36),(16,60),(20,96)],4),LEATHER,2,'leather'); p.put(line([(90,36),(112,56),(106,92)],4),LEATHER,2,'leather')
    p.put(blob([(52,34),(36,54),(26,84),(38,112),(64,118),(90,112),(102,84),(92,54),(76,34)]),BLACK,24,'leather',.12,.3,.08)
    p.put(rect(53,18,22,20,3),IRON,8,gloss=.5); p.put(rect(50,32,28,7,2),IRON,3,gloss=.5); p.put(poly([(55,20),(57,6),(71,6),(73,20)]),WOOD,6,'wood')
    p.flat(line([(64,40),(66,76),(62,114)],1.8),(8,8,10),.8,True)
    for i in range(6): y=46+i*11; p.put(line([(58,y),(71,y+4)],2.2),HIDE,1.1,'cloth',cast=1)
    for q in ([(76,58),(88,80),(84,98)],[(82,54),(95,76),(92,92)],[(70,64),(80,84),(76,102)]): p.flat(line(q,4,1.4),(150,22,16),.9,True)
    p.flat(line([(75,20),(80,30),(79,46)],3,2),(176,30,20)); p.flat(ell(79,48,2.6),(200,44,30))
@icon('gear/barrow_shroud.png')
def _(p):
    p.old('relics/relic_cloak.png').remap(hexes('0a100e','2c3a36','5c706a','98aea4','e6f6ec'),gain=1.6,lift=.03)
    for x,y,a,b in ((40,92,6,9),(86,100,5,10),(58,112,7,8),(94,72,3,6)): p.flat(ell(x,y,a,b,15),(10,14,14),.8,True)
    for x in (58,70): p.flat(ell(x,38,3,2),(120,255,190),.95)
    p.glow(64,40,16,(10,70,46),.8)
    for x in (34,52,74,92): p.flat(line([(x,112),(x+4,120),(x-2,126)],2.2,.8),(190,220,206),.7)
@icon('gear/beorn_token.png')
def _(p):
    p.put(line([(26,6),(40,22),(64,28),(88,22),(102,6)],4),LEATHER,2,'leather')
    p.put(ell(64,76,46),WOOD,7,'wood',.16,.12); p.put(cut(ell(64,76,40),ell(64,76,37.5)),hexes('0c0602','241206','3c200e','58321a','704424'),1,'wood',cast=0)
    c=hexes('0e0602','2c1408','4c2812','764222','a8683a')
    p.put(blob([(64,72),(82,80),(86,96),(74,102),(64,98),(54,102),(42,96),(46,80)]),c,8,'fur',.1,.15,-.04)
    for x,y,a in ((38,72,-24),(54,58,-8),(74,58,8),(90,72,24)): p.put(ell(x,y,7,9,a),c,7,'fur',.1,.15,-.04); p.put(spin(poly([(x-3,y-8),(x+3,y-8),(x,y-20)]),a,x,y),BONE,2.4,'none',0,.4)
    p.put(cut(ell(64,29,7),ell(64,29,3.6)),IRON,2)
@icon('gear/healer_satchel.png')
def _(p):
    p.put(line([(22,56),(30,16),(64,6),(98,16),(106,56)],6),LEATHER,3,'leather',.1)
    for x,y,a in ((44,46,-110),(56,44,-84),(70,44,-70),(34,50,-140)): leaf(p,x,y,a,30,7)
    p.put(rect(76,26,12,26,3),hexes('1c3040','4a7088','86b0c4','cce6f0','ffffff'),5,'none',0,.8); p.put(rect(78,20,8,8,1),WOOD,3,'wood')
    p.put(blob([(18,54),(16,98),(28,114),(64,118),(100,114),(112,98),(110,54)]),LEATHER,10,'leather',.1,.12)
    p.put(poly(curve([(14,50),(114,50),(108,80),(86,92),(64,95),(42,92),(20,80)],True)),LEATHER,5,'leather',.09,.15,.05)
    p.flat(cut(poly(curve([(19,54),(109,54),(103,78),(84,88),(64,91),(44,88),(25,78)],True)),poly(curve([(20.4,55.4),(107.6,55.4),(101.6,77),(83,86.4),(64,89.4),(45,86.4),(26.4,77)],True))),(222,178,120),.7)
    leaf(p,54,74,-20,24,6,GREEN); leaf(p,60,72,-160,20,5,GREEN); p.put(rect(58,86,12,18,2),GOLD,3,amt=.02,gloss=.6,base=.06); p.flat(rect(62.5,92,3,7,1),(50,24,6))
@icon('gear/swan_banner.png')
def _(p):
    p.put(line([(22,122),(22,8)],5),WOOD,2.5,'woodv',.12,.2); p.put(poly([(16,14),(22,0),(28,14),(22,18)]),STEEL,4,gloss=.7); p.put(line([(18,20),(110,16)],4),WOOD,2,'wood'); p.put(ell(111,16,3.6),STEEL,3)
    f=2.2*np.sin(xx*.17+yy*.03)
    p.put(poly([(28,22),(106,18),(108,60),(114,104),(94,92),(80,112),(66,94),(48,110),(30,96)]),CLOTH,3,'cloth',.07,.1,.04,add=f)
    p.put(line([(30,25),(105,21)],3),STEEL,1.5,amt=.02,cast=1)
    for a,l,w in ((-62,46,6),(-40,42,6),(-18,36,5.4),(4,30,5),(-84,44,5.4)): leaf(p,52,80,a,l,w,PALE)
    p.put(line([(40,92),(54,78),(64,70)],3.6,2),STEEL,1.6)
    for q in ([(36,88),(50,92),(62,88),(76,92),(90,86)],[(36,96),(50,100),(62,96)]): p.flat(line(q,1.8),(200,222,240),.8,True)
@icon('gear/hadhafang.png')
def _(p):
    p.old('gear/orcrist.png',True).remap(hexes('0c1a24','3a6478','86b8c8','d4f0f4','ffffff'),lambda h,s,v,x,y:y<88-(128-x)*.0-(0),1.25,.03).remap(GOLD,lambda h,s,v,x,y:(x-y>8)&(y>76),1.1,.04)
    p.flat(line([(38,22),(52,44),(72,64),(84,78)],1.6),(60,120,150),.6,True)

@icon('gear/dramborleg.png')
def _(p):
    p.old('relics/relic_durin_axe.png',True).remap(hexes('0a1420','24465e','5a8ea8','b2dcea','ffffff'),lambda h,s,v,x,y:(y<70)&(s<.4),1.5,.02).remap(hexes('0a1230','1c3478','3a62b8','86aef0','e0f0ff'),lambda h,s,v,x,y:(y>=54)&(s>.3),1.5)
    p.glow(84,36,26,(20,60,90),.6)
@icon('gear/aranruth.png')
def _(p):
    p.old('gear/herugrim.png',True).remap(hexes('10141e','40506c','90a6c4','dceaf8','ffffff'),lambda h,s,v,x,y:s<.3,1.2,.03).remap(hexes('0a0c2c','26247a','5048c4','9c92f4','ece8ff'),lambda h,s,v,x,y:((h<16)|(h>340))&(s>.5),1.8)

@icon('items/cram.png')
def _(p):
    for x,y,a in ((66,92,4),(58,74,-7),(68,56,6)):
        p.put(spin(rect(x-44,y-12,88,28,7),a,x,y),CLAY,8,'leather',.12,.06,.02); p.put(spin(rect(x-43,y-14,86,18,7),a,x,y),hexes('4a2a10','96642c','cc9a54','ecc888','fff0cc'),6,'leather',.12,.1,.06,cast=1)
        for i in range(8): p.flat(spin(ell(x-34+i*9.6,y-5+(i%2)*3,1.5,1.1),a,x,y),(110,66,28),.9)
    p.put(line([(64,34),(60,60),(66,80),(62,112)],4),BONE,2,'cloth',.1); p.put(line([(18,72),(50,80),(90,70),(112,76)],4),BONE,2,'cloth',.1)
    for q in ([(63,68),(48,58),(44,70),(62,76)],[(64,68),(80,56),(86,68),(66,76)]): p.put(line(q,3.2),BONE,1.6,'cloth')
@icon('items/old_toby.png')
def _(p):
    leaf(p,58,40,-120,40,10,hexes('1c1206','4c3812','84682a','b89c4c','ecd890')); leaf(p,66,40,-84,42,10,LEAF); leaf(p,72,42,-46,42,10,hexes('1c1206','4c3812','84682a','b89c4c','ecd890'))
    p.put(poly(curve([(34,40),(24,76),(34,114),(64,120),(94,114),(104,76),(94,40),(64,36)],True)),WOOD,22,'woodv',.16,.12)
    for x in (44,57,71,84): p.flat(line([(x,40),(64+(x-64)*1.35,78),(x,116)],1.3),(34,16,6),.75,True)
    for y,h in ((48,7),(100,7)): p.put(both(line([(20,y),(64,y+4),(108,y)],h),poly(curve([(34,40),(24,76),(34,114),(64,120),(94,114),(104,76),(94,40),(64,36)],True))),IRON,3,gloss=.5)
    p.put(ell(64,40,30,7),WOOD,4,'wood',.14,.1,-.08); p.put(ell(64,39,25,5),hexes('140c04','38260c','644a1c','947434','c8a864'),2,'leather',.35,.05)
    p.put(ell(64,76,16,13),PARCH,3,'leather',.05); leaf(p,54,82,-38,24,5,GREEN)
@icon('items/dorwinion.png')
def _(p):
    p.put(poly(curve([(40,42),(28,60),(28,104),(38,118),(66,118),(76,104),(76,60),(64,42)],True)),hexes('060a06','12281a','245236','5a9a6c','d0ffd8'),20,'none',0,.8,.02)
    p.put(rect(43,10,18,38,3),hexes('060a06','12281a','245236','5a9a6c','d0ffd8'),8,'none',0,.6); p.put(rect(41,8,22,18,3),WINE,7,'none',.0,.5,.05); p.put(rect(40,24,24,5,1),GOLD,2,amt=0,gloss=.5)
    p.put(rect(30,64,44,34,2),PARCH,3,'leather',.06)
    for x,y in ((52,74),(47,79),(57,79),(52,84),(47,88),(57,88),(52,93)): p.put(ell(x,y,3.4),WINE,3,'none',0,.7,cast=0)
    p.put(poly(curve([(78,64),(80,86),(96,94),(112,86),(114,64)],True)),GOLD,14,amt=.03,gloss=.6); p.put(rect(93,90,6,18),GOLD,3,amt=.02,gloss=.5); p.put(ell(96,111,16,6),GOLD,5,amt=.02,gloss=.5)
    p.put(ell(96,65,18,6),GOLD,2.4,amt=.02,gloss=.5,base=.08); p.put(ell(96,66,14.6,4),WINE,5,'none',0,.5,-.04)
    p.flat(line([(36,58),(34,80),(36,102)],2.6,1),(200,255,214),.45)
@icon('items/hithlain_hook.png')
def _(p):
    p.old('items/elven_rope.png'); p.c=np.roll(p.c,(12*S,-6*S),(0,1)); p.a=np.roll(p.a,(12*S,-6*S),(0,1)); p.a[:12*S]=0
    p.remap(hexes('1c2420','56685e','98ac9e','d0e2d2','ffffff'),gain=1.05)
    p.put(line([(94,76),(98,44)],6),STEEL,3,gloss=.7); p.put(cut(ell(94,80,7),ell(94,80,3.4)),STEEL,2.4)
    for q in ([(98,46),(78,42),(66,26)],[(98,46),(116,38),(122,22)],[(98,46),(96,24),(84,8)]): p.put(line(q,6.4,3),STEEL,3,gloss=.7)
    for x,y,q in ((66,26,[(-8,-3),(2,-14),(9,3)]),(122,22,[(-9,1),(-1,-13),(5,4)]),(84,8,[(-9,3),(-4,-8),(8,-1)])): p.put(poly([(x+a,y+b) for a,b in q]),STEEL,3,gloss=.7,base=.05)
    leaf(p,96,52,150,18,5,GREEN)
@icon('items/firecracker.png')
def _(p):
    for x,q,a in ((40,GREEN,-14),(86,BLUE,14),(63,RED,0)):
        r=lambda m:spin(m,a,x,104)
        p.put(r(rect(x-12,46,24,66,3)),q,12,'cloth',.05,.3); p.put(r(ell(x,46,12,4)),PARCH,3,'leather',.05); 
        for y in (54,100): p.put(r(rect(x-13,y,26,5,1)),GOLD,2.5,amt=.02,gloss=.5,base=.05)
        for k in range(3): p.flat(r(poly([(x-12,64+k*12),(x+12,70+k*12),(x+12,74+k*12),(x-12,68+k*12)])),(250,214,120),.55,True)
        p.put(r(line([(x,46),(x+3,34),(x-2,24)],2.6)),BONE,1.3,'cloth')
    p.put(line([(22,84),(63,92),(106,84)],7),LEATHER,3,'cloth',.14); p.put(cut(ell(63,91,8,6),ell(63,91,4,2.4)),LEATHER,2,'cloth',.14)
    for i in range(10):
        a=i*36; p.flat(line([(61,22),(61+15*math.cos(math.radians(a)),20+15*math.sin(math.radians(a)))],2.2,.7),(255,196,70)); 
    p.flat(ell(61,21,5),(255,250,214)); p.glow(63,36,20,(90,50,0),.8)
@icon('items/net.png')
def _(p):
    e=poly(curve([(14,30),(40,14),(88,12),(116,34),(112,84),(92,114),(44,116),(16,88)],True))
    p.flat(e,(26,24,20),.6)
    for i in range(-9,10):
        for k in (-1,1):
            q=[(64+i*13+k*t-t*0+3*math.sin(t*.07+i),64+t) for t in range(-64,65,8)]
            p.put(both(line(q,3),e),HIDE,1.5,'cloth',.16,.05,.08,cast=1)
    p.put(cut(e,poly(curve([(20,34),(43,20),(85,18),(110,38),(106,82),(89,108),(47,110),(22,85)],True))),HIDE,3,'cloth',.18,.1)
    for x,y in ((14,30),(40,14),(88,12),(116,34),(112,84),(92,114),(44,116),(16,88)): p.put(ell(x,y,7),STONE,6,'stone',.1,.3)
    for x,y in ((50,44),(76,46),(62,66),(42,78),(86,78),(64,92)): p.put(poly([(x-6,y+2),(x,y-7),(x+6,y+3),(x+1,y+1)]),BONE,2,'none',0,.3)
@icon('items/ent_water.png')
def _(p):
    p.put(poly(curve([(42,40),(24,62),(22,94),(40,116),(88,116),(106,94),(104,62),(86,40)],True)),STONE,26,'stone',.13,.1)
    p.put(rect(44,24,40,22,4),STONE,12,'stone',.12,.1); p.put(ell(64,25,24,7),STONE,4,'stone',.1,.1,.05); p.put(ell(64,26,18,4.6),GHOST,5,'cloth',.1,.6,.14); p.glow(64,25,16,(30,90,50),.9)
    p.put(line([(84,30),(110,40),(104,68)],8,7),STONE,4,'stone',.1,.1)
    for q in ([(30,72),(44,66),(58,74),(72,66),(86,74),(98,68)],[(28,84),(44,78),(58,86),(72,78),(86,86),(100,80)]): p.flat(line(q,2.6),(110,230,170),.9,True)
    leaf(p,40,106,-70,26,8); leaf(p,42,108,-24,30,8); leaf(p,38,108,-130,22,7)
    p.flat(line([(54,31),(52,46),(54,58)],4,2.4),(130,245,190),.9); p.flat(ell(54,60,2.8),(190,255,220))

# ---- the third load
def staff(p,a,b,ramp=WOOD,w=6,w2=5): p.put(line([a,b],w,w2),ramp,2.6,'wood',.1,.15)
def star(cx,cy,R,r,n=8,rot=0): return poly([(cx+(R if i%2==0 else r)*math.sin(rot+i*math.pi/n),cy-(R if i%2==0 else r)*math.cos(rot+i*math.pi/n)) for i in range(2*n)])
def potion(p,liquid,glass=PALE,neck=20,body=36,cork=WOOD):
    p.put(join(ell(64,82,body),rect(64-neck/2,24,neck,40)),glass,14,'none',0,.7,-.06)
    p.put(both(ell(64,82,body-5),rect(20,66,90,60)),liquid,22,'none',0,.7,.06); p.put(ell(64,67,body-9,5),liquid,3,'none',0,.3,.22,cast=0)
    p.put(rect(64-neck/2-4,26,neck+8,8,3),GOLD,4,amt=.02,gloss=.5); p.put(rect(64-neck/2+2,8,neck-4,20,3),cork,6,'wood')
    p.flat(line([(64-body*.62,76),(64-body*.5,96)],4,2),(255,255,255),.8); p.flat(ell(64-body*.55,68,3),(255,255,255),.8)
@icon('relics/relic_gaffer_spade.png')
def _(p):
    staff(p,(22,112),(76,46),WOOD,9,8); p.put(line([(12,100),(32,122)],9),WOOD,4,'wood')
    p.put(poly([(62,52),(84,72),(108,52),(116,22),(118,10),(104,12),(78,22)]),STEEL,7,amt=.05,gloss=.5); p.put(poly([(70,40),(92,60),(82,72),(60,50)]),IRON,4)
    p.flat(line([(96,28),(84,48)],2),(240,250,255),.7); leaf(p,40,112,-20,34,8); leaf(p,42,114,10,30,7); p.put(ell(92,110,13,11),HIDE,9,'leather',.12); p.put(ell(76,116,9,8),HIDE,7,'leather',.12)
@icon('relics/relic_esgaroth_barrel.png')
def _(p):
    e=poly(curve([(36,18),(22,58),(36,98),(64,103),(92,98),(106,58),(92,18),(64,13)],True))
    p.put(e,WOOD,26,'woodv',.16,.15)
    for x in (42,54,66,78): p.flat(line([(x+3,16),(64+(x-62)*1.4,58),(x+3,102)],2),(40,20,8),.9,True)
    for y in (30,82): p.put(both(line([(10,y),(64,y+6),(118,y)],10),e),IRON,4,gloss=.5)
    p.put(ell(64,18,29,8),WOOD,4,'wood',.14,.1,.08); p.put(ell(64,56,9),GOLD,6,amt=.02,gloss=.5)
    p.put(poly(curve([(6,102),(24,94),(42,102),(64,94),(86,102),(106,94),(122,104),(112,118),(64,122),(16,118)],True)),BLUE,8,'cloth',.1,.5); 
    for q in ([(16,106),(28,102),(40,108)],[(60,106),(74,102),(90,110)]): p.flat(line(q,3),(230,248,255),.9)
@icon('relics/relic_pony_sign.png')
def _(p):
    staff(p,(16,120),(16,8),WOOD,9,9); staff(p,(12,18),(112,18),WOOD,8,7); p.put(line([(18,44),(42,20)],6),WOOD,3,'wood')
    for x in (42,96): p.put(line([(x,20),(x,40)],3.4),IRON,1.6)
    p.put(rect(30,38,82,66,7),WOOD,6,'wood',.14,.1,-.04); p.put(rect(37,45,68,52,4),GREEN,3,'cloth',.05,.1,-.1)
    p.put(poly(curve([(46,68),(52,58),(66,58),(76,52),(82,46),(90,50),(95,60),(88,62),(82,62),(80,70),(88,78),(84,82),(76,76),(62,74),(54,86),(48,84),(54,74),(44,80),(42,74)],True)),BONE,5,'fur',.05,.2,.08); p.put(line([(48,62),(40,68),(40,80)],5,2),BONE,2,'fur')
    p.flat(line([(74,52),(70,60)],4),(150,90,40)); p.flat(ell(88,54,1.6),(20,14,10))
    for q in ((34,42),(108,42),(34,100),(108,100)): p.put(ell(*q,3),GOLD,3,amt=0,gloss=.5)
@icon('relics/relic_wayfarer_staff.png')
def _(p):
    p.put(line([(26,120),(60,68),(82,34),(88,18),(78,10),(66,18),(70,28)],10,7),WOOD,5,'wood',.16,.15)
    p.put(spin(rect(46,68,20,12,2),-56,56,74),LEATHER,4,'leather'); p.put(line([(62,78),(86,88),(92,104)],3),LEATHER,1.5)
    p.put(rect(78,56,30,40,5),IRON,4,gloss=.4); p.put(rect(84,62,18,28,2),FIRE,9,'none',0,.4,.2); p.put(poly([(74,58),(93,42),(112,58)]),IRON,5,gloss=.5); p.put(cut(ell(93,40,6),ell(93,40,3)),IRON,1.6); p.put(rect(75,94,36,7,2),IRON,3)
    p.flat(rect(91.6,62,3,28),(40,36,44)); p.glow(93,76,26,(120,70,0),.6); p.put(line([(86,30),(94,30),(93,38)],4),LEATHER,2)
@icon('relics/relic_broken_staff.png')
def _(p):
    p.put(poly([(8,112),(18,120),(58,76),(64,60),(54,66),(48,58)]),BLACK,5,'metal',.1,.7,.1); p.put(poly([(66,54),(74,46),(78,56),(100,30),(90,22)]),BLACK,5,'metal',.1,.7,.1)
    for q in ([(88,30),(82,14),(92,4)],[(92,30),(104,34),(116,26)],[(94,26),(108,16),(110,4)],[(88,26),(74,26),(70,14)]): p.put(line(q,7,3),BLACK,3,'metal',.06,.7,.12)
    p.put(ell(96,20,11),PALE,11,'none',0,.9,.05); p.flat(ell(92,16,3.4),(255,255,255))
    for x,y,a in ((78,80,10),(90,92,50),(70,96,-20)): p.put(spin(poly([(x-6,y-2),(x+3,y-5),(x+6,y+4),(x-3,y+4)]),a,x,y),BLACK,3,'metal',.05,.7,.15)
    p.flat(line([(18,110),(48,74)],2),(180,190,210),.8)
@icon('relics/relic_mirror.png')
def _(p):
    p.put(poly([(46,78),(82,78),(76,96),(92,112),(92,120),(36,120),(36,112),(52,96)]),STONE,7,'stone',.12,.1); p.put(rect(56,82,16,8,2),STONE,4,'stone')
    p.put(blob([(8,50),(18,72),(42,86),(64,88),(86,86),(110,72),(120,50)]),STEEL,16,amt=.04,gloss=.6); p.put(ell(64,48,57,18),STEEL,5,amt=.03,gloss=.6,base=.08)
    p.put(ell(64,49,47,12.6),hexes('0a1440','20408c','4a86d0','9cd8f4','f0ffff'),12,'cloth',.08,.5); p.glow(64,48,30,(60,90,110),.8)
    p.flat(star(64,44,14,3,4),(255,255,255),.95); 
    for q in ([(30,50),(44,56),(60,57)],[(84,54),(98,50)]): p.flat(line(q,2.4),(214,244,255),.9)
    for x,y in ((34,20),(92,16),(64,8)): p.flat(star(x,y,7,2,4),(220,240,255))
    leaf(p,18,66,60,26,7,LEAF); leaf(p,110,66,120,26,7,LEAF)
@icon('relics/relic_balrog_whip.png')
def _(p):
    p.put(line([(18,118),(44,86)],13,11),BLACK,5,'leather',.1,.4,.1)
    for t in (0,.35,.7,1): p.put(ell(18+26*t,118-32*t,8,4.4,40),IRON,3,gloss=.5)
    q=[(46,84),(78,82),(102,62),(94,34),(62,30),(44,46),(56,64),(82,58)]
    p.flat(line(q,17,8),(150,30,8)); p.flat(line(q,11,5),(252,130,26)); p.flat(line(q,5,2),(255,232,130))
    for x,y in ((78,80),(103,60),(92,34),(60,30),(45,48),(80,58)): fire(p,x,y+3,.36)
@icon('relics/relic_ent_bark.png')
def _(p):
    p.put(poly(curve([(34,10),(24,40),(30,72),(22,104),(44,120),(74,118),(102,110),(98,76),(106,44),(92,12),(64,18)],True)),WOOD,10,'woodv',.22,.1)
    for q in ([(44,24),(40,60),(46,108)],[(64,28),(66,50)],[(84,24),(88,60),(80,106)],[(62,86),(64,112)]): p.flat(line(q,4,2),(38,20,8),.85,True)
    for x in (50,78): p.put(ell(x,60,9,7),hexes('20180a','4c3812','a87c1c','f0c850','fffac0'),6,'none',0,.7,.1); p.flat(ell(x,60,3),(20,14,8)); p.put(line([(x-11,48),(x+11,50)],6,5),WOOD,3,'wood',.1,.1,-.08)
    p.put(line([(64,58),(60,78),(68,80)],7),WOOD,3,'wood'); p.put(line([(50,92),(64,96),(78,91)],4),hexes('100804','1c0e06','2a160a','3a2010','4a2c18'),2,'none')
    for x,y,a in ((36,18,-150),(42,14,-110),(94,18,-30),(88,12,-70),(28,92,160),(100,88,20)): leaf(p,x,y,a,22,7)
@icon('relics/relic_golden_harp.png')
def _(p):
    p.put(line([(30,112),(24,64),(34,18),(56,12),(66,28),(88,34),(108,20)],11,9),GOLD,5,amt=.03,gloss=.6,base=.04); p.put(line([(30,112),(62,102),(92,70),(108,22)],14,9),GOLD,6,amt=.03,gloss=.6,base=.02)
    for i in range(7): t=i/6; p.flat(line([(38+t*54,20+t*12+8*math.sin(t*3)),(42+t*46,104-t*40-6*math.sin(t*3))],2.2),(255,250,226))
    p.put(ell(108,20,8),GOLD,7,amt=0,gloss=.7); p.gem(30,106,5,5,RED); p.gem(26,62,4,5,GREEN); p.put(rect(20,112,34,9,3),GOLD,4,amt=.02,gloss=.4)
@icon('relics/relic_feanor_lamp.png')
def _(p):
    p.put(cut(ell(64,16,11),ell(64,16,6)),STEEL,2.4,gloss=.6); p.put(poly([(44,40),(64,22),(84,40)]),STEEL,7,gloss=.6)
    p.put(rect(38,38,52,8,2),STEEL,3,gloss=.6); p.put(rect(38,100,52,9,2),STEEL,3,gloss=.6); p.put(poly([(48,108),(80,108),(64,122)]),STEEL,5)
    p.put(poly([(42,46),(86,46),(92,74),(86,100),(42,100),(36,74)]),hexes('10307c','2a70cc','6cbcf4','c4f0ff','ffffff'),18,'none',0,.6,.18); p.flat(star(64,73,24,6,4),(255,255,255),.95); p.glow(64,73,24,(80,80,60),.8)
    for x in (40,64,88): p.put(line([(x,46),(64+(x-64)*1.18,74),(x,100)],3.4),STEEL,1.6,gloss=.4,cast=1) if x!=64 else 0
    for a in range(0,360,45): p.flat(line([(64+44*math.cos(math.radians(a+22)),73+44*math.sin(math.radians(a+22))),(64+54*math.cos(math.radians(a+22)),73+54*math.sin(math.radians(a+22)))],3,1.4),(190,236,255))
@icon('relics/relic_smaug_scale.png')
def _(p):
    C=hexes('1c0406','5c0c10','a82018','e45a30','ffc880')
    def scale(cx,cy):
        p.put(poly(curve([(cx-17,cy-20),(cx+17,cy-20),(cx+18,cy+4),(cx,cy+24),(cx-18,cy+4)],True)),C,8,'metal',.05,.6,cast=4); p.flat(line([(cx,cy-12),(cx,cy+16)],2.6),(255,196,120),.75); p.flat(line([(cx-12,cy+4),(cx,cy+18),(cx+12,cy+4)],3),(70,8,12),.75,True)
    for y,xs in ((98,(64,)),(78,(46,82)),(58,(28,64,100)),(36,(46,82)),(20,(28,64,100))):
        for x in xs: scale(x,y)
    p.put(line([(8,14),(40,8),(88,8),(120,14)],9),GOLD,4,amt=.02,gloss=.6); p.gem(64,10,6,6,GREEN)
@icon('relics/relic_watcher_arm.png')
def _(p):
    T=hexes('08201e','16483e','2e7c64','62b48e','c8f0cc')
    p.put(line([(20,118),(30,86),(62,78),(94,66),(100,38),(78,18),(52,26),(50,46),(66,50)],25,8),T,11,'leather',.12,.5)
    for x,y,r in ((40,92,5),(56,88,4.6),(72,83,4.4),(87,77,4),(98,64,3.6),(104,50,3.2),(98,32,3)): p.put(ell(x,y,r),ROSE if 0 else hexes('4c2030','8a4458','c87c88','f0b8b4','ffe8dc'),3,'none',0,.4,.05); p.flat(ell(x,y,r*.4),(70,24,40))
    p.put(poly(curve([(4,116),(30,108),(58,114),(84,108),(116,116),(90,124),(30,124)],True)),BLUE,6,'cloth',.1,.4,-.1)
@icon('relics/relic_sceptre.png')
def _(p):
    staff(p,(18,118),(82,40),STEEL,8,7); 
    for t in (.05,.4,.75): x,y=18+64*t,118-78*t; p.put(spin(rect(x-7,y-4,14,8,2),-51,x,y),GOLD,4,amt=.02,gloss=.5)
    p.put(poly([(70,46),(62,24),(80,28),(90,6),(98,26),(118,18),(106,40),(90,56)]),STEEL,5,gloss=.7); p.gem(90,34,8,9,BLUE,20); p.put(ell(16,120,6),GOLD,5,amt=.02,gloss=.6)
    p.flat(star(104,12,9,2.4,4),(255,255,255))
@icon('relics/relic_leaf_crown.png')
def _(p):
    p.put(cut(ell(64,86,54,24),ell(64,82,46,16)),WOOD,5,'wood',.14,.1)
    A=hexes('2c0c04','7c2a0a','c85a18','f49a34','ffe08c')
    for i in range(11):
        a=math.pi+math.pi*i/10; x,y=64+52*math.cos(a),84+20*math.sin(a)*.6; leaf(p,x,y,-90+(i-5)*9,30+12*math.sin(math.pi*i/10),8,[A,LEAF,GOLD][i%3])
    p.put(both(cut(ell(64,86,54,24),ell(64,80,46,17)),rect(0,84,128,40)),WOOD,5,'wood',.14,.15)
    for i in range(7): t=i/6; x=16+96*t; y=92+17*math.sin(math.pi*t); leaf(p,x,y,-30+(i%2)*60-90*(i>3),18,6,[LEAF,A][i%2]); 
    for x,y in ((40,106),(64,110),(88,106)): p.put(ell(x,y,4.6),RED,4,'none',0,.7,.05)
@icon('relics/relic_iron_crown.png')
def _(p):
    p.put(cut(ell(64,92,54,22),ell(64,87,46,14)),BLACK,4,gloss=.4)
    p.put(poly([(10,92),(4,38),(26,66),(34,14),(50,62),(64,4),(78,62),(94,14),(102,66),(124,38),(118,92),(104,108),(64,115),(24,108)]),BLACK,7,'metal',.12,.6,.06); p.flat(both(ell(64,84,42,11),rect(0,60,128,60)),(10,8,14),0)
    for x,y in ((34,82),(94,82)): p.put(ell(x,y,8,10),IRON,3); p.flat(ell(x,y,4.6,6.6),(8,6,10))
    p.put(ell(64,84,11,13),IRON,3,gloss=.5); p.put(ell(64,84,7.6,9.6),FIRE,7,'none',0,.8,.1); p.glow(64,84,16,(120,40,0),.8)
    p.flat(line([(10,100),(40,110),(64,113),(88,110),(118,100)],2.4),(130,140,160),.7,True)
@icon('relics/relic_smoke_ring.png')
def _(p):
    for cx,cy,rx,ry,w,a in ((82,28,34,17,11,-12),(40,56,24,12,8,8)): p.put(spin(cut(ell(cx,cy,rx,ry),ell(cx,cy,rx-w,ry-w*.62)),a,cx,cy),hexes('4a5670','8090ac','b4c2d4','dce6ee','ffffff'),5,'fur',.05,.2,.05)
    p.put(line([(40,104),(66,100),(92,88),(118,72)],8,5),WOOD,3.5,'wood',.1,.4); p.put(blob([(20,80),(18,102),(26,116),(42,118),(52,106),(52,80)]),WOOD,12,'wood',.1,.4); p.put(ell(36,80,17,6),WOOD,3,'wood',base=.08); p.put(ell(36,80,12,4),FIRE,4,'leather',.2,.2)
    p.put(line([(108,79),(119,71)],6),GOLD,3,amt=0,gloss=.5); p.flat(line([(36,76),(32,68),(38,62)],4,2),(210,220,232),.85)
@icon('relics/relic_riddle_box.png')
def _(p):
    p.put(poly([(14,50),(64,34),(114,50),(114,96),(64,118),(14,96)]),GOLD,4,amt=.04,gloss=.4,base=-.14); p.put(poly([(14,50),(64,66),(64,118),(14,96)]),WOOD,3,'wood',.12,.1); p.put(poly([(64,66),(114,50),(114,96),(64,118)]),WOOD,3,'wood',.12,.05,-.12); p.put(poly([(14,50),(64,34),(114,50),(64,66)]),WOOD,3,'wood',.12,.1,.12)
    for a,b in (((14,50),(64,66)),((64,66),(114,50)),((64,66),(64,118)),((14,96),(64,118)),((114,96),(64,118)),((14,50),(14,96)),((114,50),(114,96)),((14,50),(64,34)),((64,34),(114,50))): p.put(line([a,b],6),GOLD,2.6,amt=.02,gloss=.5,cast=1)
    q=[(30,76),(32,68),(40,68),(46,76),(42,84),(40,90)]; p.flat(line(q,6),(255,226,120)); p.flat(ell(40,99,3.6),(255,226,120))
    p.put(ell(89,84,12,14),GOLD,3,amt=.02,gloss=.5); p.put(ell(89,84,8,10),BLUE,7,'none',0,.8,.05); p.put(ell(64,24,11,14),BONE,12,'none',0,.4,.04)
@icon('relics/relic_mumak_bell.png')
def _(p):
    p.put(line([(28,8),(50,24),(78,24),(100,8)],7),RED,3,'cloth'); p.put(cut(ell(64,28,11),ell(64,28,5.6)),GOLD,3,amt=.02,gloss=.5)
    p.put(poly(curve([(52,36),(42,56),(34,84),(20,100),(64,106),(108,100),(94,84),(86,56),(76,36),(64,32)],True)),GOLD,20,amt=.04,gloss=.6); p.put(ell(64,101,45,8),GOLD,4,amt=.03,gloss=.4,base=-.1); p.put(ell(64,112,9),IRON,7,gloss=.6)
    for y,w in ((60,24),(86,32)): p.flat(line([(64-w,y),(64,y+5),(64+w,y)],4),(150,40,20),.9,True)
    for x in (48,64,80): p.flat(poly([(x,64),(x+5,72),(x,80),(x-5,72)]),(255,236,150),.9)
@icon('relics/relic_bullroarer_club.png')
def _(p):
    p.put(line([(16,116),(54,74),(82,44)],10,20),WOOD,8,'wood',.18,.15); p.put(blob([(66,54),(62,32),(78,14),(102,10),(116,26),(112,50),(94,64),(76,66)]),WOOD,16,'wood',.18,.15)
    for x,y in ((78,30),(96,24),(104,42),(86,48)): p.put(ell(x,y,4),IRON,4,gloss=.6)
    p.put(spin(rect(10,106,26,16,3),-48,24,112),LEATHER,5,'leather'); p.put(line([(18,114),(8,104),(18,94),(28,104)],3),LEATHER,1.5)
    p.flat(line([(84,58),(92,50)],3),(50,24,10),.8)
@icon('relics/relic_scatha_tooth.png')
def _(p):
    p.put(poly(curve([(30,16),(22,40),(34,78),(66,106),(112,118),(84,92),(76,62),(80,28),(56,14)],True)),BONE,18,'woodv',.07,.6); p.put(poly(curve([(24,12),(18,34),(28,48),(56,42),(84,38),(86,18),(56,8)],True)),STEEL,6,gloss=.6)
    for i in range(4): x=30+i*15; p.gem(x,29-i*1.6,4,5,[BLUE,RED,GREEN,BLUE][i])
    for q in ([(44,54),(54,82),(74,102)],[(64,50),(66,74)]): p.flat(line(q,2.4,1),(140,104,70),.7,True)
@icon('relics/relic_feast_cup.png')
def _(p):
    p.put(poly(curve([(26,28),(32,64),(56,80),(72,80),(96,64),(102,28)],True)),GOLD,18,amt=.03,gloss=.7); p.put(poly([(58,76),(70,76),(74,102),(54,102)]),GOLD,5,amt=.02,gloss=.5); p.put(ell(64,108,28,9),GOLD,6,amt=.02,gloss=.5); p.put(ell(64,90,9,6),GOLD,5,amt=.02,gloss=.5)
    for k in (-1,1): p.put(line([(64+k*36,36),(64+k*54,40),(64+k*50,60),(64+k*30,64)],6),GOLD,3,amt=.02,gloss=.5)
    p.put(ell(64,28,39,10),GOLD,3,amt=.02,gloss=.5,base=.1); p.put(ell(64,29,33,7),hexes('501c04','a8541c','e89a34','ffd880','fffbe8'),5,'leather',.1,.5,.1)
    for x,y,r in ((48,22,8),(62,18,10),(78,22,8)): p.put(ell(x,y,r),PALE,7,'none',0,.3,.1)
    p.gem(64,56,6,7,GREEN); p.gem(44,50,3.6,4.6,RED); p.gem(84,50,3.6,4.6,RED)
@icon('relics/relic_durin_crown.png')
def _(p):
    p.put(cut(ell(64,96,52,20),ell(64,91,44,12)),IRON,4,gloss=.4); p.put(poly([(12,94),(14,48),(32,40),(50,54),(50,30),(64,14),(78,30),(78,54),(96,40),(114,48),(116,94),(100,110),(64,116),(28,110)]),STEEL,6,amt=.05,gloss=.5,base=-.05)
    p.put(line([(13,94),(34,104),(64,108),(94,104),(115,94)],9),GOLD,4,amt=.02,gloss=.5); p.put(line([(14,52),(32,44),(50,58)],5),GOLD,2.4,amt=.02,gloss=.5); p.put(line([(114,52),(96,44),(78,58)],5),GOLD,2.4,amt=.02,gloss=.5)
    for i in range(7): a=math.pi*(1+i/6); p.flat(star(64+32*math.cos(a),84+34*math.sin(a),6.5,2,4),(255,255,255))
    p.gem(64,84,8,10,BLUE)
@icon('relics/relic_dead_crown.png')
def _(p):
    G=hexes('0c1c1a','2a4c44','5c8c7c','a4d4bc','eafff2')
    p.put(blob([(26,58),(24,84),(36,98),(42,116),(64,120),(86,116),(92,98),(104,84),(102,58),(64,40)]),BONE,16,'leather',.08,.2,-.06)
    for x in (47,81): p.flat(ell(x,82,10,11),(12,20,20)); p.flat(ell(x,83,4),(110,255,190)); p.glow(x,83,12,(20,110,70),.9)
    p.flat(poly([(64,92),(69,102),(59,102)]),(12,20,20)); [p.flat(line([(x,108),(x,117)],2),(60,44,30)) for x in (50,57,64,71,78)]
    p.put(poly([(20,64),(16,24),(34,42),(44,12),(54,40),(64,8),(74,40),(84,12),(94,42),(112,24),(108,64),(64,72)]),G,5,amt=.06,gloss=.5); p.gem(64,54,5,6,GHOST)
@icon('relics/relic_mearas_bridle.png')
def _(p):
    p.put(cut(ell(56,66,46,44),ell(56,66,37,35)),LEATHER,5,'leather',.1,.2); p.put(line([(18,40),(96,44)],9),LEATHER,4,'leather',.1,.2); p.put(line([(12,84),(100,82)],9),LEATHER,4,'leather',.1,.2)
    for x,y in ((18,42),(94,44),(14,84),(98,82)): p.put(ell(x,y,9),GOLD,6,amt=.02,gloss=.6); p.put(ell(x,y,4),GREEN,4,'none',0,.6)
    p.put(line([(98,84),(114,96),(110,116),(84,118)],6),LEATHER,3,'leather'); p.put(star(56,42,14,6,6),GOLD,4,amt=.02,gloss=.6,base=.05)
    for x in (30,42,54,66,78): p.flat(ell(x,84,2.4),(255,226,130))

# gear
@icon('gear/hobbit_sling.png')
def _(p):
    p.put(line([(20,10),(34,50),(54,76)],4),LEATHER,2,'cloth'); p.put(line([(108,14),(96,52),(78,76)],4),LEATHER,2,'cloth'); p.put(cut(ell(18,12,8),ell(18,12,4)),LEATHER,2)
    p.put(blob([(44,72),(52,98),(68,106),(84,96),(90,70),(68,82)]),LEATHER,8,'leather',.12,.2); p.put(ell(67,76,17,15),STONE,14,'stone',.1,.3); p.put(ell(26,108,13,11),STONE,11,'stone',.1,.3); p.put(ell(104,110,12,10),STONE,10,'stone',.1,.3)
@icon('gear/goat_boots.png')
def _(p):
    p.old('gear/ranger_boots.png',True).remap(hexes('1a1208','4c3818','8a6c34','c0a060','ecdca8'),lambda h,s,v,x,y:~((h>45)&(h<100)&(s>.3)),1.6,.02).remap(BLUE,lambda h,s,v,x,y:(h>45)&(h<100)&(s>.3),1.5)
    for x,y in ((30,22),(92,22)): p.put(blob([(x-22,y+2),(x-12,y-10),(x+12,y-10),(x+22,y+2),(x+16,y+12),(x-16,y+12)]),PALE,8,'fur',.12,.1)
    for x in (24,36,92,104): p.put(poly([(x-4,110),(x+4,110),(x,122)]),IRON,2)
@icon('gear/bronze_helm.png')
def _(p):
    B=hexes('2a1206','6c3a14','b0702c','e4b060','fff0c0')
    p.put(poly([(58,18),(64,2),(70,18)]),B,3); p.put(line([(64,10),(88,6),(108,22),(114,46)],10,3),RED,4,'fur',.16)
    p.put(poly(curve([(64,14),(40,28),(26,60),(26,100),(40,114),(50,84),(64,76),(78,84),(88,114),(102,100),(102,60),(88,28)],True)),B,16,amt=.05,gloss=.6); p.put(rect(60,18,8,72,2),B,4,gloss=.5,base=.08)
    for k in (-1,1): p.flat(poly([(64+k*8,66),(64+k*30,60),(64+k*30,72),(64+k*10,76)]),(18,10,10))
    p.put(line([(26,56),(64,48),(102,56)],6),GOLD,3,amt=.02,gloss=.5)
@icon('gear/gambeson.png')
def _(p):
    C=hexes('1e1a14','4c4230','86764e','bcaa78','ece0b8')
    p.put(poly([(44,14),(84,14),(116,34),(108,62),(94,56),(98,116),(30,116),(34,56),(20,62),(12,34)]),C,8,'cloth',.06,.1)
    for i in range(-6,8):
        for k in (-1,1): m=both(line([(64+i*16-k*60,4),(64+i*16+k*60,124)],2.2),poly([(46,20),(82,20),(110,38),(104,54),(90,50),(94,112),(34,112),(38,50),(24,54),(18,38)])); p.flat(m,(70,56,34),.8)
    p.put(rect(61,18,6,98),LEATHER,2,'leather'); p.put(line([(30,86),(98,86)],8),LEATHER,3,'leather'); p.put(cut(rect(56,80,16,13,2),rect(60,84,8,5)),IRON,2)
    p.flat(ell(64,14,14,5),(26,18,14))
@icon('gear/war_paint.png')
def _(p):
    p.put(blob([(14,58),(22,92),(48,110),(80,110),(106,92),(114,58)]),CLAY,20,'leather',.1,.2); p.put(ell(64,56,51,17),CLAY,5,'leather',.08,.2,.06); p.put(ell(64,57,42,12),hexes('0a1838','1c3c84','2e68c4','68a8ec','d0ecff'),8,'leather',.12,.5,.02)
    for x in (34,64,94): p.flat(line([(x-10,78),(x,90),(x+10,78)],4.4),(40,90,180),.95,True)
    p.put(line([(60,54),(92,14)],7,6),WOOD,3,'wood'); p.put(blob([(48,64),(52,48),(64,44),(70,54),(62,66)]),hexes('0a1838','1c3c84','2e68c4','68a8ec','d0ecff'),6,'fur',.1)
@icon('gear/boar_spear.png')
def _(p):
    staff(p,(12,120),(74,48),WOOD,8,7); p.put(poly([(70,54),(64,34),(84,20),(118,4),(104,40),(90,60)]),STEEL,8,gloss=.6); p.flat(line([(76,48),(112,10)],2.6),(240,248,255),.8,True)
    p.put(poly([(48,54),(58,48),(84,74),(78,84)]),IRON,4,gloss=.5); p.put(spin(rect(52,56,26,10,2),-49,65,61),LEATHER,4,'leather'); p.put(line([(26,104),(34,112)],10),LEATHER,4); p.put(line([(40,88),(48,96)],10),LEATHER,4)
@icon('gear/bodkin.png')
def _(p):
    for dx,dy in ((-20,-14),(0,0),(20,14)):
        a,b=(24+dx,104+dy),(84+dx,36+dy); staff(p,a,b,WOOD,5,4.6); p.put(poly([(b[0]-5,b[1]-1),(b[0]+22,b[1]-29),(b[0]+4,b[1]+7)]),STEEL,3,gloss=.7)
        for k in (-1,1): p.put(poly([(a[0]+4,a[1]-4),(a[0]+18,a[1]-20),(a[0]+18+k*7,a[1]-14+k*7),(a[0]+2+k*8,a[1]+4+k*5)]),RED,3,'cloth',.12)
@icon('gear/fire_arrows.png')
def _(p):
    staff(p,(10,118),(74,54),WOOD,6,5)
    for k in (-1,1): p.put(poly([(14,114),(32,96),(32+k*9,96+k*9),(10+k*10,116+k*6)]),RED,3,'cloth',.12)
    fire(p,84,56,.95); p.put(ell(82,48,9,11,40),LEATHER,6,'cloth',.16,.1,-.1); p.flat(line([(76,48),(90,50)],2),(255,200,80)); p.put(poly([(92,40),(104,22),(100,44)]),IRON,3,gloss=.5)
@icon('gear/watch_horn.png')
def _(p):
    p.put(line([(18,12),(22,32),(58,96)],0+3),IRON,1.5); p.put(line([(18,12),(104,20),(108,36)],3),IRON,1.5)
    p.put(poly(curve([(16,46),(26,42),(56,62),(82,58),(96,26),(118,34),(114,70),(88,96),(54,96),(26,74)],True)),hexes('2a1206','6c3a14','b0702c','e4b060','fff0c0'),14,amt=.04,gloss=.6); p.put(ell(107,30,13,8,18),hexes('2a1206','6c3a14','b0702c','e4b060','fff0c0'),4,gloss=.5,base=.08); p.flat(ell(107,30,8,4.6,18),(30,14,8))
    for q in ([(48,58),(44,92)],[(78,58),(88,94)]): p.put(line(q,6),IRON,3,gloss=.5)
@icon('gear/chain_hook.png')
def _(p):
    staff(p,(12,120),(70,54),BLACK,8,7); p.put(poly([(64,60),(76,46),(96,18),(112,6),(104,30),(120,44),(112,64),(92,66),(104,52),(94,44),(80,64)]),IRON,6,amt=.1,gloss=.6,base=.05); p.flat(line([(84,46),(104,14)],2.4),(200,206,220),.8,True)
    for i in range(6): p.put(cut(ell(40+i*9,104+(i%2)*4+i*1.4,6.4,4.6,20*(i%2)),ell(40+i*9,104+(i%2)*4+i*1.4,3,1.8,20*(i%2))),IRON,1.6,gloss=.5)
    for t in (.1,.3): x,y=12+58*t,120-66*t; p.put(spin(rect(x-6,y-4,12,8),-48,x,y),RED,3,'cloth')
@icon('gear/rear_shield.png')
def _(p):
    p.put(poly(curve([(64,6),(96,14),(112,40),(108,84),(64,122),(20,84),(16,40),(32,14)],True)),IRON,5,gloss=.5); p.put(poly(curve([(64,15),(91,22),(103,44),(100,79),(64,111),(28,79),(25,44),(37,22)],True)),RED,6,'woodv',.1,.15)
    p.put(poly([(60,14),(68,14),(68,112),(60,112)]),IRON,3,gloss=.4); p.put(line([(24,54),(104,54)],8),IRON,3,gloss=.4); p.put(ell(64,54,15),STEEL,12,gloss=.7)
    for x,y in ((36,30),(92,30),(36,78),(92,78),(64,24),(64,96)): p.put(ell(x,y,3.6),GOLD,3,amt=0,gloss=.5)
@icon('gear/barding.png')
def _(p):
    p.old('gear/brego.png').remap(STEEL,lambda h,s,v,x,y:(x+y*.4>74)|(y>70),1.5,.04)
    for x,y in ((58,96),(70,106),(84,100),(50,110)): p.put(ell(x,y,3),GOLD,3,amt=0,gloss=.5)
    p.put(poly([(82,10),(88,22),(76,24)]),RED,3,'fur')
@icon('gear/drake_glaive.png')
def _(p):
    staff(p,(10,122),(72,52),RED,8,7); p.put(poly(curve([(66,58),(62,38),(80,12),(112,4),(98,22),(100,42),(86,62)],True)),STEEL,9,gloss=.7); p.put(poly([(62,48),(50,38),(64,34)]),GOLD,3); p.put(spin(rect(60,50,24,10,2),-49,72,55),GOLD,4,amt=.02,gloss=.6)
    p.flat(line([(80,52),(82,30),(104,10)],2.4),(255,255,255),.8,True); p.put(poly(curve([(66,62),(86,72),(84,100),(74,88),(64,96),(62,76)],True)),RED,5,'fur',.14)
    for t in (.12,.4,.68): x,y=10+62*t,122-70*t; p.put(spin(rect(x-6,y-3,12,6),-48,x,y),GOLD,3,amt=.02)
@icon('gear/angmar_mace.png')
def _(p):
    staff(p,(12,120),(68,58),BLACK,9,8); p.put(ell(80,44,24),BLACK,20,amt=.08,gloss=.7,base=.08)
    for a in range(0,360,45): r=math.radians(a+20); x,y=80+22*math.cos(r),44+22*math.sin(r); p.put(poly([(x+17*math.cos(r),y+17*math.sin(r)),(x+7*math.sin(r),y-7*math.cos(r)),(x-7*math.sin(r),y+7*math.cos(r))]),IRON,4,gloss=.7,base=.04)
    p.put(poly([(74,34),(86,34),(88,52),(80,60),(72,52)]),IRON,3,gloss=.5); p.put(spin(rect(56,54,20,9,2),-48,66,58),IRON,4); p.glow(80,44,20,(40,20,70),.6)
    for t in (0,.18,.36): x,y=16+50*t,116-56*t; p.put(spin(rect(x-7,y-4,14,7,2),-48,x,y),LEATHER,3)
@icon('gear/morgul_blade.png')
def _(p):
    p.put(poly(curve([(48,82),(56,62),(82,40),(118,4),(104,38),(82,66),(62,88)],True)),hexes('0a1414','20383a','4a7272','90c4b8','ecfff6'),7,amt=.06,gloss=.8); p.flat(line([(60,76),(104,20)],2.6),(130,255,190),.9,True); p.glow(80,50,30,(0,70,40),.7)
    p.put(line([(34,68),(48,78),(62,96)],9),IRON,4,gloss=.6); p.put(poly([(30,58),(40,72),(30,74)]),IRON,3); p.put(poly([(72,100),(56,92),(56,102)]),IRON,3)
    p.put(line([(46,84),(18,112)],10),BLACK,5,'leather',.1,.3,.08); p.put(ell(15,115,8),IRON,6,gloss=.6); p.flat(ell(15,115,3),(120,255,180))
@icon('gear/rivendell_circlet.png')
def _(p):
    p.put(cut(ell(64,72,56,34),ell(64,68,50,27)),STEEL,4,gloss=.6,base=-.06); 
    for k in (-1,1):
        p.put(line([(64+k*52,60),(64+k*34,86),(64+k*14,92),(64,80)],6,4),GOLD,3,amt=.02,gloss=.6,base=.05); p.put(line([(64+k*46,84),(64+k*26,100),(64,98)],5,4),GOLD,2.4,amt=.02,gloss=.6)
        leaf(p,64+k*30,88,-90+k*30,22,6,GOLD); leaf(p,64+k*44,78,-90+k*20,18,5,GOLD)
    p.gem(64,90,10,13,BLUE); p.flat(star(80,66,7,2,4),(255,255,255))
@icon('gear/brown_staff.png')
def _(p):
    p.put(line([(20,122),(52,74),(74,40)],9,8),WOOD,5,'wood',.16,.1)
    for q in ([(72,44),(62,22),(76,6)],[(74,42),(96,40),(108,22)],[(72,40),(84,22),(98,8)]): p.put(line(q,8,4),WOOD,4,'wood',.16,.1)
    p.put(ell(86,28,11,13),hexes('2c1804','7c4a10','d8942c','ffdc7c','fffbe0'),10,'none',0,.8,.08); p.glow(86,28,20,(70,40,0),.6)
    for x,y,a in ((62,60,190),(66,54,20),(48,82,200),(76,8,-120),(108,24,-20)): leaf(p,x,y,a,20,6)
    p.put(ell(38,62,10,8),BONE,7,'fur',.1); p.put(ell(28,58,6),BONE,5,'fur',.1); p.put(poly([(22,58),(14,61),(23,62)]),GOLD,2); p.flat(ell(27,57,1.8),(20,14,10))
@icon('gear/black_cloak.png')
def _(p):
    p.old('gear/elven_cloak_eq.png',True).remap(hexes('060508','14121a','2a2732','4c4856','8a8698'),gain=1.6,lift=.02); p.put(ell(41,44,8),RED,5,'none',0,.7); p.put(cut(ell(41,44,10),ell(41,44,7)),IRON,2,gloss=.6)
@icon('gear/dwarf_mask.png')
def _(p):
    p.put(poly([(30,14),(98,14),(108,48),(100,86),(82,118),(64,106),(46,118),(28,86),(20,48)]),IRON,9,amt=.06,gloss=.5,base=.03); p.put(poly([(30,14),(98,14),(104,34),(64,28),(24,34)]),GOLD,4,amt=.03,gloss=.5)
    for k in (-1,1):
        p.put(poly([(64+k*6,40),(64+k*40,30),(64+k*38,44),(64+k*8,54)]),GOLD,4,amt=.02,gloss=.5); p.flat(poly([(64+k*10,54),(64+k*34,47),(64+k*30,60),(64+k*14,62)]),(12,8,10)); p.flat(ell(64+k*22,55,3),(255,170,60))
    p.put(poly([(59,48),(69,48),(75,74),(64,82),(53,74)]),GOLD,5,amt=.02,gloss=.5); p.flat(poly([(44,86),(84,86),(76,96),(52,96)]),(12,8,10))
    for x in (49,57,65,73): p.put(poly([(x,86),(x+7,86),(x+3.5,93)]),BONE,2)
@icon('gear/helm_gauntlet.png')
def _(p):
    p.put(poly([(28,72),(24,118),(82,118),(88,74)]),STEEL,8,gloss=.5); p.put(rect(20,104,68,12,3),GOLD,4,amt=.02,gloss=.5); p.put(rect(24,70,68,10,3),GOLD,4,amt=.02,gloss=.5)
    for i,x in enumerate((26,44,62,80)): p.put(rect(x,22+abs(i-1.4)*3,19,34,7),STEEL,8,gloss=.6); p.put(rect(x,46,19,28,5),STEEL,7,gloss=.5)
    p.put(poly(curve([(92,72),(110,62),(112,44),(98,38),(84,52)],True)),STEEL,8,gloss=.6)
    for x in (35,53,71,89): p.put(poly([(x-6,24),(x+6,24),(x,12)]),IRON,3)
    p.flat(line([(32,92),(80,92)],2.4),(60,70,90),.8)
@icon('gear/yew_bow.png')
def _(p):
    Y=hexes('100a08','34180e','6c3418','a85c2c','e8a868')
    p.flat(line([(20,14),(114,108)],2.6),(226,220,200)); p.put(line([(18,12),(58,14),(92,36),(112,70),(116,110)],7,7),Y,4,'wood',.08,.4)
    p.put(line([(80,26),(102,50)],13),LEATHER,5,'leather'); p.put(line([(12,18),(20,12),(30,12)],6),GOLD,3,amt=0,gloss=.5); p.put(line([(110,118),(116,110),(116,98)],6),GOLD,3,amt=0,gloss=.5)
@icon('gear/miner_lamp.png')
def _(p):
    p.put(cut(ell(64,18,16),ell(64,18,10)),IRON,3,gloss=.5); p.put(poly([(36,46),(48,28),(80,28),(92,46)]),IRON,7,gloss=.5,base=.03); p.put(rect(32,44,64,9,3),GOLD,4,amt=.02,gloss=.5); p.put(rect(32,100,64,14,3),IRON,5,gloss=.5,base=.03)
    p.put(rect(38,53,52,48),FIRE,24,'none',0,.3,.05); fire(p,64,98,.62); 
    for x in (36,54,74,92): p.put(line([(x,52),(x,102)],4.4),IRON,2,gloss=.4,cast=1)
@icon('gear/dunland_totem.png')
def _(p):
    p.put(line([(64,124),(64,60)],10),WOOD,5,'woodv',.14,.1); p.put(poly([(34,50),(30,12),(48,28),(80,28),(98,12),(94,50),(82,66),(76,88),(64,96),(52,88),(46,66)]),BONE,12,'leather',.08,.2)
    for k in (-1,1): p.flat(poly([(64+k*8,56),(64+k*24,46),(64+k*20,60)]),(20,12,14)); p.flat(ell(64+k*6,84,2.6),(20,12,14)); p.put(line([(64+k*10,96),(64+k*26,112)],3),LEATHER,1.5); leaf(p,64+k*26,108,90,18,5,RED)
    p.flat(line([(64,34),(64,60)],5),(170,40,26),.9); p.put(rect(54,98,20,8,2),RED,3,'cloth')
@icon('gear/maglor_harp.png')
def _(p):
    S_=hexes('1c2030','4a5674','8a9cbc','ccdcec','ffffff')
    p.put(line([(34,114),(26,70),(36,22),(54,10)],10,7),S_,4,amt=.03,gloss=.6); p.put(line([(54,10),(60,30),(84,36),(106,16)],8,6),S_,4,amt=.03,gloss=.6); p.put(line([(34,114),(70,98),(96,62),(106,16)],10,6),S_,5,amt=.03,gloss=.6)
    for i in range(6): t=i/5; p.flat(line([(40+t*48,22+t*12+8*math.sin(t*3)),(44+t*42,104-t*40-6*math.sin(t*3))],2.2),(160,210,255))
    p.gem(34,112,6,6,BLUE); p.gem(54,10,5,5,BLUE)
    for x,y in ((108,60),(116,82),(16,40)): p.flat(star(x,y,8,2.2,4),(220,240,255))
@icon('gear/gamgee_pan.png')
def _(p):
    p.put(line([(70,60),(114,14)],11,10),IRON,5,gloss=.5,base=.04); p.put(cut(ell(114,14,8),ell(114,14,3.4)),IRON,3,gloss=.5)
    p.put(ell(48,82,42,34),IRON,7,gloss=.5,base=.02); p.put(ell(48,79,35,27),BLACK,5,gloss=.3,base=.04)
    p.put(blob([(28,72),(36,60),(52,62),(66,68),(66,84),(52,94),(34,90)]),PALE,7,'none',0,.3,.06); p.put(ell(48,77,9.5),GOLD,8,'none',0,.7,.08)
    for x,y in ((26,92),(66,98)): p.put(ell(x,y,9,5,20),RED,4,'leather',.1,.3)

# supplies
@icon('items/athelas_kettle.png')
def _(p):
    p.put(line([(22,58),(28,14),(64,4),(100,14),(106,58)],5),IRON,2.4,gloss=.5); p.put(blob([(14,56),(16,90),(36,112),(64,116),(92,112),(112,90),(114,56)]),IRON,22,amt=.06,gloss=.5,base=.04); p.put(ell(64,55,52,15),IRON,4,gloss=.5,base=.08); p.put(ell(64,56,44,11),GHOST,8,'cloth',.1,.5,.08)
    leaf(p,60,56,-150,30,8); leaf(p,66,56,-30,32,8); leaf(p,64,54,-90,26,8)
    for q in ([(40,40),(34,28),(42,16)],[(88,40),(94,28),(86,16)]): p.flat(line(q,4,1.6),(214,240,226),.85)
@icon('items/signal_horn.png')
def _(p):
    p.old('gear/war_horn.png',True).remap(BLUE,lambda h,s,v,x,y:(s>.5)&(v<.5),1.8); p.put(poly([(16,70),(40,78),(36,112),(26,102),(14,112)]),RED,4,'cloth',.1); p.put(line([(14,72),(42,78)],5),GOLD,2,amt=0)
@icon('items/stone_brew.png')
def _(p):
    potion(p,STONE,PALE); 
    for x,y in ((50,90),(70,98),(76,82),(60,106)): p.put(ell(x,y,6,5),STONE,5,'stone',.1,.3,.05)
@icon('items/star_vial.png')
def _(p):
    potion(p,hexes('0a1450','2040b0','5494f0','bce4ff','ffffff'),PALE,18,34,STEEL); p.flat(star(64,86,24,5,4),(255,255,255)); p.glow(64,86,22,(80,80,40),.7)
    for x,y in ((22,38),(106,42),(110,100)): p.flat(star(x,y,8,2.2,4),(220,240,255))
@icon('items/lamp_oil.png')
def _(p):
    p.put(blob([(36,48),(20,78),(28,112),(60,120),(92,112),(100,78),(84,48)]),CLAY,24,'leather',.08,.4); p.put(rect(44,28,32,24,4),CLAY,10,'leather'); p.put(ell(60,28,20,6),CLAY,4,'leather',base=.08); p.put(line([(80,44),(106,54),(94,84)],8),CLAY,4,'leather')
    p.put(line([(60,30),(62,20),(66,16)],7),BONE,3,'cloth'); fire(p,66,20,.42); p.flat(poly([(60,64),(70,80),(68,92),(60,97),(52,92),(50,80)]),(255,180,50)); p.flat(poly([(60,78),(65,86),(60,93),(55,86)]),(255,246,190))
@icon('items/long_shafts.png')
def _(p):
    L_=hexes('0c2418','2c5a40','5a9a70','a0d4a8','e0ffe4')
    for dx,dy in ((-18,-16),(18,16),(0,0)):
        a,b=(20+dx*.8,108+dy*.8),(96+dx*.8,26+dy*.8); staff(p,a,b,BONE,4.6,4.4); p.put(poly([(b[0]-6,b[1]-4),(b[0]+17,b[1]-19),(b[0]+4,b[1]+8)]),GOLD,3,amt=.02,gloss=.6)
        for k in (-1,1): p.put(poly([(a[0]+4,a[1]-4),(a[0]+24,a[1]-26),(a[0]+24+k*8,a[1]-18+k*8),(a[0]+2+k*8,a[1]+4+k*5)]),L_,3,'cloth',.1)
    p.put(line([(46,58),(80,90)],9),LEATHER,4,'leather')
@icon('items/rider_brew.png')
def _(p):
    p.put(line([(26,50),(18,16),(64,6),(104,18),(100,50)],4),LEATHER,2); p.put(blob([(22,56),(16,86),(34,112),(64,118),(94,112),(112,86),(106,56),(64,42)]),LEATHER,20,'leather',.1,.3); p.put(rect(52,26,24,22,3),GOLD,8,amt=.03,gloss=.5); p.put(rect(55,14,18,16,3),WOOD,6,'wood')
    p.put(cut(ell(64,82,26),ell(64,82,21)),GOLD,2.6,amt=.02,gloss=.5); p.put(cut(line([(52,94),(50,76),(64,66),(78,76),(76,94)],8),blank()),STEEL,3,gloss=.5)
@icon('items/field_banner.png')
def _(p):
    staff(p,(26,122),(26,8),WOOD,7,7); p.put(poly([(18,16),(26,0),(34,16)]),STEEL,4,gloss=.6)
    p.put(poly([(30,20),(114,24),(92,48),(114,74),(30,78)]),hexes('10301c','1e5c34','3c8c4c','80c070','dcf4b0'),4,'cloth',.08,.15,add=2*np.sin(xx*.17)); p.put(poly(curve([(48,34),(74,34),(74,52),(61,66),(48,52)],True)),STEEL,5,gloss=.6); p.put(line([(61,34),(61,62)],4),GOLD,2,amt=0)
    p.put(blob([(4,120),(14,106),(38,106),(50,120)]),STONE,7,'stone',.12)

# ---- things standing on the field, from the front; dots.py lays them side by side in game/sites.png
@icon('sites/0cache.png')
def _(p):
    p.put(blob([(8,108),(16,72),(40,44),(74,40),(108,66),(120,108),(96,120),(30,120)]),LEAF,14,'leather',.18,.1)
    p.put(rect(34,66,60,44,3),WOOD,4,'wood',.14,.12); p.put(rect(30,58,68,14,3),WOOD,5,'wood',.14,.12,.08)
    for x in (42,80): p.put(rect(x,58,7,52,1),IRON,2.4,gloss=.4)
    p.put(rect(58,68,12,14,2),GOLD,3,gloss=.5); 
    for x,y,a in ((20,96,-60),(30,60,-100),(100,62,-70),(108,96,-120),(24,112,-30),(100,112,-150)): leaf(p,x,y,a,24,8)
    p.flat(line([(88,36),(94,24),(102,36)],4),(230,230,220)); p.flat(line([(94,24),(94,44)],4),(230,230,220))
@icon('sites/1vault.png')
def _(p):
    p.put(poly([(14,120),(14,40),(40,14),(88,14),(114,40),(114,120)]),STONE,8,'stone',.13,.1); p.put(poly([(30,120),(30,50),(48,32),(80,32),(98,50),(98,120)]),IRON,4,gloss=.4)
    for y in (58,84,110): p.put(rect(30,y,68,6),GOLD,3,amt=.03,gloss=.5)
    p.put(ell(64,74,17),GOLD,7,amt=.03,gloss=.6); p.put(ell(64,74,9),BLUE,8,'none',0,.8,.05)
    for x,y in ((22,56),(106,56),(22,90),(106,90)): p.flat(poly([(x,y-7),(x+5,y),(x,y+7),(x-5,y)]),(120,220,255))
@icon('sites/2spring.png')
def _(p):
    p.put(poly(curve([(14,92),(20,60),(40,30),(64,14),(88,30),(108,60),(114,92)],False)+[(100,92),(94,64),(80,44),(64,34),(48,44),(34,64),(28,92)]),PALE,6,'stone',.06,.2,-.04)
    p.put(ell(64,100,56,20),PALE,7,'stone',.07,.2,-.06); p.put(ell(64,97,46,14),hexes('0c2a5c','2068a8','4cb0e0','a4e8fc','ffffff'),10,'cloth',.1,.5,.04)
    p.flat(line([(64,40),(63,66),(64,94)],9,14),(196,240,255),.9); p.flat(line([(62,44),(61,90)],3),(255,255,255)); p.flat(ell(64,96,20,5),(236,252,255),.85)
    for x,y,a in ((18,88,-80),(26,58,-40),(104,60,-140),(112,88,-100)): leaf(p,x,y,a,20,6)
    p.flat(star(64,24,9,2.6,4),(255,255,240))
@icon('sites/3cocoon.png')
def _(p):
    p.put(line([(10,120),(20,60),(12,8)],10,7),WOOD,4,'woodv',.14); p.put(line([(118,120),(108,62),(116,6)],10,7),WOOD,4,'woodv',.14)
    for q in ([(16,16),(60,34),(112,14)],[(18,60),(50,66),(110,58)],[(14,106),(50,104),(114,108)],[(14,30),(46,50),(60,96)],[(112,28),(84,52),(70,100)],[(18,84),(40,86)],[(112,84),(88,86)]): p.put(line(q,3),PALE,1.4,'none',0,.2,cast=1)
    p.put(blob([(64,16),(84,30),(92,62),(86,98),(64,116),(42,98),(36,62),(44,30)]),PALE,20,'fur',.1,.2,-.04)
    for y in (36,50,64,80,96): p.flat(line([(44-(y>50)*4,y),(64,y+8),(86+(y>50)*2,y-2)],2.6),(140,150,170),.75,True)
    p.put(ell(64,46,10,12),CLAY,8,'none',0,.2,.1); p.flat(line([(58,46),(62,46)],2),(40,20,16)); p.flat(line([(67,46),(71,46)],2),(40,20,16)); p.put(line([(52,56),(64,60),(78,54)],6),PALE,2.4,'fur',.1)
@icon('sites/4barrow.png')
def _(p):
    p.put(blob([(4,118),(12,84),(36,52),(64,42),(92,52),(116,84),(124,118)]),LEAF,18,'leather',.18,.05,-.08)
    p.put(poly([(34,120),(34,68),(48,62),(48,120)]),STONE,5,'stone',.13); p.put(poly([(80,120),(80,62),(94,68),(94,120)]),STONE,5,'stone',.13); p.put(poly([(26,70),(28,52),(100,50),(104,68)]),STONE,5,'stone',.13,.1,.05)
    p.flat(rect(48,70,32,50),(12,14,22)); p.glow(64,98,20,(30,110,90),.9)
    for x in (57,71): p.flat(ell(x,92,2.4),(120,255,210))
    p.put(line([(18,110),(24,30)],5),IRON,2.4); p.put(line([(14,48),(34,50)],4),IRON,2)
    for x,y,a in ((14,112,-70),(110,112,-100),(100,46,-60)): leaf(p,x,y,a,20,6)
@icon('sites/5statue.png')
def _(p):
    p.put(rect(26,102,76,20,2),STONE,4,'stone',.13,.05); p.put(rect(34,92,60,12,2),STONE,4,'stone',.13,.1,.05)
    p.put(poly([(40,94),(36,56),(44,38),(84,38),(92,56),(88,94)]),STONE,10,'stone',.12,.1,.05); p.put(poly([(52,94),(54,54),(74,54),(76,94)]),STONE,5,'stone',.1,.1,-.04)
    p.put(ell(64,26,12,14),STONE,10,'stone',.08,.15,.08); p.put(poly([(50,20),(50,6),(57,13),(64,2),(71,13),(78,6),(78,20)]),STONE,4,'stone',.08,.2,.12)
    p.put(line([(64,50),(64,92)],6),STONE,3,'stone',.05,.2,.18); p.put(line([(52,56),(76,56)],5),STONE,2.4,'stone',.05,.2,.16); p.put(line([(42,46),(56,60)],9),STONE,4,'stone',.1,.1,.05); p.put(line([(86,46),(72,60)],9),STONE,4,'stone',.1,.1,.05)
    for x,y in ((30,100),(92,92),(44,42),(98,118)): p.put(ell(x,y,8,4),LEAF,4,'leather',.2,cast=1)
@icon('sites/6rune.png')
def _(p):
    p.put(poly(curve([(30,120),(26,60),(38,20),(64,6),(92,22),(104,64),(98,120)],True)),STONE,12,'stone',.14,.1); p.put(blob([(12,120),(24,104),(64,112),(104,104),(118,120)]),LEAF,7,'leather',.18)
    for q in ([(52,34),(52,60)],[(52,34),(66,44),(52,50)],[(76,34),(76,60)],[(76,46),(66,58)],[(46,72),(46,98)],[(46,72),(60,98)],[(60,72),(60,98)],[(72,72),(84,84),(72,98)],[(72,72),(72,98)]): p.flat(line(q,5,smooth=False),(20,60,110)); p.flat(line(q,3,smooth=False),(150,236,255))
    p.glow(64,62,40,(10,50,70),.8)
@icon('sites/7horn.png')
def _(p):
    p.put(blob([(6,120),(18,98),(48,90),(86,92),(112,102),(122,120)]),STONE,9,'stone',.15); p.put(line([(28,112),(28,18)],7,6),WOOD,3,'woodv',.14); p.put(poly([(28,18),(80,26),(66,40),(82,56),(28,52)]),RED,4,'cloth',.12); p.flat(line([(36,30),(60,34)],3),(240,210,150),.7,True)
    p.put(poly(curve([(48,76),(56,96),(76,104),(98,94),(108,66),(122,70),(118,98),(98,116),(68,116),(46,100)],True)),BONE,9,'leather',.05,.5); p.put(ell(114,66,11,6,16),GOLD,3,gloss=.5); p.put(line([(66,96),(62,116)],6),GOLD,3,gloss=.5); p.put(line([(92,92),(98,112)],6),GOLD,3,gloss=.5)
# ---- what a land itself puts on the field; dots.py lays these in game/realms.png
@icon('realms/0fire.png')
def _(p):
    p.put(rect(28,104,72,18,2),STONE,5,'stone',.13,.05); p.put(poly([(44,106),(48,78),(80,78),(84,106)]),STONE,7,'stone',.13,.1); p.put(poly([(26,62),(102,62),(88,82),(40,82)]),IRON,6,'metal',.08,.4,.02); p.put(line([(24,62),(104,62)],7),IRON,3,gloss=.5)
    p.put(blob([(40,62),(34,42),(46,30),(48,44),(58,8),(72,28),(76,18),(92,44),(88,62)]),hexes('8c1c0c','d8481c','f4902c','ffc84c','ffe88c'),12,'none',0,.2,.05); p.flat(blob([(52,62),(50,46),(62,28),(70,44),(78,40),(76,62)]),(255,226,120)); p.flat(blob([(58,62),(58,52),(64,42),(70,54),(69,62)]),(255,252,220))
@icon('realms/1hoard.png')
def _(p):
    p.put(blob([(8,120),(20,96),(44,78),(66,68),(92,80),(110,100),(120,120)]),GOLD,14,'cloth',.22,.5,-.02)
    for x,y in ((26,108),(42,94),(56,84),(74,82),(90,94),(102,108),(66,104),(48,110),(84,112),(34,118),(64,118)): coin(p,x,y,9,5)
    p.put(line([(38,88),(24,34)],7),STEEL if 'STEEL' in globals() else IRON,3,gloss=.6); p.put(line([(18,50),(42,44)],5),GOLD,2.4,gloss=.5); p.put(poly([(74,80),(70,52),(98,52),(94,80)]),GOLD,8,gloss=.6); p.put(ell(84,52,14,5),GOLD,3,gloss=.5); p.gem(84,66,5,6,RED); p.gem(58,92,6,5,BLUE)
@icon('realms/2web.png')
def _(p):
    c=(64,82)
    for a in range(0,360,36):
        x,y=c[0]+58*math.cos(math.radians(a)),c[1]+32*math.sin(math.radians(a)); p.put(line([c,(x,y)],3.4),PALE,1.6,'none',0,.2,.1,cast=1)
    for k in (.3,.55,.8):
        q=[(c[0]+58*k*(1-.06*(i%2))*math.cos(math.radians(i*18)),c[1]+32*k*(1-.06*(i%2))*math.sin(math.radians(i*18))) for i in range(21)]; p.put(line(q,3,smooth=False),PALE,1.4,'none',0,.2,.05,cast=1)
    for x,y in ((40,72),(92,92)): p.put(ell(x,y,7,5),PALE,4,'fur',.1)
@icon('realms/3heal.png')
def _(p):
    p.put(poly([(50,120),(56,84),(52,58),(76,58),(72,84),(80,120)]),PALE,7,'woodv',.1,.2,-.03); p.put(line([(62,74),(40,50)],8,5),PALE,3,'woodv',.08); p.put(line([(66,74),(90,48)],8,5),PALE,3,'woodv',.08)
    for x,y,rr in ((36,42,22),(92,42,22),(64,26,26),(48,54,16),(82,56,16)): p.put(ell(x,y,rr,rr*.8),GOLD,10,'fur',.25,.1,.02)
    for x,y,a in ((22,52,-150),(40,24,-110),(64,8,-90),(90,24,-60),(108,52,-20),(58,42,-80),(78,40,-40)): leaf(p,x,y,a,16,6,GOLD)
    for x,y,a in ((36,116,-150),(94,116,-30),(64,120,-90)): leaf(p,x,y,a,14,5)
