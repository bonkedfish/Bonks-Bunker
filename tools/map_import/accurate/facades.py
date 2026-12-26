"""facades.py - D-196: wall look, storey height and windows per building (from photos of the real buildings: UNK
red-brown brick with tall punched windows on most halls, the Health & Sports Center light precast with few
windows, the Calvin T. Ryan Library near-windowless brick; Big Apple split-face block + ribbed metal panels).
Anything not listed: campus-size OSM buildings in the UNK site take campus_brick, the rest keep the generic look."""
RULES = [  # (name contains, fields)
    ("Calvin T Ryan Library", dict(look="campus_brick", no_windows=True)),
    ("Centennial Towers", dict(look="campus_brick", floor_h=2.95)),
    ("Copeland Hall", dict(look="campus_brick", floor_h=4.2)),
    ("Fine Arts", dict(look="campus_brick", floor_h=4.5)),
    ("Antelope Hall", dict(look="campus_brick", floor_h=3.4)),
    ("Nester Hall", dict(look="campus_brick", floor_h=3.0)),
    ("Mantor Hall", dict(look="campus_brick", floor_h=3.0)),
    ("Men's Hall", dict(look="campus_brick", floor_h=3.3)),
    ("Martin Hall", dict(look="campus_brick", floor_h=3.0)),
    ("Kearney Cinema", dict(look="precast", no_windows=True)),
    ("Cash-Wa", dict(look="metal_panel", no_windows=True)),
]

def apply(b, site):
    name=b.get('name','')
    for key,f in RULES:
        if key in name:
            b.update(f); break
    else:
        big=b['area']>900 and b['id'].startswith('osm')
        if site=='unk' and big:
            b['look']='campus_brick'
            if b['area']>12000: b.update(look='precast', no_windows=True)  # Health & Sports Center (unnamed in OSM)
        elif site=='big_apple' and b['area']>900:
            b.update(look='metal_panel', no_windows=True)  # warehouses / big box stores on W 4th St
    if 'floor_h' not in b and b.get('osm_levels') and b.get('kind')=='flat' and b.get('tiers'):
        try:
            lv=float(b['osm_levels']); top=max(t['h'] for t in b['tiers'])
            if lv>=1 and 2.7<=top/lv<=5.5: b['floor_h']=round(top/lv,2)
        except ValueError: pass
    return b
