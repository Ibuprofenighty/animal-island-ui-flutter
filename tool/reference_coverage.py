"""Fail closed when a reference route lacks an executable Gallery story or a story has no route."""
from pathlib import Path
import json,re,sys
root=Path(__file__).resolve().parents[1]
inventory=json.loads((root/'docs/reference-page-inventory.json').read_text(encoding='utf-8'))
expected=[i['id'] for g in inventory['groups'] for i in g['items']]+[i['id'] for i in inventory['linked_routes']]
registry=(root/'example/lib/pages/stories/registry.dart').read_text(encoding='utf-8')
implemented=set(re.findall(r"'([^']+)'\s*:\s*\(_\)",registry))
missing=[i for i in expected if i not in implemented]
unrouted=sorted(implemented-set(expected))
result={'component_count':len(json.loads((root/'library.json').read_text(encoding='utf-8'))['components']),'guide_count':1,'registered_stories':len(implemented),'missing_routes':missing,'unrouted_stories':unrouted,
 'visual_acceptance':'NOT_ACCEPTED','status':'INCOMPLETE' if missing or unrouted else 'READY_FOR_VISUAL_REVIEW'}
print(json.dumps(result,ensure_ascii=False,indent=2))
sys.exit(1 if missing or unrouted else 0)
