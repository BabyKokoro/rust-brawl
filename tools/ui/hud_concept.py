from icons import I, K, S
def ico(n,s,x=0,y=0,extra=''): return f'<svg x="{x}" y="{y}" width="{s}" height="{s}" viewBox="0 0 100 100" {extra}>{I[n]}</svg>'
HEAD='''<!doctype html><meta charset=utf8><style>@font-face{font-family:C;src:url(chakra_petch_bold.woff2)}@font-face{font-family:M;src:url(chakra_petch_medium.woff2)}*{margin:0;box-sizing:border-box}body{width:1280px;font-family:C;color:#fff;background:#14103a}.f{position:relative;width:1280px;height:720px;overflow:hidden;background:url(bg.png)}svg text{font-family:C}.tag{position:absolute;left:0;top:0;background:#0d0a26;padding:8px 18px;font-size:24px}</style>'''
def img(n,x,y,s): return f'<image href="{n}.png" x="{x}" y="{y}" width="{s}" height="{s}"/>'
def T(x,y,t,s,c='#fff',a='start',f='C'): return f'<text x="{x}" y="{y}" font-size="{s}" fill="{c}" text-anchor="{a}" style="font-family:{f};paint-order:stroke" stroke="{K}" stroke-width="{max(3,s/7):.1f}" stroke-linejoin="round">{t}</text>'
def seg(x,y,w,h,n,part,c,skew=0,gap=3):
    o='';W=(w-gap*(n-1))/n
    for i in range(n):
        fill=min(1,max(0,part*n-i)); X=x+i*(W+gap); p=lambda q:f'M{X} {y+h}L{X+skew} {y}H{X+skew+W*q}L{X+W*q} {y+h}Z'
        o+=f'<path d="{p(1)}" fill="#1d1850"/>'+(f'<path d="{p(fill)}" fill="{c}"/>' if fill>0 else '')
    return o
import math
def arc(cx,cy,r,a0,a1,c,w,cap='butt'):
    p=lambda a:(cx+r*math.cos(math.radians(a)),cy+r*math.sin(math.radians(a))); (x0,y0),(x1,y1)=p(a0),p(a1)
    return f'<path d="M{x0:.1f} {y0:.1f}A{r} {r} 0 {int(abs(a1-a0)>180)} 1 {x1:.1f} {y1:.1f}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="{cap}"/>'
GREEN,CY,YE,PK,OR='#4be58c','#25d9ff','#ffc93a','#ff3f7d','#ff6a2e'
def bolt(x,y): return f'<circle cx="{x}" cy="{y}" r="5" fill="#8f9bd0" stroke="{K}" stroke-width="2.500"/>'
haz=lambda x,y,w,h,i:f'<defs><pattern id="hz{i}" width="22" height="22" patternUnits="userSpaceOnUse" patternTransform="skewX(-35)"><rect width="22" height="22" fill="{K}"/><rect width="11" height="22" fill="{YE}"/></pattern></defs><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="url(#hz{i})"/>'
top=T(24,40,'60 FPS',18,f='M')+T(1256,42,'TARGETS DESTROYED  2',20,a='end')+f'<g stroke="{CY}" stroke-width="3" fill="none"><circle cx="700" cy="262" r="13"/><path d="M700 240v12M700 272v12M678 262h12M710 262h12"/></g>'
# ---- A: steel plates
A=top+f'''<path d="M20 700V596L46 566H352L386 700Z" fill="{K}" opacity=".92"/><path d="M20 700V596L46 566H352L386 700Z" fill="none" stroke="#5a66b4" stroke-width="4"/>{haz(46,566,300,9,1)}
<clipPath id="p"><path d="M34 688V604L52 584H132L118 688Z"/></clipPath><path d="M34 688V604L52 584H132L118 688Z" fill="#6b3a9a"/><g clip-path="url(#p)"><image href="car.png" x="26" y="590" width="106" height="94" preserveAspectRatio="xMidYMid meet"/></g><path d="M34 688V604L52 584H132L118 688Z" fill="none" stroke="#a9ff3a" stroke-width="3"/>
{T(146,618,'HP',18,GREEN)}{T(340,622,'58',36,a='end')}{seg(140,628,204,20,6,58/75,GREEN,8)}{T(136,668,'TURBO',14,CY)}{seg(192,655,160,14,1,.72,CY,5)}{T(136,692,'96',20)}{T(166,692,'KM/H',13,'#a99ff0',f='M')}'''
A+=f'''<path d="M548 700L566 612H714L732 700Z" fill="{K}" opacity=".92" stroke="{YE}" stroke-width="4"/>{ico('sp_venom',78,601,608)}{T(568,694,'F',26,YE)}{T(712,694,'READY',15,YE,'end')}<path d="M560 604H720" stroke="{YE}" stroke-width="8"/>'''
A+=f'''<path d="M1260 700V596L1234 566H902L868 700Z" fill="{K}" opacity=".92"/><path d="M1260 700V596L1234 566H902L868 700Z" fill="none" stroke="#5a66b4" stroke-width="4"/>{haz(908,566,324,9,2)}
<path d="M1096 688L1114 586H1230L1246 604V688Z" fill="#3a1d3f" stroke="{OR}" stroke-width="4"/>{img('item_homing_missile',1112,588,96)}{T(1238,682,'x2',30,a='end')}{T(1118,604,'RMB',13,OR)}
{ico('gun_pulse',92,914,578)}{T(1084,606,'LMB',13,'#a99ff0','end')}{T(1084,640,'PULSE',18,a='end')}{T(1084,660,'BLASTER',18,a='end')}{T(890,690,'HEAT',13,'#a99ff0')}{seg(936,676,146,14,10,.35,YE,5)}'''
# ---- B: round gauges
cx,cy=138,584
B=top+f'''<circle cx="{cx}" cy="{cy}" r="118" fill="{K}" opacity=".9"/>{arc(cx,cy,106,135,405,'#1d1850',18)}{arc(cx,cy,106,135,135+270*58/75,GREEN,18)}'''
for i in range(1,6): a=135+45*i; B+=f'<path d="M{cx+95*math.cos(math.radians(a)):.1f} {cy+95*math.sin(math.radians(a)):.1f}L{cx+117*math.cos(math.radians(a)):.1f} {cy+117*math.sin(math.radians(a)):.1f}" stroke="{K}" stroke-width="4"/>'
B+=arc(cx,cy,86,135,405,'#1d1850',9)+arc(cx,cy,86,135,135+270*.72,CY,9)
for i in range(13): a=135+22.5*i; r=66 if i%2 else 60; B+=f'<path d="M{cx+r*math.cos(math.radians(a)):.1f} {cy+r*math.sin(math.radians(a)):.1f}L{cx+74*math.cos(math.radians(a)):.1f} {cy+74*math.sin(math.radians(a)):.1f}" stroke="#a99ff0" stroke-width="3"/>'
a=math.radians(135+270*96/180); B+=f'<path d="M{cx} {cy}L{cx+62*math.cos(a):.1f} {cy+62*math.sin(a):.1f}" stroke="{PK}" stroke-width="6" stroke-linecap="round"/><circle cx="{cx}" cy="{cy}" r="10" fill="{PK}"/>'+T(cx,cy+44,'96',32,a='middle')+T(cx,cy+60,'KM/H',12,'#a99ff0','middle','M')+T(cx,cy+103,'58',30,GREEN,'middle')+T(cx,cy+118,'HP',13,GREEN,'middle')
def btn(x,y,r,c,part,key,inner,ready=False): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{K}" opacity=".9"/>'+arc(x,y,r-7,-90,269.9,'#2a2368',9)+(arc(x,y,r-7,-90,-90+359.9*part,c,9))+inner+f'<rect x="{x-24}" y="{y+r-14}" width="48" height="24" rx="6" fill="{c}" stroke="{K}" stroke-width="3"/><text x="{x}" y="{y+r+4}" font-size="15" text-anchor="middle" fill="{K}">{key}</text>'
B+=btn(986,628,58,'#ffe07a',.65,'LMB',ico('gun_pulse',76,948,588))+btn(1118,628,58,YE,1,'F',ico('sp_venom',74,1081,590))+btn(1214,520,58,OR,1,'RMB',img('item_homing_missile',1172,474,84)+T(1262,560,'x2',28,a='end'))
# ---- C: one dashboard in the middle
C=top+f'''<path d="M300 712L330 622H520L546 594H734L760 622H950L980 712Z" fill="{K}" opacity=".93"/><path d="M300 712L330 622H520L546 594H734L760 622H950L980 712" fill="none" stroke="#5a66b4" stroke-width="4"/>
<path d="M586 706L574 654L594 604H686L706 654L694 706Z" fill="#2c1f5e" stroke="{YE}" stroke-width="5"/>{ico('sp_venom',88,596,608)}<rect x="622" y="690" width="36" height="24" rx="5" fill="{YE}" stroke="{K}" stroke-width="3"/><text x="640" y="708" font-size="17" text-anchor="middle" fill="{K}">F</text>
{T(338,656,'58',34)}{T(384,656,'HP',16,GREEN)}{T(560,656,'96',28,a='end')}{T(560,672,'KM/H',11,'#a99ff0','end','M')}{seg(326,666,186,18,6,58/75,GREEN,6)}{seg(320,690,240,12,1,.72,CY,4)}
{ico('gun_pulse',74,716,620)}<g>{seg(722,694,70,10,6,.35,YE,3)}</g>
<path d="M812 704L828 630H940L964 704Z" fill="#3a1d3f" stroke="{OR}" stroke-width="4"/>{img('item_homing_missile',834,622,84)}{T(950,698,'x2',26,a='end')}'''
for n,t,b in(('A','A   STEEL PLATES',A),('B','B   ROUND GAUGES',B),('C','C   ONE DASHBOARD',C)):
    open(f'hud{n}.html','w').write(HEAD+f'<div class=f><svg width=1280 height=720>{b}</svg></div>')
cells=[('EMBER','Machine Gun','gun_mg'),('IRONHORN','Scattergun','gun_scatter'),('STINGER','Pulse Blaster','gun_pulse'),('EMBER','Bullet Storm','sp_storm'),('IRONHORN','Stampede','sp_stampede'),('STINGER','Venom Sting','sp_venom')]
h='<div style="display:grid;grid-template-columns:repeat(6,1fr);gap:12px;padding:16px;width:1280px">'
for i,(c,t,n) in enumerate(cells): h+=f'<div style="background:#1d1850;border:3px solid {"#5a66b4" if i<3 else YE};padding:12px 8px;text-align:center"><svg width=150 height=150 viewBox="0 0 100 100">{I[n]}</svg><div style="font-size:21px;margin-top:6px">{t}</div><div style="font:16px M;color:#a99ff0">{c}</div></div>'
open('icons.html','w').write(HEAD+h+'</div>')
