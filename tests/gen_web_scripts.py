# Writes iOS/WebScripts.swift from third_party/jquery; "check": only compares.
import sys
R=sys.argv[1] if len(sys.argv)>1 and sys.argv[1]!='check' else '.'
HEAD='import Foundation\n\n/// jQuery 2.2.3 and its JSON plugin 2.5.1, unmodified (third_party/jquery, made by tests/gen_web_scripts.py). The handbook\'s pages for webview.show load both from the phone:\n/// "/js/jquery.min.js" and "/js/jquery.json.min.js".\nenum WebScripts {\n    static let files = ["/js/jquery.min.js": jquery, "/js/jquery.json.min.js": json]\n'
out=HEAD
for n,v in (('jquery.min.js','jquery'),('jquery.json.min.js','json')):
    t=open(R+'/third_party/jquery/'+n,encoding='utf8',newline='').read(); assert '\r' not in t and '"""' not in t and '\\##' not in t
    out+='    private static let %s = ##"""\n%s\n"""##\n'%(v,t)
out+='}\n'
p=R+'/iOS/WebScripts.swift'
if 'check' in sys.argv: sys.exit(0 if open(p,encoding='utf8',newline='').read()==out else 'iOS/WebScripts.swift is older than third_party/jquery: python3 -I tests/gen_web_scripts.py')
open(p,'w',encoding='utf8',newline='').write(out)
