// Original demonstration compositions. Node.js, no dependencies.
// Run node generate.js in Demos to reproduce the MIDI files.
const PPQ=96, B=384;
const ascii=s=>Array.from(s,c=>c.charCodeAt(0));
const be=(n,k)=>Array.from({length:k},(_,i)=>(n>>>((k-i-1)*8))&255);
function vlq(n){let a=[n&127];while(n>>=7)a.unshift((n&127)|128);return a;}
function track(name){let e=[],seq=0;const put=(t,...b)=>e.push({t,b,seq:seq++});
put(0,255,3,...vlq(name.length),...ascii(name));
return {e,put,pc:(t,c,p)=>put(t,192+c,p),cc:(t,c,k,v)=>put(t,176+c,k,v),bend:(t,c,v)=>put(t,224+c,v&127,v>>7),note:(t,c,n,d,v=80)=>{put(t,144+c,n,v);put(t+d,128+c,n,0)},end(t){put(t,255,47,0);let a=[],last=0;for(const x of e.sort((a,b)=>a.t-b.t||a.seq-b.seq)){a.push(...vlq(x.t-last),...x.b);last=x.t;}return [...ascii('MTrk'),...be(a.length,4),...a];}}}
function conductor(name,bpm){let t=track(name);t.put(0,255,81,3,...be(Math.round(60000000/bpm),3));t.put(0,255,88,4,4,2,24,8);return t}
function file(tracks,bars){return [...ascii('MThd'),0,0,0,6,0,tracks.length===1?0:1,...be(tracks.length,2),0,PPQ,...tracks.flatMap(t=>t.end(bars*B+192))]}
function setup(t,c,p,vol,pan,rev,chor){t.pc(0,c,p);for(const [k,v] of [[7,vol],[10,pan],[11,110],[91,rev],[93,chor]])t.cc(12,c,k,v)}
const chords=[[57,60,64,67],[53,57,60,64],[60,64,67,71],[55,59,62,69],[57,60,64,71],[50,53,57,60],[53,57,60,64],[55,59,62,65]];
const melody=[[76,79,81,79,76],[77,76,72,69,72],[76,79,83,81,79],[74,76,79,76,74],[81,84,83,79,76],[77,81,79,77,74],[72,76,77,81,79],[74,71,67,69,72]];
function sc55(jazz){const bpm=jazz?112:100, bars=32, t=conductor(jazz?'After Hours':'Blue Mountain Skyline',bpm),p=track('Keys'),bass=track('Bass'),pad=track('Strings'),lead=track('Lead'),dr=track('Drums');
setup(p,0,jazz?4:0,94,42,35,20);setup(bass,1,jazz?32:33,98,64,12,0);setup(pad,2,48,63,84,72,48);setup(lead,3,jazz?65:61,92,64,44,24);dr.cc(0,9,7,88);dr.cc(0,9,91,28);
for(let b=0;b<bars;b++){let x=b*B+48,i=b%8,ch=chords[i],root=ch[0]-24;
for(let j=0;j<4;j++){bass.note(x+j*96,1,jazz?[root,root+7,root+12,root+7][j]:root+(j%2)*12,76,88-j*3);
if(jazz){for(let n of ch)p.note(x+j*96+18,0,n,40,62+j*3)}else{p.note(x+j*96,0,ch[j],75,70+j*3)}}
if(b>=8)for(let n of ch.slice(0,3))pad.note(x,2,n,340,55);
if(b>=4){let m=melody[i];for(let j=0;j<5;j++)lead.note(x+[0,72,144,216,288][j],3,m[j],j===4?72:55,77+j*3);lead.cc(x+12,3,1, b%8>=4?42:8);}
for(let j=0;j<8;j++){dr.note(x+j*48,9,42,18,j%2?52:70);if(j%4===0)dr.note(x+j*48,9,36,24,95);if(j%4===2)dr.note(x+j*48,9,38,24,89)}
if(b%8===7)dr.note(x+312,9,49,45,85);
if(b===16){p.cc(x,0,93,75);pad.cc(x,2,91,100)}
if(b===24){p.cc(x,0,93,15);pad.cc(x,2,91,38)}
}return file([t,p,bass,pad,lead,dr],bars)}
function emt(voices,bpm,name){let t=conductor(name,bpm),p=track('EMT-10 channel 1');let bars=voices.length*4;
for(let b=0;b<bars;b++){let x=b*B+48,ch=chords[b%8],v=voices[Math.floor(b/4)];if(b%4===0){p.cc(x-36,0,64,0);p.pc(x-24,0,v)}
if(v>=6&&v<=8){for(let n of ch.slice(0,3))p.note(x,0,n,290,65+b%4*7);p.note(x+24,0,melody[b%8][0],250,78)}
else if(v>=9){for(let j=0;j<8;j++)p.note(x+j*48,0,ch[j%4]-12,32,75+(j%3)*10)}
else{if(v<=3)p.cc(x,0,64,127);for(let j=0;j<8;j++)p.note(x+j*48,0,ch[j%4]+(j>=4?12:0),32,58+j*6);if(v<=3)p.cc(x+350,0,64,0)}
}return file([t,p],bars)}
function gaia(native){let bars=32,t=conductor(native?'Neon Pulse':'Digital Horizon',118),a=track('Synth arpeggio'),bass=track('Synth bass'),pad=track('Atmosphere'),dr=track('Electronic drums');
if(!native){setup(a,1,81,92,45,45,40);setup(bass,2,38,100,64,12,0);setup(pad,3,89,75,82,80,50);dr.cc(0,9,7,90)}
for(let b=0;b<bars;b++){let x=b*B+48,ch=chords[b%8],c=native?0:1;
a.cc(x,c,1,(b%8)*12);if(native){a.cc(x,c,74,35+(b%8)*11);a.cc(x,c,71,35+(b%4)*12)}
for(let j=0;j<8;j++)a.note(x+j*48,c,ch[[0,2,1,3,0,3,2,1][j]]+12,36,70+(j%4)*8);
if(b%4===3){a.bend(x+300,c,10240);a.bend(x+360,c,8192)}
if(!native){for(let j=0;j<4;j++)bass.note(x+j*96,2,ch[0]-24+(j%2)*12,72,89);if(b>=8)for(let n of ch.slice(0,3))pad.note(x,3,n,340,62);for(let j=0;j<8;j++){dr.note(x+j*48,9,42,18,62);if(j%2===0)dr.note(x+j*48,9,36,22,90);if(j%4===2)dr.note(x+j*48,9,39,20,84)}}
}a.cc(bars*B, native?0:1,1,0);a.bend(bars*B,native?0:1,8192);if(native){a.cc(bars*B,0,74,64);a.cc(bars*B,0,71,64)}return file(native?[t,a]:[t,a,bass,pad,dr],bars)}
const demos={'SC55/SKYLINE.MID':sc55(false),'SC55/AFT-HOUR.MID':sc55(true),'EMT10/AWMTOUR.MID':emt([0,1,2,3,4,5,6,7,8,9,10,11],105,'AWM Voice Tour'),'EMT10/MOONLIT.MID':emt([0,6,8,2,6,8,0,0],76,'Moonlit Valley'),'GAIA/NEON.MID':gaia(true),'GAIA/HORIZON.MID':gaia(false)};
if(typeof module!=='undefined'){module.exports=demos;if(require.main===module){const fs=require('fs'),path=require('path');for(const [n,d] of Object.entries(demos)){let p=path.join(__dirname,n);fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,Buffer.from(d));console.log(n,d.length)}}}
