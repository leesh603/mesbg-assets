import sys,time,asyncio
from playwright.async_api import async_playwright
# web.py query out steps...   step: wait:sec | tap:x,y | shot:name
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist'])
        W,H,D=[float(x) for x in sys.argv[2].split('x')]
        c=await b.new_context(viewport={'width':int(W),'height':int(H)},device_scale_factor=D,is_mobile=W<600,has_touch=W<600); pg=await c.new_page()
        n=[0]
        def lg(*a):
            n[0]+=1
            if n[0]<14: print(*a)
        pg.on('console',lambda m:lg('LOG',m.text[:300]) if m.type in('error','warning') or 'rror' in m.text else None); pg.on('pageerror',lambda e:print('PAGEERR',e))
        t=time.time(); await pg.goto('http://localhost:8777/index.html'+sys.argv[1])
        try: await pg.wait_for_selector('#load',state='detached',timeout=90000); print('loaded',round(time.time()-t,1))
        except Exception as e: print('no load'); 
        for s in sys.argv[3:]:
            k,_,v=s.partition(':')
            if k=='wait': await pg.wait_for_timeout(float(v)*1000)
            if k=='tap': x,y=map(float,v.split(',')); await (pg.touchscreen.tap(x,y) if W<600 else pg.mouse.click(x,y)); await pg.wait_for_timeout(300)
            if k=='shot': await pg.screenshot(path=f'/home/claude/lwb2/shots/{v}.png',timeout=90000); print('shot',v,round(time.time()-t,1))
            if k=='fps': print('fps',await pg.evaluate("()=>new Promise(r=>{let n=0,t=performance.now();const f=()=>{n++;performance.now()-t<4000?requestAnimationFrame(f):r(n/4)};f()})"))
        await b.close()
asyncio.run(main())
