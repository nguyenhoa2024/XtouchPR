from pathlib import Path
import plistlib, json
root = Path(__file__).resolve().parent
sample = root.parent / "Payload/XXTExplorer.app"
source = sample/"vi.lproj/XXTEBuiltInDefaults.plist"
items = {i['key']:i for i in plistlib.loads(source.read_bytes())['EXPLORER_USER_DEFAULTS']}
fields = items["XXTExplorerViewEntryListSortFieldKey"]
order = items["XXTExplorerViewEntryListSortOrderKey"]
assert len(fields['options']) == 5
config = dict(sort=int(fields["default"]), descending=bool(order["default"]),
              hideDots=items['XXTExplorerViewEntryListHideDotItemKey']['default'],
              hideExtension=items['XXTExplorerViewEntryHideCommonFileExtensionsEnabledKey']['default'],
              album=items['XXTExplorerAllowsImportFromAlbum']['default'])
output = "// Generated from vi.lproj/XXTEBuiltInDefaults.plist\nenum Sample {\n"
for key,value in dict(config,fields=fields['options'],orders=order['options']).items():
    output += f"    static let {key} = {json.dumps(value,ensure_ascii=False)}\n"
(root/'iOS/Sample.swift').write_text(output+'}\n')
