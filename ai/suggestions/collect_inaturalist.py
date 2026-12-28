# iNaturalist observations in Jordan: user, day, position. Raw file stays outside the repository.
import json,time,urllib.request,sys
out=open('D:/jordanside-ai-data/raw/inat.jsonl','w');above=0;n=0;t=time.time()
while time.time()-t<900:
    u=f'https://api.inaturalist.org/v2/observations?place_id=7833&per_page=200&order=asc&order_by=id&id_above={above}&fields=(id:!t,observed_on:!t,location:!t,positional_accuracy:!t,obscured:!t,user:(id:!t))'
    for a in range(5):
        try:
            r=json.load(urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'TravelResearchScript/1.0'}),timeout=60));break
        except Exception as e: print(e,flush=True);time.sleep(5*(a+1))
    else: break
    if not r['results']: break
    if n==0: print('total',r['total_results'],flush=True)
    for o in r['results']:
        if o.get('observed_on') and o.get('location'): out.write(json.dumps([o['user']['id'],o['observed_on'],o['location'],o.get('positional_accuracy'),bool(o.get('obscured'))])+'\n')
        above=o['id'];n+=1
    time.sleep(1)
print('done',n,round(time.time()-t))
