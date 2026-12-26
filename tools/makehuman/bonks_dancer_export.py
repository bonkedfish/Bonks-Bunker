# Bonk's Bunker D-210: batch-exports club dancer models. Runs ~20 s after MakeHuman starts, only if
# <user data>/dancer_jobs.txt exists ("mhm|hair proxy|out fbx" per line); renames it to .done afterwards and logs to
# dancer_jobs_log.txt. Uses the same FBX exporter config as the Export tab (binary, feet on ground, current units).
import os, sys, importlib, traceback
import mh

JOBS = os.path.join(mh.getPath(''), 'dancer_jobs.txt')
LOG = os.path.join(mh.getPath(''), 'dancer_jobs_log.txt')


def _log(msg):
    with open(LOG, 'a', encoding='utf-8') as f:
        f.write(msg + '\n')


def _select(app, cat, task, path):
    tv = app.getCategory(cat).getTaskByName(task)
    tv.selectProxy(path)


def _run():
    from core import G
    app = G.app
    try:
        lines = [l.strip() for l in open(JOBS, encoding='utf-8') if l.strip()]
        os.replace(JOBS, JOBS + '.done')
        fbx = sys.modules['9_export_fbx']
        mh2fbx = importlib.import_module('9_export_fbx.mh2fbx')
        export_tv = app.getCategory('Files').getTaskByName('Export')
        for line in lines:
            mhm, hair, out = line.split('|')
            try:
                app.loadHumanMHM(mhm)
                human = app.selectedHuman
                if hair:
                    _select(app, 'Geometries', 'Hair', hair)
                if getattr(human, 'eyebrowsProxy', None) is None:
                    _select(app, 'Geometries', 'Eyebrows', mh.getSysDataPath('eyebrows/eyebrow001/eyebrow001.mhpxy'))
                h = human.getHeight()
                human.setHeight(min(1.0, h + 0.01))
                human.applyAllTargets()
                human.setHeight(h)
                human.applyAllTargets()
                cfg = fbx.FbxConfig()
                cfg.feetOnGround = True
                cfg.scale, cfg.unit = export_tv.getScale()
                cfg.scale *= 10
                cfg.binary = True
                cfg.setHuman(human)
                mh2fbx.exportFbx(out, cfg)
                sk = human.getSkeleton()
                _log('OK %s -> %s (skeleton %s, hair %s, brows %s, clothes %s)' % (mhm, out, sk.name if sk else None,
                     getattr(human.hairProxy, 'name', None), getattr(human.eyebrowsProxy, 'name', None),
                     [c.name for c in human.clothesProxies.values()]))
            except Exception:
                _log('FAIL %s\n%s' % (line, traceback.format_exc()))
        _log('DONE')
    except Exception:
        _log('FAIL batch\n' + traceback.format_exc())


def load(app):
    if not os.path.isfile(JOBS):
        return
    from PyQt5 import QtCore
    QtCore.QTimer.singleShot(20000, _run)


def unload(app):
    pass
