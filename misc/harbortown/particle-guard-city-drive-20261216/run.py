from pathlib import Path
import hashlib,json,os,shutil,subprocess,sys,time
out=Path(__file__).resolve().parent
game=Path(__import__('os').environ['HARBORTOWN_GAME'])
sys.path.insert(0,str(game/'tools'))
from run_godot_scenario import stop_owned_processes
engine=(Path.home() / '.cache/harbortown-particle-zero-delta-20261216/godot.linuxbsd.editor.x86_64')
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
assert sha(engine)=='24b6ab592a9a89a486c553c29900558968e7fedc2fdc2ecf8c94dcd2908cb9f9'
names=['tools/uniform_live_drive.gd','tools/run_godot_scenario.py','scripts/main.gd','scripts/graphics_quality.gd','scripts/graphics_dlss.gd',str(out/'run.py'),str(out/'audit.py')]
manifest={'owner_pid':os.getpid(),'state':'running','binary':str(engine),'binary_sha256':sha(engine),'sources':{n:sha(game/n) for n in names},'runs':[]}
for name in names:
 if not name.startswith('/'):(out/(name.replace('/','-')+'.source')).write_bytes((game/name).read_bytes())
def save():(out/'manifest.json').write_text(json.dumps(manifest,indent=2))
save()
env=os.environ.copy()
for key in list(env):
 if key.startswith('GODOT_NG_'):del env[key]
for key in ['LIGHT','OBJECT','COMPRESSION']:env['GODOT_NG_CACHE_'+key+'_UNIFORMS']='0'
env['GODOT_NG_GEOMETRY_PROXY_MARGIN']='0'
for name,method,driver in [('gl','gl_compatibility','opengl3'),('vulkan','forward_plus','vulkan')]:
 assert all(sha(game/n)==v for n,v in manifest['sources'].items()) and sha(engine)==manifest['binary_sha256']
 folder=out/name;folder.mkdir(exist_ok=False)
 command=[sys.executable,'tools/run_godot_scenario.py','--timeout','360','--',str(engine),'--path','.', '--rendering-method',method,'--rendering-driver',driver,'--audio-driver','Dummy','--script','res://tools/uniform_live_drive.gd','--','--baseline','--no-adaptive-graphics','--output-dir='+str(folder)]
 row={'case':name,'expected_renderer':method,'command':command,'start_unix':time.time()};manifest['runs'].append(row)
 with (out/(name+'.log')).open('w') as log:
  child=subprocess.Popen(command,cwd=game,env=env,stdout=log,stderr=subprocess.STDOUT,start_new_session=True);row['pid']=child.pid;save()
  try:row['returncode']=child.wait()
  finally:
   if child.poll() is None:stop_owned_processes(child)
 row['end_unix']=time.time();save()
 print(name,'terminal',row['returncode'],flush=True)
 if row['returncode']!=0:
  manifest['state']='rejected';save();raise SystemExit(1)
manifest['source_unchanged']=all(sha(game/n)==v for n,v in manifest['sources'].items());manifest['binary_unchanged']=sha(engine)==manifest['binary_sha256'];manifest['state']='commands exited zero; artifact audit pending';save()
result=subprocess.run([sys.executable,str(out/'audit.py')],cwd=game)
manifest['audit_returncode']=result.returncode;manifest['state']='verified' if result.returncode==0 else 'audit rejected';save()
raise SystemExit(result.returncode)
