// Wallpaper 101: anarchism, surrealism and collage meet in one figure.
// The middle 1496 by 700 of it is also the picture at the top of the README.
import {page,gear,rays,hat,piece,cut,cutout,box,full,news,circ,pap,hand,dial,ticket,postmark,stave,ransom,Kk,Vv,Gg,Yy,Cc} from './wallpapers.mjs'
import {sky,D,air,floor,cloud,big,tint,g,line,edged,eye,ringA,umbrella,label,fish} from './more-wallpapers.mjs'
const art=n=>new URL(`../../Foldada/Collection/${n}`,import.meta.url).href
const wing=(f,c)=>`<g transform="scale(${f},1)">${pap('M0,10Q40,-120 190,-130Q170,-90 150,-76Q176,-74 186,-66Q150,-34 122,-28Q140,-22 146,-12Q80,34 0,40Z',c,{w:6})}</g>`
const flying=(n,x,y,k,r,c)=>g(x,y,k,`<g transform="translate(-100,-10)">${wing(-1,c)}</g><g transform="translate(100,-10)">${wing(1,c)}</g><image href="${art(n)}" x="-150" y="-150" width="300" height="300"/>`,r)
const link=(x,y,r)=>g(x,y,.62,edged('M-62,0a62,34 0 1 0 124,0a62,34 0 1 0 -124,0Z','#141210',22),r)
const scissors=(x,y,z,r,c)=>`<text transform="translate(${x},${y}) rotate(${r})" text-anchor="middle" font-family="Zapf Dingbats" font-size="${z}" fill="${c}" stroke="#f8f1df" stroke-width="${z*.05}" paint-order="stroke" stroke-linejoin="round" filter="url(#shadow)">✂</text>`
page('101 - Eyes Open','#8fb4b0',
air+cloud(560,230,.7)+cloud(1010,300,.62)+floor(640,'#efe0ba','#1b1a1c')+
// anarchism
piece([[-30,-30],[500,-30],[420,500],[470,1000],[-30,1000]],full('#c3261c')+rays(250,520,26,1200,['#c3261c','#d0372a']),{a:12,w:11})+
[[20,742],[96,752],[172,748],[248,756]].map(([x,y],i)=>link(x,y,i%2?20:-8)).join('')+
Array.from({length:10},(_,i)=>`<path d="M0,-34L-7,-78L7,-78Z" transform="translate(318,752) rotate(${i*36})" fill="${Yy}"/>`).join('')+
hand(150,640,190,-90,Cc)+
// collage
piece([[1010,-30],[1530,-30],[1530,1000],[1070,1000],[1100,480]],news(980,-40,600,1080,{z:13,cw:140}),{a:12,w:11})+
piece([[1230,-30],[1530,-30],[1530,300],[1290,350]],stave(1200,-40,360,420,5),{w:7})+
piece([[1290,560],[1530,500],[1530,1000],[1250,1000]],full(Gg),{w:9})+
piece([[1050,690],[1240,650],[1270,1000],[1040,1000]],full(Yy)+`<rect x="1000" y="600" width="300" height="400" fill="url(#dot)" opacity=".18"/>`,{w:8})+
// the figure: flag in one hand, scissors in the other, an eye for a head
line('M470,800L560,190','#f8f1df',26)+line('M470,800L560,190','#6b4423',15)+
pap('M556,196Q470,150 380,196T196,190L226,350Q320,390 400,346T534,356Z',full('#141210'),{w:9})+ringA(368,272,1.15,Cc)+
pap('M590,1000Q590,600 640,560Q748,500 856,560Q910,600 910,1000Z',full('#1b1a1c')+news(560,500,380,500,{z:11,cw:110}),{w:9})+
pap('M640,560Q748,500 856,560L790,560L748,700L706,560Z',full(Cc),{w:4})+pap('M748,566L700,540V592ZM748,566L796,540V592Z',big(Vv),{w:4})+
edged('M640,610Q560,640 512,560','#1b1a1c',50)+edged('M856,610Q960,640 1010,520','#1b1a1c',50)+
tint(circ(510,552,30),'#e8c39a')+tint(circ(1012,510,30),'#e8c39a')+scissors(1070,470,190,-52,Vv)+
pap(circ(748,420,142),big('#f3ead2'),{w:9})+eye(748,428,118,'#3f8f8a')+line('M690,518q58,34 116,0',Kk,9)+`<g filter="url(#shadow)">${hat(748,330,2.02,-6)}</g>`+
// surrealism
umbrella(944,268,.4,Vv,Cc,16)+
flying('Folders/Dreams.png',1210,330,.72,8,news(-300,-200,600,400,{z:11,cw:90}))+flying('Folders/Activism.png',250,480,.7,-8,big(Kk))+flying('Folders/Music.png',1390,560,.55,-6,big(Cc))+
dial(1400,250,58)+gear(1180,560,42,12,{h:5,a:`fill="${Kk}"`})+

ransom('FOLDADA',556,748,112,{s:3})+label('no masters',60,170,-4)+label('dream with your eyes open',566,140,-1.5)+label('cut here',1262,764,3)+postmark(1420,740,54,'1916')+
fish(660,78,.42,'#e2725b')+fish(800,54,.34,Yy)+fish(916,92,.3,Vv)+`<g filter="url(#shadow)">${hat(636,54,.42,-10)}</g>`,
D(sky('#5f9aa8','#c4d8c4','#efe0b4')),.3)
