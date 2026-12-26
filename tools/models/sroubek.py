"""Šroubek: opravárenský robot letounu Rorýs, vlastní návrh. Šest článkovaných nohou, svářecí rameno, cívka s drátem.
Uzly Stehno, Holen, Rameno a Predlokti mají počátek v kloubu; hra je klade podle inverzní kinematiky.
usage: python sroubek.py [geo] [paint] [export]"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from build import *
from aircraft import log
from paint import *
from procedural import Kit, lathe, poly, tube, xf, dup, T, R, bake_all, edges
from liveries import A as V
from rorys import mesh, grid, bird
WK=W+'/work'; F=np.float32; ID='sroubek'
SHELL,JOINT,STEEL,LENS,LAMP,COPPER,RUBBER,CREAM=range(8)
OB=['Telo','Stehno','Holen','Rameno','Predlokti']
OFF=dict(Telo=(0,0,0),Stehno=(1.5,0,0),Holen=(3,0,0),Rameno=(4.5,0,0),Predlokti=(6,0,0))   # při pečení stojí díly od sebe
HIP=[(.155,.185),(.180,.0),(.155,-.185)]; FEM,TIB=.24,.31
def shell(ns=44,na=48):
    y=np.cos(np.linspace(0,np.pi,ns)); a=np.linspace(0,2*np.pi,na,endpoint=False); rows=[]
    for q in y:
        e=max(1-abs(q)**2.7,0)**(1/2.3); w=.158*e*(1.-.10*q); up=.115*e*(1-.12*q); dn=.050*e; c,s=np.cos(a),np.sin(a); x=np.sign(c)*np.abs(c)**.80*w; z=np.sign(s)*np.abs(s)**.86; z=np.where(z>0,z*up,z*dn); rows.append(np.stack([x,np.full(na,q*.300),z],-1))
    return grid(rows,'krunýř')
def geo():
    reset(); k=Kit(); k.unit('Telo')
    k.add(shell(),SHELL)
    # podvozek a lem mezi krunýřem a spodkem
    k.add(box((0,0,-.030),(.250,.50,.055),.022,3),JOINT); k.add(box((0,0,-.002),(.330,.44,.014),.006,2),STEEL)
    # hřbetní lišty a víka
    for y in(-.115,.075): k.add(poly([(-.150,.02),(-.128,.094),(-.075,.128),(0,.137),(.075,.128),(.128,.094),(.150,.02),(.139,.02),(.118,.086),(.070,.117),(0,.125),(-.070,.117),(-.118,.086),(-.139,.02)],.016,'y',(0,y,-.003),.002),STEEL)
    k.add(box((0,-.02,.122),(.085,.11,.014),.005,2),CREAM); [k.add(cyl((s*.034,-.02+t*.045,.127),(s*.034,-.02+t*.045,.132),.005,seg=6),STEEL) for s in(-1,1) for t in(-1,1)]
    # madlo, za které robota vyndá mechanik
    k.add(tube([(-.045,-.155,.105),(-.045,-.160,.150),(.045,-.160,.150),(.045,-.155,.105)],.0075,10),STEEL); k.add(cyl((-.032,-.160,.150),(.032,-.160,.150),.0115,seg=14),RUBBER)
    # hlava: jedna velká a dvě malé čočky vedle sebe v pancéřovém rámu
    k.add(box((0,.292,.030),(.190,.070,.082),.018,3),JOINT); k.add(box((0,.318,.076),(.205,.055,.014),.005,2,(math.radians(-9),0,0)),SHELL)
    def eye(x,z,r,cl):
        k.add(lathe([(.300,r*1.35),(.340,r*1.35),(.346,r*1.22),(.346,r*1.02),(.336,r*1.0)],28,c=(x,0,z)),STEEL); k.add(sphere((x,.328,z),r*1.02,22,12,(1,.55,1)),cl)
    eye(-.040,.032,.030,LENS); eye(.034,.044,.0135,LENS); eye(.066,.024,.0135,LAMP); k.add(cyl((.034,.325,.010),(.034,.338,.010),.007,seg=12),COPPER)
    # láhve s plynem na bocích vzadu a cívka drátu
    for s in(-1,1):
        k.add(lathe([(-.255,.0),(-.252,.016),(-.240,.025),(-.075,.025),(-.055,.018),(-.050,.009),(-.030,.009),(-.030,.0)],22,c=(s*.120,0,.098)),COPPER if s<0 else CREAM); 
        for y in(-.215,-.105): k.add(lathe([(y-.007,.0255),(y-.007,.0285),(y+.007,.0285),(y+.007,.0255)],22,c=(s*.120,0,.098)),STEEL)
    k.add(tube([(-.120,-.035,.100),(-.105,.02,.122),(-.075,.10,.118),(-.052,.17,.098)],.005,8),RUBBER)
    for s in(-1,1): k.add(lathe([(s*.040,.0),(s*.040,.062),(s*.046,.062),(s*.046,.0)],30,'x',(0,-.300,.030)),STEEL)
    k.add(lathe([(-.040,.048)]+[(-.040+.004*i+d,r) for i in range(20) for d,r in((.0005,.046),(.002,.050),(.0035,.046))]+[(.040,.048)],26,'x',(0,-.300,.030)),COPPER)
    k.add(poly([(-.02,.0),(.02,.0),(.012,.09),(-.012,.09)],.008,'x',(-.052,-.285,-.045),.002),STEEL); k.add(poly([(-.02,.0),(.02,.0),(.012,.09),(-.012,.09)],.008,'x',(.052,-.285,-.045),.002),STEEL)
    # kyčle, patka ramene, anténka, magnety
    for x,y in HIP:
        for s in(-1,1): k.add(cyl((s*x,y,-.030),(s*x,y,.030),.030,seg=22),JOINT); k.add(cyl((s*x,y,.030),(s*x,y,.037),.020,seg=6),COPPER); k.add(box((s*(x-.03),y,0),(.06,.045,.036),.008,2),STEEL)
    k.add(cyl((.075,.185,.075),(.075,.185,.112),.026,seg=22),JOINT); k.add(cyl((-.085,-.02,.10),(-.095,-.03,.225),.0028,.0018,8),STEEL); k.add(sphere((-.095,-.03,.227),.007,12,8),LAMP)
    # noha: stehno
    k.unit('Stehno'); o=OFF['Stehno']; M=T(*o)
    k.add(xf(cyl((0,-.026,0),(0,.026,0),.026,seg=20),M),JOINT); k.add(xf(poly([(.0,-.020),(.0,.020),(.09,.030),(.20,.022),(FEM,.017),(FEM,-.017),(.18,-.014),(.08,-.016)],.034,'y',(0,0,0),.006),M),SHELL)
    k.add(xf(cyl((.02,0,-.026),(.150,0,-.020),.0085,seg=12),M),STEEL); k.add(xf(cyl((.09,0,-.0235),(.205,0,-.018),.0052,seg=10),M),COPPER); k.add(xf(cyl((FEM,-.024,0),(FEM,.024,0),.021,seg=18),M),JOINT)
    for s in(-1,1): k.add(xf(cyl((FEM,s*.024,0),(FEM,s*.029,0),.012,seg=6),M),STEEL)
    # holeň s magnetickou patkou
    k.unit('Holen'); M=T(*OFF['Holen']); k.add(xf(poly([(-.012,-.015),(-.012,.015),(.06,.021),(.17,.012),(.235,.008),(.235,-.008),(.15,-.010)],.024,'y',(0,0,0),.004),M),CREAM); k.add(xf(cyl((.21,0,0),(.275,0,0),.0085,seg=14),M),STEEL); k.add(xf(sphere((.280,0,0),.0145,14,10),M),COPPER); k.add(xf(lathe([(.283,.0),(.283,.020),(.296,.027),(TIB,.027),(TIB,.0)],20,'x'),M),RUBBER)
    k.add(xf(tube([(.01,.014,.012),(.09,.016,.022),(.18,.012,.014)],.0036,8),M),RUBBER)
    # svářecí rameno: osa vpřed
    k.unit('Rameno'); M=T(*OFF['Rameno']); k.add(xf(cyl((-.020,0,0),(.020,0,0),.021,seg=20),M),JOINT)
    for s in(-1,1): k.add(xf(poly([(-.012,-.012),(-.012,.012),(.18,.009),(.18,-.009)],.007,'x',(s*.0145,0,0),.002),M),SHELL)
    k.add(xf(cyl((0,.02,0),(0,.12,0),.0075,seg=12),M),STEEL); k.add(xf(cyl((-.020,.18,0),(.020,.18,0),.016,seg=18),M),JOINT)
    k.unit('Predlokti'); M=T(*OFF['Predlokti']); k.add(xf(lathe([(-.012,.0),(-.010,.011),(.09,.010),(.095,.014),(.125,.014),(.130,.008),(.165,.0065),(.170,.003),(.195,.0022),(.195,.0)],20),M),STEEL); k.add(xf(lathe([(.098,.0145),(.099,.0165),(.121,.0165),(.122,.0145)],20),M),COPPER); k.add(xf(lathe([(.150,.0),(.150,.0115),(.176,.0095),(.176,.0080),(.155,.0085)],20),M),COPPER)
    k.add(xf(tube([(.0,.0,.014),(.0,.05,.024),(.0,.10,.018)],.0035,8),M),RUBBER)
    U=k.join(); [attr(U[n],'obj',i) for i,n in enumerate(OB)]; o=join([U[n] for n in OB],'hull'); print('tris',tris(o)); w=np.ones(len(o.data.polygons),F); w[np.isin(getattr_(o,'part'),(LENS,LAMP))]=1.6
    bake_all(o,ID,int(os.environ.get('RES','2048')),.10,weights=w,smooth_=34); bpy.ops.wm.save_as_mainfile(filepath=f'{WK}/{ID}.blend')
def paint():
    res=int(os.environ.get('RES','2048')); p=Paint(dict(np.load(f'{WK}/{ID}.npz')),res); print('px',p.px); P,N=p.P,p.N; k=p.part; x,y,z=P.T; body=x<.8
    n=fbm(P,14,4,5); fi=noise(P,260,3); gr=fbm(P,34,4,6); OCH=hexc('d08a24'); CR=hexc('ddd6c2'); G=hexc('2a2f33')
    def put(c,col,r,m,a=.14):
        q=k==c; p.alb[q]=np.asarray(col,F)*(1+a*2*(n[q]-.5)+.5*a*(fi[q]-.5))[:,None]; p.rough[q]=r+.16*(gr[q]-.5); p.metal[q]=m
    put(SHELL,OCH,.44,0); put(CREAM,CR,.46,0); put(JOINT,G,.55,.2); put(STEEL,(.30,.31,.32),.32,.9); put(COPPER,(.66,.40,.24),.32,.92,.2); put(RUBBER,(.045,.045,.048),.85,0); put(LENS,(.012,.02,.026),.05,0,.0); put(LAMP,(.75,.95,1.),.2,0,0)
    sh=(k==SHELL)&body
    # krémový pás, výstražné šrafy vzadu, znak a číslo
    p.mix(CR,sh*ss(.150,.147,y)*ss(.103,.106,y)); q=sh*ss(-.150,-.153,y)*ss(-.236,-.233,y)*(z>.0); p.mix(G,q*(np.sin((x+y*.9+z*.4)*150)>0)); 
    p.mix(G,(k==SHELL)*(~body)*(x<3)*ss(1.69,1.692,x)*ss(1.712,1.710,x))
    B=bird(256,'2a2f33'); 
    for s in(-1,1): p.decal(text('Š-6',G,200),(s*.15,.018,.052),(0,s,0),(0,0,1),(.085,.036),sh&(N[:,0]*s>.25)); p.decal(text('ŠROUBEK',CR,160),(s*.13,-.045,.010),(0,s,0),(0,0,1),(.001,.001),sh&False)
    p.decal(B,(0,-.02,.13),(1,0,0),(0,1,0),(.070,.070),(k==CREAM)&body&(N[:,2]>.7)); p.decal(text('ŠROUBEK',CR,200),(0,.045,.12),(1,0,0),(0,1,0),(.105,.022),sh&(N[:,2]>.4)&(y>.02)&(y<.066))
    # dělicí spáry krunýře s výškou
    for yy in(.195,-.02,-.150): d=np.abs(y-yy); w=sh*ss(.0022,.0008,d); p.mix(V(.03,.03,.03),w*.85); p.h-=.0012*w
    d=np.abs(z-.022); w=sh*ss(.0020,.0008,d); p.mix(V(.03,.03,.03),w*.8); p.h-=.0010*w
    # nýty podél spár
    for yy in(.183,-.032,-.138):
        a=np.arctan2(x,z+.02)*.14/.016; w=sh*ss(.0030,.0022,np.hypot(y-yy,(a-np.round(a))*.016))*(z>.02); p.alb*=(1-.35*w)[:,None]; p.h+=.0006*w
    # odřené hrany, svářečský popílek, olej
    pt=np.isin(k,(SHELL,CREAM)); rm=p.rim(max(.0035,p.px*3)); e=pt*ss(.62,.95,rm*.8+.5*fbm(P,95,3,91)*ss(0,.3,rm)); p.mix(V(.42,.42,.42),e*.85); p.metal+=(.85-p.metal)*e*.8; p.rough+=(.34-p.rough)*e
    c=pt*ss(.70,.76,fbm(P,70,4,33))*.8; p.mix(V(.30,.30,.30),c); p.metal+=(.7-p.metal)*c*.6
    g=np.clip((1-p.ao)*1.1*ss(.2,.6,gr)+.30*ss(.5,.8,fbm(P*V(1,1,.25),40,3,7)),0,.75)*~np.isin(k,(LENS,LAMP)); p.mix(V(.075,.065,.055),g*.8); p.rough+=(.8-p.rough)*g*.6; p.metal*=1-g*.5
    f=body*np.exp(-((y-.31)**2+(x-.05)**2+(z-.05)**2)/.0035)*ss(.35,.7,n)*~np.isin(k,(LENS,LAMP)); p.mix(V(.05,.045,.045),f*.6)
    p.save(f'{WK}/{ID}',size=res,ao_in_alb=.5); em=np.zeros((len(P),3),F); em[k==LAMP]=V(.45,.95,1.); q=k==LENS; r=np.hypot(x+.040,z-.032); em[q]=V(.05,.75,.95)*(np.exp(-(r[q]/.011)**2)*(y[q]>.3))[:,None]; im=(p.fill(p.image(em))[::-1]*255).clip(0,255).astype(np.uint8); cv2.imwrite(f'{WK}/{ID}_emi.png',cv2.resize(im,(512,512),interpolation=cv2.INTER_AREA)[...,::-1]); log('paint')
def export_():
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/{ID}.blend'); o=bpy.data.objects['hull']; ma=pbr_material(ID,f'{WK}/{ID}'); nt=ma.node_tree; b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{WK}/{ID}_emi.png'); t.image.name=ID+'_emi'; u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='atlas'; nt.links.new(u.outputs[0],t.inputs[0]); nt.links.new(t.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=5.
    o.data.materials.clear(); o.data.materials.append(ma); out={}
    for i in range(4,0,-1): out[OB[i]]=split_faces(o,getattr_(o,'obj')==i,OB[i])
    out['Telo']=o; o.name='Telo'
    for n in OB[1:]: pivot(out[n],OFF[n]); out[n].location=(0,0,0)
    for q in out.values(): finish_uvs(q)
    path=f'{OUT}/aircraft/{ID}.glb'; export(path,list(out.values()),90); report(path)
    # sestava jen pro náhled
    if len(sys.argv)>1 and 'sestava' in sys.argv:
        for x,y in HIP:
            for s in(-1,1):
                yaw=math.degrees(math.atan2(y*1.1,x+.06)); A=T(s*x,y,0)@(R(yaw,'Z') if s>0 else R(180-yaw,'Z'))@R(-38,'Y'); dup(out['Stehno'],Matrix()).matrix_world=A; dup(out['Holen'],Matrix()).matrix_world=A@T(FEM,0,0)@R(112,'Y')
        out['Stehno'].hide_render=out['Holen'].hide_render=True; A=T(.075,.185,.125)@R(38,'X'); out['Rameno'].matrix_world=A; out['Predlokti'].matrix_world=A@T(0,.18,0)@R(-80,'X'); bpy.data.objects.remove(out['Stehno']); bpy.data.objects.remove(out['Holen']); bpy.ops.export_scene.gltf(filepath=W+'/prev/sroubek_sestava.glb')
if __name__=='__main__':
    st=[a for a in sys.argv[1:] if a!='sestava'] or ['geo','paint','export']
    if 'geo' in st: geo()
    if 'paint' in st: paint()
    if 'export' in st: export_()
