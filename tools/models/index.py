"""Writes index.json for game/models/aircraft and game/models/enemies from the exported GLBs and the source records.
usage: python -I index.py SOURCES.json WORKDIR"""
import json,struct,sys,pathlib
SRC=json.load(open(sys.argv[1])); WK=pathlib.Path(sys.argv[2]); G=pathlib.Path(__file__).resolve().parents[2]/'game/models'
LIC={'by':('CC-BY 4.0','https://creativecommons.org/licenses/by/4.0/')}
A=[('zlin','c2d943fd9e60465cb576903ba2bbbe56','Zlín Z-50 „Kamzík“','Obratný akrobatický letoun pro první lety.'),
('trojan','aea0923d7cda48eba3a16a03eccc1bf8','T-28 „Vichr“','Silný cvičný letoun s hvězdicovým motorem.'),
('warhawk','4Wh27miUpLqq9B3NUuluXCwZ4Ie','P-40 „Rys“','Odolná stíhačka se žraločí tlamou.'),
('mb5','7Bj1jvaIWwSPFEhySDQbonI0iqE','MB.5 „Orel“','Těžká stíhačka s protiběžnými vrtulemi a kanony.'),
('viper','ab6694051fd04111a1b578b43909e604','MB-339 „Blesk“','Rychlý proudový letoun.'),
('rorys',None,'RX-1 „Rorýs“','Nadzvukový letoun s lasery a opravným robotem.'),
('vazka',None,'RX-2 „Vážka“','Extrémně obratný letoun, umí zastavit i ve vzduchu.'),
('f35','dc727cb5c1404f26b3a29a7e2d50bb2b','F-35B „Poštolka“','Víceúčelová stíhačka se svislým startem, přistáním a visem.'),
('ledna','446509f090124f229e62bee447916708','DHC-2 „Ledňáček“','Obojživelný letoun, přistává na dráze i na vodě. Nese člun a rybářské vybavení.')]
E=[('e1','5a14d8cc4ee14c9bbd5ba13a38f44f44','Bf 109 „Sršeň“','Lehká stíhačka.'),
('e2','gIvHCgk2KedKkOIFe0tQJf54ceI','P-38 „Vidlice“','Dvoutrupá stíhačka.'),
('e3','fira25l1WptpPWMZCYwKyQ9j2g6','Go 229 „Netopýr“','Proudové samokřídlo, letoun es.'),
('drone','c1f0bfab4e924753994a8d953aad2621','D-117 „Stín“','Bojový dron.'),
('bomber','68660bbb4dd14d07b8fd0f3a7f80d7a9','B-17 „Kovadlina“','Těžký bombardér.'),
('flak','ae14b1a65be444f0a01f41844e142529','Protiletadlový dvojkanon 25 mm','Kanon v okopu z pytlů; písek, okop a bedny jsou vlastní práce.'),
('sam',None,'Raketová baterie K-4','Vlastní procedurální model.'),
('airship',None,'Vzducholoď „Leviatan“','Vlastní procedurální model.')]
def gltf(p):
    b=p.read_bytes(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); t=0
    for nd in j['nodes']:
        if 'mesh' in nd: t+=sum(j['accessors'][q['indices']]['count']//3 for q in j['meshes'][nd['mesh']]['primitives'])
    return j,t,round(len(b)/1048576,2)
SIGN='Osy v uzlech (Godot): Propeller rotace kolem místní Z; AileronL/R a Elevator* rotace kolem místní X, kladný úhel = odtoková hrana dolů; Rudder rotace kolem místní Y, kladný úhel = odtoková hrana doprava (+X).'
for d,L in(('aircraft',A),('enemies',E)):
    out=[]
    for id,uid,name,txt in L:
        j,t,mb=gltf(G/d/f'{id}.glb'); L1=G/d/f'{id}_lod1.glb'; lt=gltf(L1)[1] if L1.exists() else 0; w=json.load(open(WK/f'{id}.json')); s=SRC.get(uid) if uid else None
        out.append(dict(id=id,file=f'{id}.glb',lod=f'{id}_lod1.glb' if lt else '',name=name,description=txt,length=w['length'],span=w['span'],wingspan=w['span'],height=w['height'],tris=t,lod_tris=lt,size_mb=mb,
          author=s['author'] if s else 'vlastní práce projektu',title=s['title'] if s else name,url=s['url'] if s else '',license=LIC[s['license']][0] if s else 'vlastní dílo',license_url=LIC[s['license']][1] if s else '',
          changes='Upravená geometrie, oddělené pohyblivé části, nové textury PBR a fiktivní zbarvení.' if s else '',nodes=sorted(n['name'] for n in j['nodes']),notes=SIGN if d=='aircraft' or id[0]=='e' or id in('drone','bomber') else 'Turret: rotace kolem místní Y; Barrel: rotace kolem místní X, kladný úhel = hlavně nahoru.' if id in('flak','sam') else 'Střed trupu v počátku. Hardpoint_1-4 motory, 5 radar, 6 generátor. length/span/height jsou rozměry trupu pro zásahový elipsoid.'))
        print(f"{id:8} {t:6} {lt:5} {mb:5} MB  {w['length']}x{w['span']}x{w['height']}")
    (G/d/'index.json').write_text(json.dumps(out,ensure_ascii=False,indent=1)+'\n')
