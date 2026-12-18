"""Independent checks of the completed full-engine fallback verification artifacts."""
from pathlib import Path
import hashlib,json,re
from PIL import Image,ImageChops
root=Path(__file__).resolve().parent
build=json.loads((root.parent/'manifest.json').read_text())
status=json.loads((root/'status.json').read_text())
assert build['returncode']==0 and build['source_unchanged']
assert status['state']=='all commands exited zero; independent image/log audit pending'
assert [r['case'] for r in status['runs']]==['gl','vulkan','game-settings']
assert all(r['returncode']==0 for r in status['runs'])
binary=root.parent/'godot.linuxbsd.editor.x86_64'
assert hashlib.sha256(binary.read_bytes()).hexdigest()==build['binary_sha256']==status['binary_sha256']
assert hashlib.sha256((root/'executed-dlss-probe.gd.source').read_bytes()).hexdigest()==status['probe_sha256']
engine=Path(build['cwd'])
assert all(hashlib.sha256((engine/n).read_bytes()).hexdigest()==sha for n,sha in build['source_hashes'].items())
game=Path(__import__('os').environ['HARBORTOWN_GAME'])
settings=json.loads((root/'game-settings-source-before.json').read_text())
assert all(hashlib.sha256((game/n).read_bytes()).hexdigest()==sha for n,sha in settings['hashes'].items())
report={'accepted':True,'scope':'Linux full SDK/Vulkan link and non-RTX fallback only; no RTX execution or FPS claim','binary_sha256':build['binary_sha256'],'cases':[]}
for name,renderer in [('gl','gl_compatibility'),('vulkan','forward_plus')]:
 log=(root/(name+'.log')).read_text()
 assert not re.search(r'^(?:SCRIPT )?ERROR:|ObjectDB instances leaked|resources still in use',log,re.M)
 assert 'DLSS probe passed | compiled: true | runtime supported: false | renderer: '+renderer in log
 if name=='vulkan':
  assert 'NGX DLSS Vulkan loader resolved.' in log
  assert 'DLSS motion decode: odd 13x9 extent, static camera, camera reprojection and preserved input passed' in log
 controls=[]
 for index,size in enumerate([(640,480),(653,489),(640,480)]):
  images=[Image.open(root/name/(str(index)+'-'+label+'.png')).convert('RGB') for label in ['reference','dlss','restored']]
  assert all(image.size==size for image in images)
  assert all(ImageChops.difference(images[0],image).getbbox() is None for image in images[1:])
  red_pixels=sum(r>50 and r>g+20 and r>b+20 for r,g,b in images[0].getdata())
  assert red_pixels>1000,'Exact black or empty images must not pass'
  controls.append({'size':size,'candidate_exact':True,'restored_exact':True,'positive_red_pixels':red_pixels})
 assert len(list((root/name).glob('*.png')))==9
 report['cases'].append({'renderer':renderer,'images':9,'controls':controls})
log=(root/'game-settings.log').read_text()
assert not re.search(r'^(?:SCRIPT )?ERROR:',log,re.M)
assert 'DLSS settings: Vulkan restart, portable saved mode, hardware choice and fallback passed' in log
report['game_settings']=True
(root/'audit.json').write_text(json.dumps(report,indent=2)+'\n')
print('FULL_SDK_FALLBACK_AUDIT_OK: 18 positive images, 12 exact fallback/restoration pairs, Vulkan motion decoder and game settings')
