# blender ... --python batch.py -- look.py a.png a.xfbin + export.py plan.json + ...
# Runs several tools/storm scripts after each other in one Blender start ("+" stands between jobs), so several heroes
# stand in the heavy-program line once. A job that fails is named at the end and does not stop the others.
import os, runpy, sys, traceback
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
jobs, bad = [[]], []
for a in sys.argv[sys.argv.index('--') + 1:]:
    if a == '+': jobs.append([])
    else: jobs[-1].append(a)
for job in jobs:
    print('JOB', job, flush=True)
    sys.argv = ['blender', '--'] + job[1:]
    try: runpy.run_path(os.path.join(here, job[0]), run_name='__main__')
    except SystemExit as e:
        if e.code: bad.append(job)
    except Exception:
        traceback.print_exc(); bad.append(job)
print('BATCH', len(jobs), 'jobs, failed:', bad)
sys.exit(1 if bad else 0)
