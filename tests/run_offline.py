#!/usr/bin/env python3
"""Run the exact-source JS regression suites without Stata or a server."""
import argparse, os, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor, TimeoutError as StillRunning
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument('--source',type=Path,default=ROOT/'suso.ado')
ap.add_argument('--dom',action='store_true',help='also run jsdom interactions; requires npm install in tests/')
ap.add_argument('--jobs',type=int,default=min(16,os.cpu_count() or 1),help='suites at the same time; 1 runs them one after another')
args=ap.parse_args()
node=shutil.which('node')
if not node: raise SystemExit('Node.js is required for the offline JavaScript suites.')
source=str(args.source.resolve())
dom_names={'demo_dom_regression.js','suite_layout_regression.js'}
paths=sorted((ROOT/'tests'/'baseline').glob('*.js'))
paths+=sorted(p for p in (ROOT/'tests').glob('*regression*.js') if p.name not in dom_names)
cases=[(p,source) for p in paths]
failed=[]
def suite(p,target,wait=None):
    if wait: wait.result()                       # the layout suite reads the rendered pages
    return subprocess.run([node,str(p),target],cwd=ROOT,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
def finished(run):
    while True:                                  # short waits: on Windows Ctrl+C is seen only between them
        try: return run.result(timeout=.2)
        except StillRunning: pass
def show(stream,data):
    stream.flush(); stream.buffer.write(data); stream.flush()
# Every suite is a process of its own and shares no file with the others, so they run at the
# same time. The results are printed in the fixed order of the list, each as soon as it is known:
# first the text of a suite, then its error text.
with tempfile.TemporaryDirectory(prefix='suso-regression-preview-') as preview, ThreadPoolExecutor(max(1,args.jobs)) as pool:
    render=None
    if args.dom:
        layout=ROOT/'tests'/'suite_layout_regression.js'
        if layout.exists():
            render=pool.submit(subprocess.run,[sys.executable,str(ROOT/'tools'/'render_demo.py'),'--source',source,'--out',preview],check=True,cwd=ROOT,stdout=subprocess.DEVNULL)
        cases.append((ROOT/'tests'/'demo_dom_regression.js',source))
        if render: cases.append((layout,preview))
    # longest first: the DOM suites are at the end of the list; one after another they run in the printed order
    order=cases[::-1] if args.jobs>1 else cases
    runs={p:pool.submit(suite,p,target,render if target==preview else None) for p,target in order}
    try:
        if render: finished(render)
        for p,target in cases:
            print('\nRUN '+str(p.relative_to(ROOT)),flush=True)
            result=finished(runs[p])
            show(sys.stdout,result.stdout); show(sys.stderr,result.stderr)
            if result.returncode:failed.append(p.name)
    except BaseException:                        # Ctrl+C or a failed render: do not start the suites that still wait
        for run in runs.values(): run.cancel()
        raise
print('\n'+('FAIL: '+', '.join(failed) if failed else f'PASS: {len(cases)} offline JavaScript suites'))
print('Stata/SFI and actual .dta report generation are outside this runner.')
sys.exit(bool(failed))
