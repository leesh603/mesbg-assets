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
    p.put(r(rect(24,14,74,88,3)),cover,4,'leather',.10 if worn else .06,.18)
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
