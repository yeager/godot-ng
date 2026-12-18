from pathlib import Path
import ast,hashlib,json,math,re
from PIL import Image
root=Path(__file__).resolve().parent
manifest=json.loads((root/'manifest.json').read_text())
assert manifest['state'] in ['commands exited zero; artifact audit pending','verified']
assert manifest['source_unchanged'] and manifest['binary_unchanged']
assert hashlib.sha256(Path(manifest['binary']).read_bytes()).hexdigest()==manifest['binary_sha256']
game=Path(__import__('os').environ['HARBORTOWN_GAME'])
assert all(hashlib.sha256((game/n).read_bytes()).hexdigest()==sha for n,sha in manifest['sources'].items())
assert [r['case'] for r in manifest['runs']]==['gl','vulkan']
assert all(r['returncode']==0 for r in manifest['runs'])
report={'accepted':True,'scope':'Short live city correctness smoke in two renderers, not full-route/long-session or paired FPS validation','cases':[]}
for run in manifest['runs']:
 name=run['case'];folder=root/name
 data=json.loads((folder/'metadata.json').read_text());log=(root/(name+'.log')).read_text()
 assert not re.search(r'^(?:SCRIPT )?ERROR:|ObjectDB instances leaked|resources still in use',log,re.M)
 assert 'PASS: live normal-process day/night driving and changing blue lights' in log
 assert data['renderer']==run['expected_renderer']
 assert data['driver']==('opengl3' if name=='gl' else 'vulkan')
 assert data['dlss_backend_compiled'] and not data['dlss_runtime_supported']
 assert data['time_scale']==1 and data['startup_cache']=='0'
 assert data['graphics_held'] and not data['adaptive_graphics']
 assert data['startup']['stable_focus_frames']>=12 and data['startup']['focused'] and not data['startup']['paused']
 assert len(data['captures'])==4 and len(list(folder.glob('phase-*.png')))==4
 phases=[]
 for index in range(4):
  cap=data['captures'][index];rows=[r for r in data['records'] if r['phase']==index]
  assert cap['phase']==index and cap['night']==(index in [1,2]) and cap['blue_lights']==(index in [1,3])
  assert cap['distance']>1 and Image.open(folder/cap['image']).size==(960,600)
  assert len(rows)>10 and [r['frame'] for r in rows]==list(range(len(rows)))
  assert all(r['focused'] and math.isfinite(r['frame_ms']) and r['frame_ms']>0 for r in rows)
  assert all(a['elapsed_ms']<b['elapsed_ms'] for a,b in zip(rows,rows[1:])) and rows[-1]['elapsed_ms']>=6000
  positions=[ast.literal_eval(r['position']) for r in rows]
  assert all(len(p)==3 and all(math.isfinite(x) for x in p) for p in positions)
  distance=math.dist(positions[0],positions[-1]);assert distance>1
  blink=len(set(r['light_phase'] for r in rows))
  if cap['blue_lights']:assert blink>10
  phases.append({'phase':index,'frames':len(rows),'recorded_endpoint_distance_m':distance,'reported_distance_m':cap['distance'],'blink_phase_samples':blink})
 report['cases'].append({'renderer':data['renderer'],'driver':data['driver'],'frames':len(data['records']),'phases':phases,'startup_focus_recovered':data['startup']['recovered_pause_before_capture']})
(root/'audit.json').write_text(json.dumps(report,indent=2)+'\n')
print('FULL_SDK_CITY_AUDIT_OK:',sum(r['frames'] for r in report['cases']),'frames; two actual renderers; eight live segments')
