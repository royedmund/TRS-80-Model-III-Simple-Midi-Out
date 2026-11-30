// Restricted Z80/FreHD software mock, not cycle-accurate hardware.
const fs=require('fs'),path=require('path');
const cmd=Array.from(fs.readFileSync(path.join(__dirname,'GMIDI.CMD'))),sym=Object.fromEntries(fs.readFileSync(path.join(__dirname,'GMIDI.MAP'),'utf8').trim().split('\n').map(l=>{let [v,k]=l.split(' ');return [k,parseInt(v,16)]}));
const assert=(v,m)=>{if(!v)throw Error(m)},eq=(x,y)=>x.length===y.length&&x.every((v,i)=>v===y[i]);
function cpu(mid,mode,stopAt=-1,scenario=null,program=cmd,labels=sym){
 const cmd=program,sym=labels;
 let m=new Uint8Array(65536),i=0;while(cmd[i]===1){let len=cmd[i+1]||256,addr=cmd[i+2]|cmd[i+3]<<8;m.set(cmd.slice(i+4,i+len+2),addr);i+=len+2}
 let pc=cmd[i+2]|cmd[i+3]<<8,sp=0xf000,r=new Uint8Array(8),z=false,c=false,keys=[49,0,mode.charCodeAt(0)],ki=0,output=[],timeline=[],consoleText="",pos=0,opened=false,port=0x20,size=0,st=0,resp=[],payload=[],status=0x58,dirDone=false,ticks=0,refreshes=0,closed=0;
 m[0x4288]=250;let high=scenario?.high??65535;m[0x4411]=high&255;m[0x4412]=high>>8;
 let baud=[],screen=[],dashboards=[],thresholdRounds=0,draws=0,events=0;let opens=[],paths=[],clearAt=0,clearHeld=0,breakInjected=false; if(scenario)keys=scenario.keys.slice();if(mid[9]===1&&!scenario)keys.splice(2,0,82);let sdFiles={},file=null,openMode=0,writes=0,seeks=0; if(scenario?.existing)sdFiles["/GMIDOUT.MID"]=scenario.existing.slice();
 const word=a=>m[a]|m[(a+1)&65535]<<8,wr=(a,v)=>{m[a]=v;m[(a+1)&65535]=v>>8},pair=i=>i===3?sp:r[i*2]*256+r[i*2+1],setpair=(i,v)=>{v&=65535;if(i===3)sp=v;else{r[2*i]=v>>8;r[2*i+1]=v}},get=i=>i===6?m[pair(2)]:r[i],set=(i,v)=>{if(i===6)m[pair(2)]=v;else r[i]=v},f=()=>{let a=m[pc];pc=(pc+1)&65535;return a},fw=()=>f()|f()<<8,push=v=>{sp=(sp-2)&65535;wr(sp,v)},pop=()=>{let v=word(sp);sp=(sp+2)&65535;return v},cond=i=>[!z,z,!c,c,false,false,false,false][i];
 function alu(i,v){let a=r[7],x;if(i===0){x=a+v;c=x>255}else if(i===2||i===7){x=a-v;c=x<0}else if(i===4){x=a&v;c=false}else if(i===5){x=a^v;c=false}else if(i===6){x=a|v;c=false}else throw Error("alu "+i);z=(x&255)===0;if(i!==7)r[7]=x}
 let ctsReads=0,blockedReads=0,ctsLast=true;
 function read(p){if(p===0xe8){
  ctsReads++;
  let blocked=!!(scenario?.ctsStuck||(scenario?.ctsPauseAt===output.length&&blockedReads<(scenario?.ctsPauseReads??0)));
  if(blocked){blockedReads++;if(scenario?.ctsKeyAt===blockedReads){m[0x3840]=scenario.ctsKey??4;if(scenario.ctsKey===2)clearHeld=3;}}
  ctsLast=!blocked;
  return (ctsLast!==!!scenario?.ctsInvert)?128:0;
 }if(p===0xea)return scenario?.uartFailOnClear&&clearAt>0&&m[sym.return_flag]?0:64;if(p===0xff)return port;if(p===0xcf)return status;if(p===0xc3)return resp.length&255;if(p===0xc2){assert(resp.length,"empty response");return resp.shift()}throw Error("read "+p)}
 function write(p,v){
 if(p===0xec){port=v;return}if(p===0xe9){baud.push(v);return}if([0xe8,0xea].includes(p))return;if(p===0xeb){if(sym.flow_wait)assert(ctsLast,'TX while CTS blocked');output.push(v);timeline.push(ticks);return}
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
  let p=pc;if(p===0x402d)return {steps,draws,events,ctsReads,blockedReads,output,timeline,ticks,refreshes,closed,port,consoleText,opened,opens,paths,sp,baud,screen,thresholdRounds,dashboards,sdFiles,writes,seeks,merged:sym.m_outbase&&word(sym.m_outbase)?Array.from(m.slice(word(sym.m_outbase),word(sym.m_out))):[]};
  if(p===sym.playback_prompt&&scenario?.convertOnly)return {merged:Array.from(m.slice(word(sym.m_outbase),word(sym.m_out))),sdFiles,writes,seeks,output,consoleText};
  if(p===0x002b){r[7]=ki<keys.length?keys[ki++]:(p===0x002b&&word(sp)===sym.sd_key+6?1:0);pc=pop();continue}if(p===0x0033){consoleText+=String.fromCharCode(r[7]);pc=pop();continue}
  if(p===sym.flow_wait&&!scenario?.frozenCTS)m[0x4288]++;
  if(p===sym.reset_wait&&!scenario?.frozenGuard)m[0x4288]++;
  if(p===sym.wait_loop){m[0x4288]++;ticks++;if(ticks===stopAt)m[0x3840]=4;if(scenario&&ticks===scenario.clear[clearAt]){m[0x3840]=scenario.both?6:2;clearAt++;clearHeld=3;}}
  if(scenario&&p===sym.wait_clear_release&&clearHeld>0){if(--clearHeld===0)m[0x3840]=0;}
  if(scenario&&scenario.breakDuringClose&&p===sym.close_for_browser&&!breakInjected){m[0x429f]=1;breakInjected=true;}
  if(p===sym.draw_part_value)draws++;if(p===sym.next_event)events++;if(p===sym.start_buffer)dashboards.push(Array.from(m.slice(0x3c00,0x4000)));if(p===sym.threshold_loop)thresholdRounds++;if(p===sym.render_parts){refreshes++;screen.push(Array.from(m.slice(0x3cc0,0x3ec0)));}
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

function testSuite(cmd,sym,assert,eq,cpu,decodeFrames){
const smf=(tracks,format)=>[77,84,104,100,0,0,0,6,0,format,0,tracks.length,0,96,...tracks.flatMap(t=>[77,84,114,107,t.length>>>24,t.length>>>16&255,t.length>>>8&255,t.length&255,...t])];
let t0=[0,176,0,121,0,176,32,0,0,192,48,0,144,60,85,96,128,60,0,0,255,47,0],t1=[0,185,0,120,0,185,32,0,0,201,0,0,153,38,90,96,137,38,0,0,255,47,0];
let mid0=smf([t0],0),mid1=smf([t0,t1],1),expected0=[176,0,121,32,0,192,48,144,60,85,128,60,0],expected1=[176,0,121,32,0,192,48,144,60,85,185,0,120,32,0,201,0,153,38,90,128,60,0,137,38,0];let checks=0;
for(let [kind,mid,merge] of [["F0",mid0,[]],["F1 RAM",mid1,[82]],["F1 SD",mid1,[83]]])for(let [sel,label,sub] of [[71,"GM1 INIT",1],[72,"GM2 INIT",3],[70,"FILE INIT",0]])for(let mode of ["2","3","4","5","6","7","8","9"]){let q=cpu(mid,mode,-1,{keys:[50,0,...merge,sel,Number(mode)+48],clear:[]});assert(q.consoleText.includes("End of MIDI file."),"EOF "+kind+" "+label+" "+mode+" "+q.consoleText.slice(-120));assert(q.output[0]===254,"startup recovery");let wire=q.output.slice(1),music=Number(mode)<4?wire.slice(0,-240):Number(mode)<6?wire.slice(1,-1).filter(x=>x!==248):decodeFrames(wire,["6","8"].includes(mode)?25:30).music;let expected=[...(sub?[240,126,127,9,sub,247]:[]),...(kind==="F0"?expected0:expected1)];assert(eq(music,expected),"wire "+kind+" "+label+" "+mode+" got "+music);assert(String.fromCharCode(...q.dashboards[0].slice(0,64)).includes(label),"dashboard "+label);
let modeRow=String.fromCharCode(...q.dashboards[0].slice(11*64,12*64));
let n=Number(mode),kindLabel=["RAW MIDI","NANO BUFFERED","FRAMED CLOCK","FAST CLOCK"][Math.floor((n-2)/2)];
assert(modeRow.includes("MODE "+mode+" "+kindLabel)&&modeRow.includes("RS-232 "+(n>=8?"19200":"9600"))&&modeRow.includes(n%2?"30HZ":"25HZ")&&modeRow.includes(n>=6?"CLOCK ON":"CLOCK OFF"),"mode text "+modeRow);assert(q.closed>=1&&!q.opened&&q.port===0x20&&q.paths.length===2&&q.sp===0xf000,"EOF browser and close");checks++}
for(let mode of ["2","4","6","8"]){let q=cpu(mid0,mode,-1,{keys:[50,0,71,Number(mode)+48,51,0,72,50],clear:[6]});let a=q.output.map((v,i)=>v===254?i:-1).filter(i=>i>=0);assert(a.length===3&&eq(q.output.slice(a[2]+1,a[2]+7),[240,126,127,9,3,247])&&q.consoleText.includes("End of MIDI file.")&&q.closed===2&&q.paths.length===3&&q.sp===0xf000,"CLEAR mode "+mode+" "+a);checks++}
let fail=cpu(mid0,"2",-1,{keys:[50,0,72,50,1],clear:[6],uartFailOnClear:true});assert(fail.consoleText.includes("UART not ready - returning to file list.")&&fail.paths.length===2&&fail.closed===1&&fail.sp===0xf000,"UART failure menu");checks++;
let frozen=cpu(mid0,"2",-1,{keys:[50,0,72,50,1],clear:[6],frozenGuard:true});assert(frozen.paths.length===2&&frozen.closed===1&&frozen.sp===0xf000,"frozen guard menu");checks++;
let dflt=cpu(mid0,"2");assert(eq(dflt.output.slice(0,expected0.length+1),[254,...expected0]),"file controlled default");checks++;
for(let mode of [50,52,54,57]){let q=cpu(mid0,String.fromCharCode(mode),-1,{keys:[49,0,49,0,mode,50,0,mode,1],clear:[]});assert(eq(q.opens,['/SUB/TEST.MID','/SUB/NEXT.MID'])&&eq(q.paths,['/','/SUB','/SUB','/SUB'])&&q.closed===2&&q.sp===0xf000,'two EOF songs in same directory '+mode);let starts=q.output.filter(x=>x===254).length;assert(starts===2,'EOF must not send CLEAR reset');checks++}
let stop=cpu(mid0,'9',6,{keys:[50,0,57],clear:[]});assert(stop.paths.length===1&&stop.closed===1&&stop.output.at(-1)===252,'BREAK exits without browser');checks++;

// First ENTER defaults to RAW/25Hz/file; second repeats selected GM2/clock settings.
let enter=cpu(mid0,'2',-1,{keys:[50,0,13,51,0,104,54,50,0,13,1],clear:[]});
assert(enter.closed===3&&enter.paths.length===4&&enter.sp===0xf000,'ENTER three songs');
assert(enter.dashboards.length===3,'ENTER dashboards');
const row=(q,n,i)=>String.fromCharCode(...q.dashboards[n].slice(i*64,i*64+64));
assert(row(enter,0,0).includes('FILE INIT')&&row(enter,0,11).includes('MODE 2'),'initial ENTER default');
assert(row(enter,1,0).includes('GM2 INIT')&&row(enter,2,0).includes('GM2 INIT')&&row(enter,2,11).includes('MODE 6'),'remember settings');
checks++;
let auto=cpu(mid1,'2',-1,{keys:[50,0,13,13,1],clear:[]});
assert(eq(auto.output.slice(1,-240),expected1)&&auto.writes===0&&auto.closed===1,'ENTER automatic RAM + play');checks++;
let sparse=smf([[0,192,42,0,144,60,100,96,128,60,0,96,255,47,0]],0);
let q=cpu(sparse,'6',-1,{keys:[50,0,54,1],clear:[]});
assert(q.refreshes>3&&q.draws<q.refreshes*48&&q.draws>0,'changed-only display');
assert(q.screen.some(x=>String.fromCharCode(...x).includes('01   042')),'program displayed');
assert(q.screen.some(x=>String.fromCharCode(...x).includes('100')),'peak displayed');checks++;
return checks;
}
console.log('PASS '+testSuite(cmd,sym,assert,eq,cpu,decodeFrames)+' cases');
function benchmark(demos,old=null,oldSymbols=null){
 const result=[];
 for(const [name,mid] of demos)for(const mode of ['2','6','8']){
  const q=cpu(mid,mode);
  assert(q.consoleText.includes('End of MIDI file.')&&q.paths.length===2&&q.closed===1,'demo EOF '+name);
  assert(q.draws<q.refreshes*48,'demo redraw reduction');
  if(old){
   const p=cpu(mid,mode,-1,null,old,oldSymbols);
   assert(eq(q.output,p.output)&&eq(q.timeline,p.timeline)&&q.ticks===p.ticks,'baseline wire/tick mismatch '+name+' '+mode);
   result.push({demo:name,mode,oldSteps:p.steps,newSteps:q.steps,oldDraws:p.draws,newDraws:q.draws,ticks:q.ticks,bytes:q.output.length});
  }else result.push({demo:name,mode,steps:q.steps,draws:q.draws,ticks:q.ticks,bytes:q.output.length});
 }
 return result;
}
const demoNames=['GM1FMT0','GM1FMT1','GM2FMT0','GM2FMT1'];
const demoInputs=demoNames.map(n=>[n,Array.from(fs.readFileSync(path.join(__dirname,'demos',n+'.MID')))]);
let baseline=null,baselineSymbols=null;
if(process.argv.length>2){
 assert(process.argv.length===4,'Usage: node test_gmidi.js [baseline.CMD baseline.MAP]');
 baseline=Array.from(fs.readFileSync(process.argv[2]));
 baselineSymbols=Object.fromEntries(fs.readFileSync(process.argv[3],'utf8').trim().split('\n').map(l=>{let [v,k]=l.split(' ');return [k,parseInt(v,16)]}));
}
for(const row of benchmark(demoInputs,baseline,baselineSymbols))console.log(JSON.stringify(row));
