from pathlib import Path
import json
E=Path(__file__).resolve().parents[1]
i=json.loads((E/'Terrain/stats.json').read_text())
assert (i['calls'],i['voxels'],i['peakHeight'],i['landPercent'],i['columns'])==(1845,92641824,400,17,1827724)
def toLua(a):return '{\n '+',\n '.join('{'+','.join(map(json.dumps,row))+'}' for row in a)+'\n}'
s=(E/'Build/Strips.template').read_text().replace('__PAGES__',toLua([p[:4] for p in i['pages']])).replace('__PROBES__',toLua(i['probes'])).replace('__MATS__',','.join('Enum.Material.'+k for k in i['materials']))
(E/'Source/ServerStorage/HeelKawn/TerrainStrips.luau').write_text(s)
