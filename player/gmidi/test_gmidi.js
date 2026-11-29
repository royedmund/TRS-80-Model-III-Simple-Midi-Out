// Restricted host Z80/FreHD simulation; no cycle/AVR/audio modeling.
const fs=require('fs'),path=require('path');
function verify(cmd,sym,demos,actual=null){
function assert(v,m){if(!v)throw Error(m)}
function eq(a,b){return a.length===b.length&&a.every((v,i)=>v===b[i])}
function cpu(mid,mode,stopAt=-1,scenario=null){
 let m=new Uint8Array(65536),i=0;while(cmd[i]===1){let len=cmd[i+1]||256,addr=cmd[i+2]|cmd[i+3]<<8;m.set(cmd.slice(i+4,i+len+2),addr);i+=len+2}
 let pc=cmd[i+2]|cmd[i+3]<<8,sp=0xf000,r=new Uint8Array(8),z=false,c=false,keys=[49,0,mode.charCodeAt(0)],ki=0,output=[],timeline=[],consoleText="",pos=0,opened=false,port=0x20,size=0,st=0,resp=[],payload=[],status=0x58,dirDone=false,ticks=0,refreshes=0,closed=0;
 m[0x4288]=250;let high=scenario?.high??65535;m[0x4411]=high&255;m[0x4412]=high>>8;
 let baud=[],screen=[],dashboards=[],thresholdRounds=0;let opens=[],paths=[],clearAt=0,clearHeld=0,breakInjected=false; if(scenario)keys=scenario.keys.slice();if(mid[9]===1&&!scenario)keys.splice(2,0,82);let sdFiles={},file=null,openMode=0,writes=0,seeks=0; if(scenario?.existing)sdFiles["/GMIDOUT.MID"]=scenario.existing.slice();
 const word=a=>m[a]|m[(a+1)&65535]<<8,wr=(a,v)=>{m[a]=v;m[(a+1)&65535]=v>>8},pair=i=>i===3?sp:r[i*2]*256+r[i*2+1],setpair=(i,v)=>{v&=65535;if(i===3)sp=v;else{r[2*i]=v>>8;r[2*i+1]=v}},get=i=>i===6?m[pair(2)]:r[i],set=(i,v)=>{if(i===6)m[pair(2)]=v;else r[i]=v},f=()=>{let a=m[pc];pc=(pc+1)&65535;return a},fw=()=>f()|f()<<8,push=v=>{sp=(sp-2)&65535;wr(sp,v)},pop=()=>{let v=word(sp);sp=(sp+2)&65535;return v},cond=i=>[!z,z,!c,c,false,false,false,false][i];
 function alu(i,v){let a=r[7],x;if(i===0){x=a+v;c=x>255}else if(i===2||i===7){x=a-v;c=x<0}else if(i===4){x=a&v;c=false}else if(i===5){x=a^v;c=false}else if(i===6){x=a|v;c=false}else throw Error("alu "+i);z=(x&255)===0;if(i!==7)r[7]=x}
 function read(p){if(p===0xea)return 64;if(p===0xff)return port;if(p===0xcf)return status;if(p===0xc3)return resp.length&255;if(p===0xc2){assert(resp.length,"empty response");return resp.shift()}throw Error("read "+p)}
 function write(p,v){
 if(p===0xec){port=v;return}if(p===0xe9){baud.push(v);return}if([0xe8,0xea].includes(p))return;if(p===0xeb){output.push(v);timeline.push(ticks);return}
 if(p===0xc3){size=v||256;return}
 if(p===0xc4){payload=[];resp=[];status=0x58;st=v;
  if(v===0)resp=[1,2,3,4,5,6];
  else if(v===3||v===8){}
  else if(v===9){let names=scenario?(paths.at(-1)==='/'?['SUB','TEST.MID','NEXT.MID']:['TEST.MID','NEXT.MID']):['TEST.MID'];if(Number(dirDone)>=names.length)status=0x50;else{let name=names[Number(dirDone)];dirDone=Number(dirDone)+1;resp=[mid.length&255,mid.length>>8&255,mid.length>>16&255,mid.length>>24,0,0,0,0,name==='SUB'?16:32,...Array.from(name.padEnd(13,'\0'),x=>x.charCodeAt(0))]}}
  else if(v===4){assert(opened&&openMode===1,"read unopened");resp=file.slice(pos,pos+size);pos+=resp.length;if(!resp.length)status=0x50}
  else if(v===5){assert(opened&&(openMode&2),"write unopened");size=256}
  else if(v===6){opened=false;closed++;status=0x50;file=null}
  else if(v===11){assert(opened,"seek unopened");size=4;resp=[pos&255,pos>>8&255,0,0]}
  else throw Error("FreHD cmd "+v);return}
 if(p===0xc2){payload.push(v);if(payload.length===size){
 if(st===3){let name=String.fromCharCode(...payload.slice(1,-1));assert(!opened,"double open");openMode=payload[0];if(openMode===6){if(sdFiles[name]||/\/(TEST|NEXT)\.MID$/.test(name)){status=0x51;return}sdFiles[name]=[]}
 if(sdFiles[name])file=sdFiles[name];else if(openMode===1&&/\/(TEST|NEXT)\.MID$/.test(name))file=mid;else{status=0x51;return}opens.push(name);opened=true;pos=0;resp=[file.length&255,file.length>>8&255,file.length>>16&255,file.length>>24]}
 else if(st===8){dirDone=0;paths.push(String.fromCharCode(...payload.slice(0,-1)));status=0x50}
 else if(st===11){pos=payload[0]+256*payload[1]+65536*payload[2]+16777216*payload[3];assert(pos<=file.length,"seek beyond EOF "+pos+" / "+file.length);seeks++}
 else if(st===5){writes++;if(scenario?.diskFull&&writes===scenario.diskFull){status=0x51;return}for(const b of payload)file[pos++]=b;}
 else throw Error("payload "+st)}return}throw Error("unexpected output port "+p)}
 for(let steps=0;steps<30000000;steps++){
  let p=pc;if(p===0x402d)return {output,timeline,ticks,refreshes,closed,port,consoleText,opened,opens,paths,sp,baud,screen,thresholdRounds,dashboards,sdFiles,writes,seeks,merged:sym.m_outbase&&word(sym.m_outbase)?Array.from(m.slice(word(sym.m_outbase),word(sym.m_out))):[]};
  if(p===sym.playback_prompt&&scenario?.convertOnly)return {merged:Array.from(m.slice(word(sym.m_outbase),word(sym.m_out))),sdFiles,writes,seeks,output,consoleText};
  if(p===0x002b){r[7]=keys[ki++]||0;pc=pop();continue}if(p===0x0033){consoleText+=String.fromCharCode(r[7]);pc=pop();continue}
  if(p===sym.reset_wait)m[0x4288]++;
  if(p===sym.wait_loop){m[0x4288]++;ticks++;if(ticks===stopAt)m[0x3840]=4;if(scenario&&ticks===scenario.clear[clearAt]){m[0x3840]=scenario.both?6:2;clearAt++;clearHeld=3;}}
  if(scenario&&p===sym.wait_clear_release&&clearHeld>0){if(--clearHeld===0)m[0x3840]=0;}
  if(scenario&&scenario.breakDuringClose&&p===sym.close_for_browser&&!breakInjected){m[0x429f]=1;breakInjected=true;}
  if(p===sym.start_buffer)dashboards.push(Array.from(m.slice(0x3c00,0x4000)));if(p===sym.threshold_loop)thresholdRounds++;if(p===sym.render_parts){refreshes++;screen.push(Array.from(m.slice(0x3cc0,0x3ec0)));}
  let op=f();
  if(op>=0x40&&op<=0x7f)set(op>>3&7,get(op&7));
  else if((op&0xc7)===6)set(op>>3&7,f());
  else if((op&0xcf)===1)setpair(op>>4&3,fw());
  else if((op&0xcf)===3||(op&0xcf)===11){let i=op>>4&3;setpair(i,pair(i)+((op&15)===3?1:-1))}
  else if((op&0xc7)===4||(op&0xc7)===5){let i=op>>3&7,v=(get(i)+((op&7)===4?1:-1))&255;set(i,v);z=v===0}
  else if((op&0xcf)===9){let x=pair(2)+pair(op>>4&3);setpair(2,x);c=x>65535}
  else if(op===0){}else if(op===0x1a)r[7]=m[pair(1)];else if(op===0x12)m[pair(1)]=r[7];else if(op===0x37)c=true;
  else if(op===0x3a)r[7]=m[fw()];else if(op===0x32)m[fw()]=r[7];else if(op===0x2a)setpair(2,word(fw()));else if(op===0x22)wr(fw(),pair(2));
  else if(op>=0x80&&op<=0xbf)alu(op>>3&7,get(op&7));else if([0xc6,0xd6,0xe6,0xee,0xf6,0xfe].includes(op))alu(op>>3&7,f());
  else if(op===0xed){let x=f(),i=x>>4&3;if(x===0xb2){let b=r[0]||256,h=pair(2);while(b--){m[h]=read(r[1]);h=(h+1)&65535}setpair(2,h);r[0]=0}else if((x&0xcf)===0x43)wr(fw(),pair(i));else if((x&0xcf)===0x4b)setpair(i,word(fw()));else if((x&0xcf)===0x42){let v=pair(2)-pair(i)-Number(c);c=v<0;z=(v&65535)===0;setpair(2,v)}else if((x&0xcf)===0x4a){let v=pair(2)+pair(i)+Number(c);c=v>65535;z=(v&65535)===0;setpair(2,v)}else throw Error("ED "+x)}
  else if(op===0xcb){let x=f(),i=x&7,mask=1<<(x>>3&7);if(x>=0x40&&x<=0x7f)z=!(get(i)&mask);else if(x>=0x80&&x<=0xbf)set(i,get(i)&~mask);else if(x>=0x38&&x<=0x3f){let v=get(i);c=!!(v&1);set(i,v>>1);z=(v>>1)===0}else throw Error("CB "+x)}
  else if(op===0xc3)pc=fw();else if((op&0xc7)===0xc2){let a=fw();if(cond(op>>3&7))pc=a}
  else if(op===0xcd){let a=fw();push(pc);pc=a}else if(op===0xc9)pc=pop();else if((op&0xc7)===0xc0){if(cond(op>>3&7))pc=pop()}
  else if((op&0xcf)===0xc5){let i=op>>4&3;push(i!==3?pair(i):r[7]<<8|(z?64:0)|Number(c))}
  else if((op&0xcf)===0xc1){let i=op>>4&3,v=pop();if(i===3){r[7]=v>>8;z=!!(v&64);c=!!(v&1)}else setpair(i,v)}
  else if(op===0x10){let d=f();r[0]--;if(r[0])pc=(pc+(d<128?d:d-256))&65535}
  else if(op===0xd3)write(f(),r[7]);else if(op===0xdb)r[7]=read(f());else throw Error("unsupported "+p.toString(16)+" "+op.toString(16));
 }throw Error("step limit "+pc.toString(16));
}
function reference(mid){let p=22,run=0,tx=0,out=[],msgs=0,sx=0,ch=new Set;function vlq(){let n=0,b;do{b=mid[p++];n=n*128+(b&127)}while(b&128);return n}
while(p<mid.length){vlq();let b=mid[p++];if(b===255){let k=mid[p++],l=vlq();p+=l;run=0;if(k===47)break}else if(b===240||b===247){let l=vlq(),a=mid.slice(p,p+l);p+=l;run=0;if(b===240&&l>=5&&l<=128&&a.at(-1)===247&&a.slice(0,-1).every(x=>x<128)&&((l===5&&a[0]===126&&a[2]===9&&[1,2,3].includes(a[3]))||(l===7&&a[0]===127&&a[1]===127&&a[2]===4&&[1,3].includes(a[3]))||(l>=10&&a[0]===65&&a[1]<32&&a[2]===66&&a[3]===18&&[64,65].includes(a[4])&&(a.slice(4,-1).reduce((a,b)=>a+b,0)&127)===0))){out.push(240,...a);tx=0;sx++}}
else{if(b&128)run=b;else p--;assert(run,"reference running");if(tx!==run){out.push(run);tx=run}let l=(run&224)===192?1:2;out.push(...mid.slice(p,p+l));p+=l;msgs++;ch.add(run&15)}}return {out,msgs,sx,channels:ch.size}}
let results=[],wires={};
for(let [name,mid] of demos){let ref=reference(mid);for(let mode of ["2","4","5"]){let q=cpu(mid,mode);assert(q.consoleText.includes("End of MIDI file."),"EOT "+name+" "+mode+" "+q.consoleText.slice(-100));assert(q.closed===1&&!q.opened&&q.port===0x20,"close");let music;if(mode==="2"){music=q.output.slice(0,-240);assert(q.output.length===ref.out.length+240,"raw cleanup length");assert(eq(q.output.slice(-3),[191,120,0]),"raw CC120")}else{assert(q.output[0]===(mode==="4"?253:249)&&q.output.at(-1)===250,"markers");music=q.output.slice(1,-1).filter(x=>x!==248);assert(q.output.filter(x=>x===248).length===q.ticks,"ticks");wires[name+"-"+mode]=q.output}
assert(eq(music,ref.out),"music mismatch "+name+" "+mode+" "+music.length+" "+ref.out.length);
results.push({name,mode,music:music.length,messages:ref.msgs,sysex:ref.sx,channels:ref.channels,ticks:q.ticks,refreshes:q.refreshes,wire:q.output.length});}
let q=cpu(mid,"4",10);assert(q.output.at(-1)===252&&q.closed===1&&q.consoleText.includes("Playback stopped."),"BREAK "+name)}
let clearResults=[];
if(sym.wait_clear_release!==undefined){
 let mid=demos[0][1],ref=reference(mid).out;
 // Select SUB, TEST, mode 4; CLEAR to same folder, NEXT, mode 5; CLEAR, TEST raw 2, natural end.
 let q=cpu(mid,"4",-1,{keys:[49,0,49,0,52,50,0,53,49,0,50],clear:[10,20]});
 assert(eq(q.opens,["/SUB/TEST.MID","/SUB/NEXT.MID","/SUB/TEST.MID"]),"reopen names "+q.opens);
 assert(eq(q.paths,["/","/SUB","/SUB","/SUB"]),"same directory "+q.paths);
 assert(q.closed===3&&!q.opened&&q.port===0x20&&q.sp===0xf000,"balanced cleanup");
 let ends=q.output.map((x,i)=>x===254?i:-1).filter(i=>i>=0);
 assert(ends.length===2&&q.output[0]===253&&q.output[ends[0]+1]===249,"buffered CLEAR markers");
 assert(eq(q.output.slice(ends[1]+1,-240),ref)&&eq(q.output.slice(-3),[191,120,0]),"raw restart exact music");
 clearResults.push("PASS repeated CLEAR in subdirectory, mode 4 -> 5 -> raw 2, full raw song exact, stack restored");
 // Raw CLEAR uses dedicated reset token, then next file starts in buffered mode.
 q=cpu(mid,"2",-1,{keys:[50,0,50,51,0,52],clear:[10]});
 assert(q.closed===2&&eq(q.opens,["/TEST.MID","/NEXT.MID"])&&q.port===0x20,"raw CLEAR opens "+q.opens);
 let at=q.output.indexOf(253);assert(at>0&&q.output[at-1]===254&&eq(q.output.slice(at+1,-1).filter(x=>x!==248),ref)&&q.output.at(-1)===250,"raw to buffered");
 clearResults.push("PASS raw CLEAR sends dedicated GM reset, next buffered file exact with new START and END");
 q=cpu(mid,"4",-1,{keys:[50,0,52,1],clear:[10]});
 assert(q.closed===1&&q.output.at(-1)===254&&q.port===0x20&&q.opens.length===1,"BREAK from browser");
 clearResults.push("PASS BREAK exits after CLEAR returns to browser");
 q=cpu(mid,"4",-1,{keys:[50,0,52],clear:[10],both:true});
 assert(q.closed===1&&q.output.at(-1)===252&&q.paths.length===1,"simultaneous BREAK wins");
 clearResults.push("PASS simultaneous CLEAR/BREAK exits");
 q=cpu(mid,"4",-1,{keys:[50,0,52],clear:[10],breakDuringClose:true});
 assert(q.closed===1&&q.output.at(-1)===254&&q.paths.length===1,"latched BREAK during close");
 clearResults.push("PASS latched BREAK during CLEAR cleanup exits");
}

// Independent GM contract: expected messages come from the fixture author,
// not the player's reference parser. Compare decoded output (running status
// compression is allowed) before the separately checked EOF cleanup.
function gmFixture(reset){
 let track=[],expected=[];
 function event(delta,bytes,wire=bytes){assert(delta<128,"fixture delta");track.push(delta,...bytes);expected.push(...wire)}
 if(reset)event(0,[240,5,126,127,9,1,247],[240,126,127,9,1,247]);
 for(let ch=0;ch<16;ch++){
  let cc=176+ch,pc=192+ch,n=144+ch;
  // GM capital bank, LSB, expressive controls, RPN, and GS effect sends.
  for(let [k,v] of [[0,0],[32,0],[7,100],[10,ch*8],[11,89],[1,42],[64,127],[101,0],[100,0],[6,2],[38,0],[91,36],[93,19]])event(0,[cc,k,v]);
  for(let program=0;program<128;program++){
   event(1,[pc,program]);
   // A running-status Program Change must not be swallowed or remapped.
   event(0,[(program+1)&127],[pc,(program+1)&127]);
   event(0,[pc,program]);
  }
  // Include channel 10's percussion pitches, high/low pitches and velocity.
  let pitch=ch===9?38:36+ch;
  event(12,[n,pitch,103]);
  event(0,[pitch+1,81],[n,pitch+1,81]);
  event(1,[160+ch,pitch,45]);
  event(1,[208+ch,31]);
  event(1,[224+ch,21,80]);
  event(12,[128+ch,pitch,23]);
  event(0,[n,pitch+1,0]);
  event(0,[cc,64,0]);
  // Nonzero GS-style variation bank must also pass through unchanged.
  event(1,[cc,0,8]);event(0,[cc,32,1]);event(0,[pc,63]);
 }
 track.push(0,255,47,0);
 let len=track.length;
 return {mid:[77,84,104,100,0,0,0,6,0,0,0,1,0,96,77,84,114,107,len>>>24,len>>>16&255,len>>>8&255,len&255,...track],expected};
}
function expandMusic(bytes){
 let out=[],run=0,i=0;
 while(i<bytes.length){
  let b=bytes[i++];
  if(b===240){out.push(b);run=0;let end=false;while(i<bytes.length){let v=bytes[i++];out.push(v);if(v===247){end=true;break}assert(v<128,"bad SysEx payload")}assert(end,"unterminated SysEx");continue}
  if(b&128){assert(b>=128&&b<240,"unexpected system/transport byte");run=b;b=bytes[i++]}else assert(run,"missing running status");
  assert(b<128,"bad data1");out.push(run,b);
  if((run&224)!==192){let d=bytes[i++];assert(d<128,"bad data2");out.push(d)}
 }
 return out;
}
let gmResults=[];
for(let reset of [false,true]){
 let f=gmFixture(reset);
 for(let mode of ["2","3","4","5"]){
  let q=cpu(f.mid,mode);
  assert(q.consoleText.includes("End of MIDI file.")&&q.closed===1&&!q.opened&&q.port===0x20,"GM EOF/close");
  let music;
  if(mode==="2"||mode==="3"){
   assert(eq(q.output.slice(-3),[191,120,0]),"GM raw cleanup");
   music=q.output.slice(0,-240);
  }else{
   assert(q.output[0]===(mode==="4"?253:249)&&q.output.at(-1)===250,"GM buffered start/end");
   music=q.output.slice(1,-1).filter(x=>x!==248);
  }
  assert(eq(expandMusic(music),f.expected),"GM semantic stream altered mode "+mode+" reset "+reset);
  gmResults.push("PASS GM "+(reset?"explicit GM On":"no reset injected")+" mode "+mode+": all 128 programs x 16 channels, bank MSB/LSB, controllers, notes, drums, pressure, pitch bend and running status unchanged");
 }
}


function decodeFrames(wire,rate){
 assert(eq(wire.slice(0,2),[246,rate]),"clock start");
 let i=2,music=[],groups=0,tempos=[],done=false;
 while(i<wire.length){
  const tag=wire[i++];
  if(tag===241){let v=0;for(let k=0;k<6;k++){let n=wire[i++];assert(n>=0&&n<16,"tempo nibble");v=v*16+n}tempos.push(v);continue}
  assert(tag===242||tag===243,"clock tag "+tag);
  const n=wire[i++];assert(n<=127&&i+n<=wire.length,"frame len");let p=wire.slice(i,i+n);assert(p.every(b=>b<241||b===247),"reserved payload");music.push(...p);i+=n;
  if(tag===243){assert(i===wire.length,"final frame");done=true;break}groups++;
 }
 assert(done,"missing final");return {music,groups,tempos};
}
let clockResults=[];
for(let [name,mid] of demos){
 for(let mode of ["6","7","8","9"]){
  let rate=["6","8"].includes(mode)?25:30,q=cpu(mid,mode),raw=cpu(mid,rate===25?"2":"3");
  let f=decodeFrames(q.output,rate);
  assert(q.closed===1&&q.consoleText.includes("End of MIDI file."),"clock EOF "+name);
  assert(eq(f.music,reference(mid).out),"clock stream "+name);
  assert(f.groups===raw.ticks&&q.ticks===raw.ticks,"tick preservation "+name);
  assert(eq(q.baud,[Number(mode)>=8?255:238]),"baud");
  assert(q.thresholdRounds===16,"bounded multiply");
  assert(q.screen.some(s=>Array.from({length:8},(_,j)=>String.fromCharCode(...s.slice(j*64,j*64+2))===String(j+1).padStart(2,"0")&&String.fromCharCode(...s.slice(j*64+32,j*64+34))===String(j+9).padStart(2,"0")).every(Boolean)),"dashboard all channels");
  clockResults.push(name+" mode "+mode+" PASS: "+f.music.length+" musical bytes; "+f.groups+" ticks; baud "+q.baud[0].toString(16)+"; 16 channels");
 }
}
for(let reset of [false,true])for(let mode of ["6","7","8","9"]){
 let f=gmFixture(reset),q=cpu(f.mid,mode),r=decodeFrames(q.output,["6","8"].includes(mode)?25:30);
 assert(eq(expandMusic(r.music),f.expected),"framed GM semantic stream");
 clockResults.push("GM fixture "+reset+" mode "+mode+" PASS all 128 x 16 programs, banks and controllers");
}
for(let mode of ["6","7","8","9"]){
 let q=cpu(demos[0][1],mode,10);assert(q.output.at(-1)===252&&q.closed===1&&q.consoleText.includes("Playback stopped."),"clock BREAK");
}
let q=cpu(demos[0][1],"8",-1,{keys:[50,0,56,51,0,52],clear:[10]});
assert(q.closed===2&&eq(q.baud,[255,238]),"CLEAR baud reset");let a=q.output.indexOf(254);assert(a>=0&&q.output[a+1]===253,"CLEAR legacy restart");
clockResults.push("PASS clock BREAK all four modes; CLEAR from 19200 to 9600 restores legacy sender");
// All lowercase and uppercase directory commands dispatch identically.
for(let key of [78,110,82,114,85,117]){
 let r=cpu(demos[0][1],"6",-1,{keys:[key,0,50,0,54],clear:[]});
 assert(r.closed===1&&r.consoleText.includes("End of MIDI file."),"menu key "+key);
}
for(let mode of ["2","3","4","5","6","7","8","9"]){
 let r=cpu(demos[0][1],mode,-1,{keys:[50,0,Number(mode)+48,1],clear:[10]});
 assert(r.output.at(-1)===254&&r.closed===1,"CLEAR reset "+mode);
}
clockResults.push("PASS N/n R/r U/u and CLEAR token in all eight modes");

function vlqEncode(v){let a=[v&127];while(v>>=7)a.unshift(128|(v&127));return a}
function track(events){let a=[];for(let [d,...b] of events)a.push(...vlqEncode(d),...b);return a}
function smf(tracks,format=1){return [77,84,104,100,0,0,0,6,0,format,0,tracks.length,0,96,...tracks.flatMap(a=>[77,84,114,107,a.length>>>24,a.length>>>16&255,a.length>>>8&255,a.length&255,...a])]}
let f1=smf([
 track([[0,255,81,3,7,161,32],[96,255,81,3,6,26,128],[192,255,47,0]]),
 track([[0,192,42],[0,144,60,100],[48,62,90],[48,128,60,0],[0,62,0],[96,255,47,0]]),
 track([[0,193,10],[24,145,65,80],[48,129,65,0],[48,145,67,70],[72,129,67,0],[96,255,47,0]])
]);
let expected=smf([track([[0,255,81,3,7,161,32],[0,192,42],[0,144,60,100],[0,193,10],[24,145,65,80],[24,144,62,90],[24,129,65,0],[24,255,81,3,6,26,128],[0,128,60,0],[0,128,62,0],[24,145,67,70],[72,255,127,0],[0,129,67,0],[96,255,127,0],[0,255,47,0]])],0);
let fmt=[];
for(let mode of ["2","3","4","5","6","7","8","9"]){
 let r=cpu(f1,mode),e=cpu(expected,mode);
 assert(eq(r.merged,expected),"F1 merged bytes mode "+mode+" "+r.consoleText+" got "+r.merged.join(",")+" expected "+expected.join(","));
 assert(eq(r.output,e.output)&&r.ticks===e.ticks,"F1 playback equivalence "+mode);
 fmt.push("PASS Format 1 exact conversion and playback mode "+mode);
}
let long=smf([track([[65535,144,60,100],[65535,128,60,0],[0,255,47,0]]),track([[16384,193,10],[32768,145,64,100],[16384,129,64,0],[65535,255,47,0]])]);
let rr=cpu(long,"2",-1,{keys:[50,0,82],clear:[],convertOnly:true});assert(rr.merged.length>22,"long delta conversion");
let expectLong=smf([track([[16384,193,10],[32768,145,64,100],[16383,144,60,100],[1,129,64,0],[65534,128,60,0],[0,255,127,0],[1,255,47,0]])],0);
assert(eq(rr.merged,expectLong),"32-bit absolute ticks / VLQ boundaries "+rr.merged.join(","));
fmt.push("PASS absolute ticks over 65535 and three-byte delta encoding");
rr=cpu(f1,"2",-1,{keys:[50,0,82,50],clear:[],high:sym.m_ram_start+40});assert(rr.output.length===0&&rr.consoleText.includes("too large"),"RAM cap");
fmt.push("PASS low-memory rejection before MIDI transmission");
let invalid=smf([track([[0,144,60,100]])]);rr=cpu(invalid,"2");assert(rr.output.length===0&&rr.consoleText.includes("Invalid"),"missing EOT");
fmt.push("PASS malformed track rejected before TX");
let rclear=cpu(f1,"6",-1,{keys:[50,0,82,54,51,0,82,54],clear:[2]});assert(rclear.closed===2&&rclear.output.includes(254)&&rclear.consoleText.match(/Format 0 ready/g)?.length===2,"CLEAR reconversion");
fmt.push("PASS CLEAR reconverts next selection and resets RAM reader");

let disk=cpu(f1,"6",-1,{keys:[50,0,115,54],clear:[]});
assert(eq(disk.sdFiles["/GMIDOUT.MID"],expected),"disk bytes "+JSON.stringify(disk.sdFiles)+" "+disk.consoleText);
let e=cpu(expected,"6");assert(eq(disk.output,e.output)&&disk.ticks===e.ticks,"disk playback");
fmt.push("PASS direct SD conversion + reopened Format 0 playback, lowercase S");
let auto=cpu(f1,"6",-1,{keys:[50,0,97,115,54],clear:[],high:sym.m_ram_start+40});
assert(eq(auto.sdFiles["/GMIDOUT.MID"],expected)&&eq(auto.output,e.output),"auto fallback");
fmt.push("PASS automatic low-RAM fallback, stack unwind, confirmed create-new");
let late=cpu(f1,"6",-1,{keys:[50,0,65,83,54],clear:[],high:sym.m_ram_start+100});
assert(eq(late.sdFiles["/GMIDOUT.MID"],expected)&&eq(late.output,e.output),"late output overflow fallback");
fmt.push("PASS automatic fallback after RAM output overflow");
let collision=cpu(f1,"6",-1,{keys:[50,0,83,54],clear:[],existing:[1,2,3]});
assert(eq(collision.sdFiles["/GMIDOUT.MID"],[1,2,3])&&collision.output.length===0,"collision overwrite");
fmt.push("PASS existing output collision refuses overwrite and no MIDI TX");
let full=cpu(f1,"6",-1,{keys:[50,0,83,54],clear:[],diskFull:1});
assert(full.output.length===0&&full.consoleText.includes("I/O error"),"disk full stops");
fmt.push("PASS write failure prevents playback");
let many=track(Array.from({length:500},(_,i)=>[i===0?0:1,144,60+i%12,i%2?0:80]).concat([[0,255,47,0]]));
let large=smf([many,track([[0,193,15],[10,145,72,70],[490,129,72,0],[0,255,47,0]])]);
let mr=cpu(large,"6",-1,{keys:[50,0,82,54],clear:[],convertOnly:true});
let ds=cpu(large,"6",-1,{keys:[50,0,83,54],clear:[],convertOnly:true,high:sym.m_ram_start+4});
assert(eq(ds.sdFiles["/GMIDOUT.MID"],mr.merged)&&ds.writes>1&&ds.seeks>10,"multi block disk "+ds.writes+" "+ds.seeks);
fmt.push("PASS multi-block SD writes and input seeks ("+ds.writes+" writes; "+ds.seeks+" seeks); matches RAM bytes");

// Dashboard rows captured before playback; verify exact selected source,
 // mode and timing, including format 0 after a previous format 1 session.
function dashRows(q){assert(q.dashboards?.length,"dashboard missing");return Array.from({length:16},(_,i)=>String.fromCharCode(...q.dashboards.at(-1).slice(i*64,(i+1)*64)))}
for(let mode of ["2","3","4","5","6","7","8","9"]){
 let r=dashRows(cpu(demos[0][1],mode));
 assert(r[1].includes("FILE: TEST.MID")&&r[1].includes("FORMAT: 0")&&r[1].includes("TRACKS: 01"),"format0 song details "+r[1]);
 assert(r[11].trim()===["MODE 2 RAW MIDI       RS-232 9600   25HZ  CLOCK OFF","MODE 3 RAW MIDI       RS-232 9600   30HZ  CLOCK OFF","MODE 4 NANO BUFFERED  RS-232 9600   25HZ  CLOCK OFF","MODE 5 NANO BUFFERED  RS-232 9600   30HZ  CLOCK OFF","MODE 6 FRAMED CLOCK   RS-232 9600   25HZ  CLOCK ON","MODE 7 FRAMED CLOCK   RS-232 9600   30HZ  CLOCK ON","MODE 8 FAST CLOCK     RS-232 19200  25HZ  CLOCK ON","MODE 9 FAST CLOCK     RS-232 19200  30HZ  CLOCK ON"][Number(mode)-2],"mode row "+mode+" "+r[11]);
 assert(r[12].trim()==="SOURCE: FREHD SD - NATIVE FORMAT 0","format0 source");
 let ppqn=demos[0][1][12]*256+demos[0][1][13];
 assert(r[13].includes("PPQN: "+String(ppqn).padStart(5,"0")),"PPQN "+r[13]);
 assert(r[14].includes("CLEAR: FILE LIST")&&r[14].includes("BREAK: EXIT"),"help row");
 assert(Array.from({length:8},(_,i)=>r[3+i].slice(0,2)===String(i+1).padStart(2,"0")&&r[3+i].slice(32,34)===String(i+9).padStart(2,"0")).every(Boolean),"16 channel rows");
}
let r=dashRows(cpu(f1,"6"));assert(r[1].includes("FORMAT: 1")&&r[1].includes("TRACKS: 03")&&r[12].trim()==="SOURCE: RAM - CONVERTED FORMAT 1 TO 0","RAM source");
r=dashRows(disk);assert(r[1].includes("FILE: TEST.MID")&&r[1].includes("FORMAT: 1")&&r[12].trim()==="SOURCE: FREHD /GMIDOUT.MID - CONVERTED FORMAT 1 TO 0","SD source");
fmt.push("PASS playback dashboard all 8 modes, Format 0, RAM and SD Format 1, original filename, track count, PPQN and 16 channels");

 // GM2 fixture: explicit independent expected bytes. No bank remapping,
 // no MIDI 2.0 UMP, no arbitrary SysEx or device-specific patch writes.
 const gm2events=[
 [0,240,5,126,127,9,3,247],
 [0,176,0,121],[0,176,32,1],[0,192,0],
 [0,185,0,120],[0,185,32,0],[0,201,8],
 [0,176,91,42],[0,176,93,20],[0,176,101,0],[0,176,100,1],[0,176,6,64],
 [12,144,60,90],[0,153,36,100],
 [24,240,7,127,127,4,1,0,100,247],
 [0,240,7,127,127,4,3,0,64,247],
 [24,128,60,0],[0,137,36,0],
 [0,240,5,126,127,9,2,247],
 [0,240,5,126,127,9,4,247], // reject invalid GM sub-ID
 [0,240,7,127,127,4,2,0,64,247], // reject undocumented master balance
 [0,240,7,127,16,4,1,0,100,247], // reject nonbroadcast master command
 [0,240,6,126,127,9,3,0,247], // reject malformed length
 [0,240,5,126,127,9,1,247],
 [0,255,47,0]];
 const gm2mid=smf([track(gm2events)],0);
 const gm2expected=[240,126,127,9,3,247,176,0,121,176,32,1,192,0,185,0,120,185,32,0,201,8,176,91,42,176,93,20,176,101,0,176,100,1,176,6,64,144,60,90,153,36,100,240,127,127,4,1,0,100,247,240,127,127,4,3,0,64,247,128,60,0,137,36,0,240,126,127,9,2,247,240,126,127,9,1,247];
 const gm2f1=smf([track([[0,255,81,3,7,161,32],[60,255,47,0]]),track(gm2events)]);
 for(let mode of ["2","3","4","5","6","7","8","9"]){
  const q=cpu(gm2mid,mode);
  let wire=Number(mode)<4?q.output.slice(0,-240):Number(mode)<6?q.output.slice(1,-1).filter(x=>x!==248):decodeFrames(q.output,["6","8"].includes(mode)?25:30).music;
  assert(eq(expandMusic(wire),gm2expected),"GM2 explicit expected wire mode "+mode);
  assert(q.consoleText.includes("End of MIDI file."),"GM2 EOF");
  const r=cpu(gm2f1,mode);
  let w=Number(mode)<4?r.output.slice(0,-240):Number(mode)<6?r.output.slice(1,-1).filter(x=>x!==248):decodeFrames(r.output,["6","8"].includes(mode)?25:30).music;
  assert(eq(expandMusic(w),gm2expected),"GM2 Format 1 RAM wire "+mode);
  const disk=cpu(gm2f1,mode,-1,{keys:[50,0,83,Number(mode)+48],clear:[]});
  assert(eq(disk.output,r.output)&&eq(disk.sdFiles["/GMIDOUT.MID"],r.merged),"GM2 Format 1 SD equivalence "+mode);
  fmt.push("PASS GM2 native Format 0 + Format 1 RAM/SD mode "+mode+"; exact bank/controller/reset/master messages and malformed SysEx filtering");
 }
let actualResult=null;
if(actual){
 assert(actual[9]===1,"Optional test file must be Format 1");
 const ar=cpu(actual,"6",-1,{keys:[50,0,82,54],clear:[],convertOnly:true});
 assert(ar.merged.length>22,"RAM conversion "+ar.consoleText);
 const as=cpu(actual,"6",-1,{keys:[50,0,83,54],clear:[],convertOnly:true,high:sym.m_ram_start+4});
 assert(eq(as.sdFiles["/GMIDOUT.MID"],ar.merged),"RAM/SD output mismatch");
 const playback=cpu(actual,"6",-1,{keys:[50,0,83,54],clear:[]});
 const baseline=cpu(ar.merged,"6");
 assert(eq(playback.output,baseline.output)&&playback.ticks===baseline.ticks,"Converted playback differs");
 const played=decodeFrames(playback.output,25);
 assert(eq(played.music,reference(ar.merged).out),"MIDI stream mismatch");
 // Independent SMF parser checks original event bytes and absolute timestamps.
 // Ignore per-track EOT and the converter's empty sequencer-specific fillers.
 function decodeTrackFile(buf){
  let p=14,events=[],tracks=buf[10]*256+buf[11];
  function vlq(){let v=0,b;do{b=buf[p++];v=v*128+(b&127)}while(b&128);return v}
  for(let t=0;t<tracks;t++){
   let n=buf.slice(p+4,p+8).reduce((v,b)=>v*256+b,0);p+=8;
   let end=p+n,time=0,run=0;
   while(p<end){
    time+=vlq();let b=buf[p++];
    if(b===255){let typ=buf[p++],n=vlq(),body=buf.slice(p,p+n);p+=n;run=0;if(typ===47||typ===127&&n===0)continue;events.push([time,t,[255,typ,...body]])}
    else if(b===240||b===247){let n=vlq();events.push([time,t,[b,...buf.slice(p,p+n)]]);p+=n;run=0}
    else{if(b&128)run=b;else p--;let n=(run&224)===192?1:2;events.push([time,t,[run,...buf.slice(p,p+n)]]);p+=n}
   }
   assert(p===end,"track boundary");
  }
  return events.sort((a,b)=>a[0]-b[0]||a[1]-b[1]).map(e=>[e[0],e[2]]);
 }
 const before=decodeTrackFile(actual),after=decodeTrackFile(ar.merged);
 assert(JSON.stringify(before)===JSON.stringify(after),"Original event/timestamp preservation");
 actualResult={input:actual.length,output:ar.merged.length,events:before.length,notes:before.filter(e=>(e[1][0]&240)===144&&e[1][2]>0).length,music:played.music.length,ticks:playback.ticks,writes:as.writes,seeks:as.seeks};
}
return {results,wires,clearResults,gmResults,clockResults,fmt,actualResult};
}
const dir=__dirname,cmd=Array.from(fs.readFileSync(path.join(dir,'GMIDI.CMD'))),sym=Object.fromEntries(fs.readFileSync(path.join(dir,'GMIDI.MAP'),'utf8').trim().split('\n').map(l=>{const [v,k]=l.split(' ');return [k,parseInt(v,16)]}));
const demos=['SC55DEMO','VELVET'].map(n=>[n,Array.from(fs.readFileSync(path.join(dir,'../sc55play',n+'.MID')))]);const q=verify(cmd,sym,demos,process.argv[2]?Array.from(fs.readFileSync(process.argv[2])):null);for(const r of q.results)console.log(JSON.stringify(r));for(const [name,wire] of Object.entries(q.wires))fs.writeFileSync(path.join(dir,name+'.wire'),Buffer.from(wire));console.log('PASS buffered BREAK and file closure');for(const s of q.clearResults)console.log(s);for(const s of q.gmResults)console.log(s);for(const s of q.clockResults)console.log(s);for(const s of q.fmt)console.log(s);if(q.actualResult)console.log('PASS optional Format 1 file: '+JSON.stringify(q.actualResult));
