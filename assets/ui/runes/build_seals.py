"""Original limited-palette bindrune parts and quiet slot skins.
Native pixel-art-ui spec generator; no ImageGen or external artwork.
Run python build_seals.py, then plugin/scripts/backends.py on both spec.json files.
"""
from pathlib import Path
import json
ROOT=Path(__file__).resolve().parent
PALETTE={'d':'#211d2a','s':'#443846','m':'#74614f','g':'#b69b72','p':'#e2c892','t':'#6eaaa6','h':'#a0cbc1'}
# Every 7px component begins on (0,3), so its strokes join the common shaft.
# Hand-authored physical/knot motifs, never Latin initial letters or arrows.
PATHS={
'leva':[[(0,3),(2,3),(2,1),(6,1),(6,3)],[(2,3),(4,5),(6,5)]],
'trahe':[[(0,3),(5,3),(5,1),(3,1),(3,5),(6,5)]],
'iace':[[(0,3),(2,3),(4,1),(6,1),(6,5),(4,5)]],
'muta':[[(0,3),(2,3),(4,1),(6,3),(4,5),(2,3)]],
'crea':[[(0,3),(2,3),(2,1),(6,1),(6,5),(2,5),(2,3)],[(4,1),(4,5)]],
'solve':[[(0,3),(6,3)],[(2,1),(2,5)],[(5,1),(4,3),(5,5)]],
'liber':[[(0,3),(2,3),(2,1),(4,2),(6,1),(6,5),(4,4),(2,5),(2,3)],[(4,2),(4,4)]],
'arca':[[(0,3),(2,3),(2,1),(6,1),(6,5),(2,5),(2,3)],[(2,2),(6,2)]],
'cubus':[[(0,3),(2,3),(2,1),(5,0),(6,1),(6,5),(3,6),(2,5),(2,3)],[(2,1),(3,2),(6,1)],[(3,2),(3,6)]],
'sphaera':[[(0,3),(2,3),(3,1),(5,1),(6,3),(5,5),(3,5),(2,3)],[(4,1),(4,5)]],
'ego':[[(0,3),(3,3),(3,1),(5,1),(5,3),(3,3),(2,5),(6,5)]],
'hostis':[[(0,3),(2,3),(3,1),(5,1),(6,3),(4,5),(2,3)],[(4,1),(4,5)]],
'hic':[[(0,3),(3,3),(3,1),(5,1),(5,5),(3,5),(3,3)],[(1,1),(1,5)]],
'res':[[(0,3),(2,3),(4,1),(6,3),(4,5),(2,3)],[(4,3),(6,3)]],
'lapis':[[(0,3),(2,3),(3,1),(6,1),(6,5),(2,5),(2,3)],[(3,1),(4,3),(2,5)]],
'ferrum':[[(0,3),(2,3),(2,1),(6,1)],[(2,3),(6,3)],[(2,3),(2,5),(6,5)]],
'lignum':[[(0,3),(2,3),(4,1),(6,1)],[(2,3),(4,5),(6,5)],[(4,1),(4,5)]],
'charta':[[(0,3),(2,3),(2,1),(5,1),(6,2),(6,5),(2,5),(2,3)],[(5,1),(5,2),(6,2)]],
'glacies':[[(0,3),(6,3)],[(2,1),(4,3),(2,5)],[(5,1),(3,3),(5,5)]],
'lucerna':[[(0,3),(2,3),(2,5),(6,5),(6,3),(2,3)],[(4,3),(4,1),(5,2),(4,3)]],
'ardens':[[(0,3),(2,3),(2,5),(6,5),(5,3),(5,1),(3,3),(3,1),(2,3)]],
'gelidus':[[(0,3),(6,3)],[(3,0),(3,6)],[(1,1),(5,5)],[(1,5),(5,1)]],
'magnes':[[(0,3),(2,3),(2,1),(3,1),(3,4),(5,4),(5,1),(6,1),(6,5),(2,5),(2,3)]],
'gravis':[[(0,3),(3,3),(3,1),(5,1),(5,3)],[(3,3),(2,5),(6,5),(5,3)]],
'levis':[[(0,3),(2,3),(2,1),(6,1),(6,3)],[(3,3),(5,3)],[(4,1),(4,5)]],
'omnis':[[(0,3),(6,3)],[(2,1),(2,5)],[(4,1),(4,5)],[(6,1),(6,5)]],
'non':[[(0,3),(2,3),(2,1),(6,5),(6,3),(4,3)],[(2,5),(6,1)]],
'prope':[[(0,3),(2,3),(2,1),(4,1),(4,5),(2,5),(2,3)],[(4,3),(6,3),(6,1)]],
'ad':[[(0,3),(2,3),(2,1),(5,1),(5,5),(2,5),(2,3)],[(5,3),(6,3)]],
'ab':[[(0,3),(2,3),(4,1),(6,1),(6,5),(4,5),(2,3)]],
'super':[[(0,3),(3,3),(3,1),(6,1)],[(3,3),(3,5),(6,5)],[(5,1),(5,3)]],
'in':[[(0,3),(3,3),(3,1),(6,1),(6,5),(3,5),(3,3)]],
'et':[[(0,3),(2,3),(3,1),(5,1),(6,3),(5,5),(3,5),(2,3)],[(2,3),(6,3)]],
'aqua':[[(0,3),(1,3),(2,1),(3,3),(4,1),(5,3),(6,1)],[(1,3),(2,5),(3,3),(4,5),(5,3),(6,5)]],
'rota':[[(0,3),(1,3),(2,1),(5,1),(6,3),(5,5),(2,5),(1,3)],[(1,3),(6,3)],[(3,1),(4,5)],[(4,1),(3,5)]],
'funis':[[(0,3),(2,3),(3,1),(4,3),(3,5),(4,6)],[(4,3),(5,1),(6,3),(5,5)]],
'fluens':[[(0,3),(2,3),(3,1),(6,1)],[(2,3),(4,3),(5,4),(6,4)],[(2,3),(3,5),(6,6)]]}

def line(rows,a,b,color):
    x,y=a;dx=abs(b[0]-x);sx=1 if x<b[0] else -1;dy=-abs(b[1]-y);sy=1 if y<b[1] else -1;err=dx+dy
    while True:
        if 0<=x<len(rows[0]) and 0<=y<len(rows):rows[y][x]=color
        if (x,y)==b:break
        e=2*err
        if e>=dy:err+=dy;x+=sx
        if e<=dx:err+=dx;y+=sy

def frames():
    out={}
    for word,paths in PATHS.items():
        rows=[list('.'*7) for _ in range(7)]
        for path in paths:
            for a,b in zip(path,path[1:]):line(rows,a,b,'g')
        out[word]=[''.join(r) for r in rows]
    return out

def skin(active=False,hover=False,disabled=False):
    rows=[list('d'*40) for _ in range(40)]
    border='g' if active else 'm' if hover else 's'
    for a,b in [((2,0),(37,0)),((39,2),(39,37)),((2,39),(37,39)),((0,2),(0,37)),((0,2),(2,0)),((37,0),(39,2)),((39,37),(37,39)),((2,39),(0,37))]:line(rows,a,b,border)
    if active:
        for a,b in [((4,2),(12,2)),((2,4),(2,12)),((27,2),(35,2)),((37,4),(37,12))]:line(rows,a,b,'p')
        for a,b in [((15,38),(24,38)),((17,37),(22,37))]:line(rows,a,b,'t')
    for x,y in [(0,0),(1,0),(0,1),(38,0),(39,0),(39,1),(0,38),(0,39),(1,39),(39,38),(39,39),(38,39)]:rows[y][x]='.'
    return [''.join(r) for r in rows]

def build():
    components=frames();(ROOT/'components').mkdir(exist_ok=True);(ROOT/'skins').mkdir(exist_ok=True)
    spec={'palette':PALETTE,'frames':components,'sheet':{'columns':11}}
    (ROOT/'components/spec.json').write_text(json.dumps(spec,indent=2),encoding='utf8')
    skins={'palette':PALETTE,'frames':{'normal':skin(),'hover':skin(hover=True),'selected':skin(active=True),'disabled':skin(disabled=True)},'sheet':{'columns':4}}
    (ROOT/'skins/spec.json').write_text(json.dumps(skins,indent=2),encoding='utf8')
    (ROOT/'seal_components.json').write_text(json.dumps({'schema':1,'source':'build_seals.py','grid':7,'words':components,'paths':{w:[[list(p) for p in path] for path in paths] for w,paths in PATHS.items()},'order':'Token order alternates joined left/right branches from crown to base; further tokens occupy inward layers. No sorting/hashing.'},indent=2),encoding='utf8')
    print('SEAL_COMPONENTS',len(components),'palette',len(PALETTE))
if __name__=='__main__':build()
