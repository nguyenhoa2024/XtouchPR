import os, tempfile, secrets, base64, json, threading, unittest
from urllib.request import Request, urlopen
from urllib.error import HTTPError
from unittest.mock import patch
from wsgiref.simple_server import make_server

tmp = tempfile.TemporaryDirectory()
os.environ.update(MOC_DB=tmp.name+"/test.db",MOC_ADMIN=secrets.token_hex(16))
import server

class Test(unittest.TestCase):
    def test_flow(self):
        server.init()
        http = make_server("127.0.0.1",0,server.app)
        threading.Thread(target=http.serve_forever,daemon=True).start()
        self.addCleanup(http.server_close)
        self.addCleanup(http.shutdown)
        def post(path,auth=False,**body):
            headers = {}
            if auth:
                headers["Authorization"]="Basic "+base64.b64encode(("admin:"+server.ADMIN).encode()).decode()
                headers["X-Moc"]="1"
            with urlopen(Request("http://127.0.0.1:%s/"%http.server_port+path,json.dumps(body).encode(),headers),timeout=3) as r:
                return json.load(r)
        with self.assertRaises(HTTPError) as e:
            post("admin/list")
        self.assertEqual(e.exception.code,401)
        self.assertIn("error",post("admin/create",True,days=-1))
        key=post("admin/create",True,days=1)["key"]
        args=dict(key=key,device=secrets.token_hex(16))
        self.assertFalse(post("check",**args)["valid"])
        expiry=post("activate",**args)["expires"]
        self.assertTrue(post("check",**args)["valid"])
        self.assertFalse(post("activate",key=key,device="x"*32)["valid"])
        item=post("admin/list",True)["items"][0]
        self.assertTrue(item["bound"])
        with patch("server.time.time",return_value=expiry+10):
            self.assertFalse(post("check",**args)["valid"])
            post("admin/extend",True,id=item["id"],days=2)
            self.assertEqual(post("check",**args)["expires"],expiry+10+172800)
        post("admin/revoke",True,id=item["id"])
        self.assertFalse(post("activate",**args)["valid"])
        self.assertFalse(post("check",**args)["valid"])
