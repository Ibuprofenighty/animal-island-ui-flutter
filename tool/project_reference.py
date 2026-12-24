from pathlib import Path
import re,json,subprocess,sys
root=Path(__file__).resolve().parents[1];ref=root/'scratch/reference-react'
s=(ref/'demo/App.tsx').read_text(encoding='utf-8')
menu=s[s.index('const MENU_ITEMS:'):s.index('// Shared styles')]
chart_source=(ref/'demo/chartPages.ts').read_text(encoding='utf-8')
charts=[dict(type=c[1],label=c[2],englishLabel=c[3],desc=c[4]) for c in re.finditer(r"\{\s*type: '([^']+)',\s*label: '([^']+)',\s*englishLabel: '([^']+)',\s*desc: '([^']+)',?\s*\}",chart_source)]
if len(charts)!=chart_source.count("englishLabel: '"):sys.exit('An entry of demo/chartPages.ts was not read')
groups=[]
for m in re.finditer(r"label: '── (.*?) ──',\s*children: \[([\s\S]*?)\]",menu):
 items=[]
 for item in re.finditer(r"key: '([^']+)', label: '([^']+)'(, isNew: true)?",m[2]):
  items.append(dict(id=item[1],label=item[2],isNew=bool(item[3])))
 if '...' in m[2]:sys.exit('A generated menu entry is not projected: '+m[1])
 groups.append(dict(label=m[1],items=items))
# Routes without a menu entry: `#/chart-<type>` opens the charts page at that type
# (CHART_DEMO_PAGES in demo/components/Chart/index.tsx).
linked=[dict(id='chart-'+c['type'],label=c['englishLabel']+' '+c['label'],isNew=False) for c in charts]
info=(ref/'demo/pageInfo.ts').read_text(encoding='utf-8')
pages={}
for m in re.finditer(r"(?:'([^']+)'|(\w+)):\s*\{\s*title: '([^']*)',\s*desc: '([^']*)'",info):
 pages[m[1]or m[2]]=dict(title=m[3],description=m[4])
for c in charts:pages['chart-'+c['type']]=dict(title=c['label'],description=c['desc'])
# Flutter adaptation of technical page text; the reference wording stays in the inventory.
ADAPTED={'skill':'项目配套的 animal-island-ui-flutter 技能 — 可安装到 AI 编码代理（Claude Code / Codex / Cursor），按参考 Gallery 消费和扩展 Flutter 组件'}
out=['// Reference navigation data; MIT notice in assets/licenses/reference-gallery.txt.','class GalleryEntry { const GalleryEntry(this.id,this.label,this.title,this.description,{this.isNew=false}); final String id,label,title,description; final bool isNew; }','const galleryGroups = <String,List<GalleryEntry>>{']
def entry(i):
 d=ADAPTED.get(i['id'],pages.get(i['id'],{}).get('description',''))
 return 'GalleryEntry('+','.join(json.dumps(v,ensure_ascii=False) for v in [i['id'],i['label'],pages.get(i['id'],{}).get('title',i['label']),d])+',isNew:'+str(i['isNew']).lower()+'),'
for g in groups:
 out.append(json.dumps(g['label'],ensure_ascii=False)+': [')
 out+=[entry(i) for i in g['items']]
 out.append('],')
out.append('};')
out+=['/// Pages reached by a link only: each opens the charts page at one type.','const galleryLinkedPages = <GalleryEntry>[']+[entry(i) for i in linked]+['];']
(root/'example/lib/shared/catalog.dart').write_bytes(('\n'.join(out)+'\n').encode())
inventory=dict(reference_commit=subprocess.check_output(['git','-C',str(ref),'rev-parse','HEAD'],text=True).strip(),groups=groups,linked_routes=linked,pages=pages)
(root/'docs/reference-page-inventory.json').write_bytes((json.dumps(inventory,ensure_ascii=False,indent=2)+'\n').encode())
print('Registered',sum(len(g['items']) for g in groups),'menu routes and',len(linked),'linked routes')
