"""아랫마을에서 벌판으로 나가는 길 위의 풀을 game/lower/models/nature.glb에서 걷어 낸다. 여러 번 해도 된다.

gv python clear_lane.py go      go가 없으면 세어 보기만 한다
"""
import sys
from plan import *
import glb, numpy as np
from scipy.spatial import cKDTree
p=curve(LANE,.3); tree=cKDTree(p); t=np.linspace(0,1,len(p)); half=.62+1.55*smooth(.35,.9,t)
def hit(c):
    d,i=tree.query(c); return d<half[i]*.95+.1
for f in ('nature','thin'):
    path=f'{HERE}/../../game/lower/models/{f}.glb'; j,data=glb.split(path); tot=0
    for n in j['nodes']:
        if 'mesh' not in n or not any(k in n['name'] for k in ('grass','plants','dandelion','celandine','fern','flower')): continue
        off=np.array(n.get('translation',[0,0,0])); sc=np.array(n.get('scale',[1,1,1]))
        for q in j['meshes'][n['mesh']]['primitives']:
            v=glb.accessor(j,data,q['attributes']['POSITION'])*sc+off
            if v[:,0].max()<58: continue
            a=j['accessors'][q['indices']]; tr=glb.accessor(j,data,q['indices']).reshape(-1,3).copy()
            c=v[tr].mean(1); g=hit(c[:,[0,2]])
            if g.any():
                # 한 포기는 통째로: 이어진 삼각형을 묶는다
                from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
                e=np.concatenate([tr[:,[0,1]],tr[:,[1,2]]]); _,lab=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(v),)*2),directed=False)
                L=lab[tr[:,0]]; g=np.isin(L,np.unique(L[g])); tr[g]=0; tot+=g.sum()
                view=j['bufferViews'][a['bufferView']]; o=view.get('byteOffset',0)+a.get('byteOffset',0); data[o:o+tr.nbytes]=tr.tobytes()
                print(f,n['name'],g.sum(),len(tr))
    print(f,tot)
    if len(sys.argv)>1 and tot: glb.join(path,j,data)
