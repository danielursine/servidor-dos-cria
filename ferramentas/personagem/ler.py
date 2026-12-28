"""Lê a escultura exportada do Meshy: export APRENDIZ_GLB=/caminho/arquivo.glb"""
import json,os,struct,numpy as np
def glb():
    b=open(os.environ['APRENDIZ_GLB'],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); d=b[28+n:]
    def a(i):
        x=j['accessors'][i]; v=j['bufferViews'][x['bufferView']]; o=v.get('byteOffset',0)+x.get('byteOffset',0); c={'VEC3':3,'SCALAR':1}[x['type']]
        return np.frombuffer(d,{5126:'<f4',5125:'<u4'}[x['componentType']],x['count']*c,o).reshape(-1,c)
    return a(0).astype(float),a(1).astype(float),a(2).reshape(-1,3).astype(int)
