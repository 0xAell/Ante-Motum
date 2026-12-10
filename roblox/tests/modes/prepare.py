import json,shutil
from pathlib import Path
fixtures=Path(__file__).resolve().parent
src=fixtures.parents[1]
w=Path.cwd()
server=w/'server'
shutil.copytree(src/'game/server',server,dirs_exist_ok=True)
(server/'Fight.luau').replace(server/'ProductionFight.luau')
(server/'Fight.luau').write_text('local production=require(script.Parent.ProductionFight)\nlocal fixture={}\nfunction fixture.new(...) fixture.current=production.new(...) return fixture.current end\nreturn fixture\n')
config=json.loads((src/'default.project.json').read_text())
def paths(node):
 if '$path' in node: node['$path']=str(src/node['$path'])
 for child in node.values():
  if isinstance(child,dict):paths(child)
paths(config)
tree=config['tree']
tree['ServerScriptService']['Game']={'$path':str(server)}
tree['ServerScriptService']['ObserveModes']={'$path':str(fixtures/'ObserveModes.server.luau')}
tree['ReplicatedStorage']['QA']={'$className':'RemoteEvent'}
tree['StarterPlayer']['StarterPlayerScripts']['ModeDriver']={'$path':str(fixtures/'ModeDriver.client.luau')}
(w/'modes.project.json').write_text(json.dumps(config))
