import duckdb,time,json,os,urllib.request
from concurrent.futures import ThreadPoolExecutor
class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,*a): return None
op=urllib.request.build_opener(NoRedirect)
os.makedirs('raw/fl',exist_ok=True)
f=sorted([x['rfilename'] for x in json.load(open('fg.json'))['siblings'] if x['rfilename'].endswith('parquet') and x['size']>1e5])
f=[x for x in f if not os.path.exists('raw/fl/'+x+'.json')]
c=duckdb.connect();c.sql("SET extension_directory='D:/jordanside-ai-data/ext'");c.sql("LOAD httpfs");c.sql("SET threads=2")
t=time.time()
def link(n):
    try: op.open(urllib.request.Request('https://huggingface.co/datasets/do-me/Flickr-Geo/resolve/main/'+n,headers={'User-Agent':'TravelResearchScript/1.0'}),timeout=30)
    except urllib.error.HTTPError as e:
        if e.code==302: return e.headers['Location'].replace('*','%2A')
        raise
def one(n):
    k=c.cursor()
    for a in range(6):
        try:
            r=k.sql(f"select owner,datetaken,latitude,longitude,accuracy from read_parquet('{link(n)}') where try_cast(latitude as double) between 29.1 and 33.4 and try_cast(longitude as double) between 34.9 and 39.4").fetchall()
            json.dump(r,open('raw/fl/'+n+'.json','w'));return len(r)
        except Exception as e:
            err=str(e)[:160];time.sleep(6*(a+1))
    print(n,err.encode('ascii','replace'),flush=True);return 0
n=0
with ThreadPoolExecutor(12) as p:
    for i,r in enumerate(p.map(one,f)):
        n+=r
        if i%250==0:print(i,'of',len(f),n,round(time.time()-t),flush=True)
print('done',n,round(time.time()-t))
