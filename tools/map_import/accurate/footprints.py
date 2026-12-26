"""footprints.py - D-196: building outlines for a site from OSM (+ Microsoft where OSM has none), in UTM 14N."""
import json, numpy as np, geo
SRC='/mnt/user-data/uploads/1Bonks_Bunker/data/map/source/'

def area(p):
    x,y=p[:,0],p[:,1]; return 0.5*(np.dot(x,np.roll(y,-1))-np.dot(y,np.roll(x,-1)))

def load(lat0,lon0,lat1,lon1, osm_path=SRC+'kearney_landmarks.osm.json', ms_path=SRC+'kearney_landmarks.msbuildings.json'):
    out=[]
    d=json.load(open(osm_path))
    for e in d['elements']:
        t=e.get('tags',{}); g=e.get('geometry')
        if 'building' not in t or not g or e['type']!='way': continue
        lat=np.array([p['lat'] for p in g]); lon=np.array([p['lon'] for p in g])
        if lat.mean()<lat0 or lat.mean()>lat1 or lon.mean()<lon0 or lon.mean()>lon1: continue
        E,N=geo.ll_to_utm(lat,lon); p=np.c_[E,N]
        if np.allclose(p[0],p[-1]): p=p[:-1]
        if len(p)<3: continue
        if area(p)<0: p=p[::-1]
        out.append(dict(src='osm',id=e['id'],tags=t,poly=p))
    for b in d.get('elements',[]):
        if b['type']=='relation' and 'building' in b.get('tags',{}):
            for m in b.get('members',[]):
                if m.get('role')=='outer' and m.get('geometry'):
                    lat=np.array([p['lat'] for p in m['geometry']]); lon=np.array([p['lon'] for p in m['geometry']])
                    if lat.mean()<lat0 or lat.mean()>lat1 or lon.mean()<lon0 or lon.mean()>lon1: continue
                    E,N=geo.ll_to_utm(lat,lon); p=np.c_[E,N]
                    if np.allclose(p[0],p[-1]): p=p[:-1]
                    if area(p)<0: p=p[::-1]
                    out.append(dict(src='osm_rel',id=b['id'],tags=b['tags'],poly=p))
    ms=json.load(open(ms_path)).get('buildings',[])
    for i,b in enumerate(ms):
        c=np.array(b['coords']); lon=c[:,0]; lat=c[:,1]
        if lat.mean()<lat0 or lat.mean()>lat1 or lon.mean()<lon0 or lon.mean()>lon1: continue
        E,N=geo.ll_to_utm(lat,lon); p=np.c_[E,N]
        if np.allclose(p[0],p[-1]): p=p[:-1]
        if len(p)<3: continue
        if area(p)<0: p=p[::-1]
        out.append(dict(src='ms',id=i,tags={},poly=p,height=b.get('height',-1)))
    return out
