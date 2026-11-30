// Native uploader: independent wire peer, mock UART/FreHD.
const fs=require('fs'),path=require('path');
const read=n=>Array.from(fs.readFileSync(path.join(__dirname,n)));
const map=n=>Object.fromEntries(fs.readFileSync(path.join(__dirname,n),'utf8').trim().split('\n').map(l=>{let [v,k]=l.split(' ');return[k,parseInt(v,16)]}));
const cmd=read('PICOFILE.CMD'),sym=map('PICOFILE.MAP');
function crc16(bytes){let c=65535;for(let b of bytes){c^=b<<8;for(let i=0;i<8;i++)c=((c<<1)^((c&32768)?0x1021:0))&65535;}return c;}
function peer(mid,opts={}){
 let phase='idle',payload=[],received=[],reply=[],length=0,blocks=0,polls=0,playing=false;
 function respond(b){if(!opts.noReply)reply.push(b);}
 function tx(b){
  if(phase==='idle'){if(b!==165)throw Error('bad hello '+b);phase='size';respond(6);return;}
  if(phase==='size'){payload.push(b);if(payload.length===6){let data=payload.slice(0,4);length=data.reduce((n,b,i)=>n+b*256**i,0);if(crc16(data)!==(payload[4]*256+payload[5]))throw Error('size crc');if(length!==mid.length)throw Error('size mismatch');payload=[];phase='block';respond(6);}return;}
  if(phase==='block'){if(b!==66)throw Error('block tag');payload=[];phase='data';return;}
  if(phase==='data'){payload.push(b);let n=Math.min(128,length-received.length);if(payload.length===n+2){let data=payload.slice(0,n);if(crc16(data)!==(payload[n]*256+payload[n+1]))throw Error('block crc');received.push(...data);blocks++;phase=received.length===length?'ready':'block';respond(opts.rejectBlock===blocks?22:6);}return;}
  if(phase==='ready'){if(b===85){respond(128+Math.floor(length*100/262144));return;}if(b!==80)throw Error('play command');if(JSON.stringify(received)!==JSON.stringify(mid))throw Error('original file changed');phase='play';playing=true;respond(16);return;}
  if(phase==='play'){if(b===24){phase='done';playing=false;respond(18);return;}if(b!==63)throw Error('poll command');if(++polls>=3){phase='done';playing=false;respond(17);}else respond(16);return;}
  throw Error('TX after done');
 }
 return {tx,reply,get blocks(){return blocks},get received(){return received},get polls(){return polls},get playing(){return playing}};
}
function runSuite(demos){
 let checks=0;
 for(let [name,mid] of demos)for(let mode of [13,70]){
  let p=peer(mid),r=cpu(mid,'6',-1,{keys:[50,0,mode,1],clear:[],nativePeer:p});
  assert(eq(p.received,mid)&&p.blocks===Math.ceil(mid.length/128)&&p.polls===3,'native upload '+name);
  assert(r.consoleText.includes('END OF MIDI FILE')&&r.consoleText.includes('PICO FILE BUFFER USED:')&&r.writes===0&&!r.opened&&r.sp===0xf000,'native EOF '+name);checks++;
 }
 let mid=demos[0][1],p=peer(mid,{rejectBlock:1}),r=cpu(mid,'6',-1,{keys:[50,0,13],clear:[],nativePeer:p});
 assert(p.blocks===1&&!p.playing&&r.consoleText.includes('PICO REJECTED')&&!r.opened,'CRC reject');checks++;
 p=peer(mid,{noReply:true});r=cpu(mid,'6',-1,{keys:[50,0,13],clear:[],nativePeer:p});
 assert(r.consoleText.includes('SERIAL TIMEOUT')&&!r.opened,'missing ACK');checks++;
 p=peer(mid);r=cpu(mid,'6',-1,{keys:[50,0,80,13,1],clear:[],ctsInvert:true,nativePeer:p});
 assert(eq(p.received,mid)&&r.consoleText.includes('CTS READY LOW'),'CTS polarity');checks++;
 p=peer(mid);r=cpu(mid,'6',-1,{keys:[50,0,13],clear:[],ctsStuck:true,nativePeer:p});
 assert(!r.output.length&&r.consoleText.includes('SERIAL TIMEOUT'),'CTS stuck');checks++;
 p=peer(mid);r=cpu(mid,'6',-1,{keys:[50,0,13,1],clear:[],ctsPauseAt:9,ctsPauseReads:10,nativePeer:p});
 assert(eq(p.received,mid)&&r.blockedReads===10,'CTS pause');checks++;
 // Exercise all byte values, exact block/sector boundaries and 32-bit length borrow.
 for(const len of [14,127,128,129,255,256,257,65537]){
  let mid=Array.from({length:len},(_,i)=>(i*73+19)&255);
  let p=peer(mid),r=cpu(mid,'6',-1,{keys:[50,0,70,1],clear:[],nativePeer:p});
  assert(eq(p.received,mid)&&p.blocks===Math.ceil(len/128)&&r.writes===0&&!r.opened,'boundary '+len);checks++;
 }
 for(const len of [0,13,262145]){
  let mid=Array(len).fill(0),p=peer(mid),r=cpu(mid,'6',-1,{keys:[50,0,13],clear:[],nativePeer:p});
  assert(!r.output.length&&!r.opened&&r.consoleText.includes(len<14?'FILE TOO SHORT':'FILE EXCEEDS'),'size check '+len);checks++;
 }
 // BREAK while CTS blocked in an upload must exit before sending more data.
 p=peer(mid);r=cpu(mid,'6',-1,{keys:[50,0,13],clear:[],ctsPauseAt:9,ctsPauseReads:30,ctsKeyAt:3,nativePeer:p});
 assert(r.output.length===9&&!r.opened&&r.consoleText.includes('STOPPED'),'BREAK while CTS blocked');checks++;
 return checks;
}
const source=fs.readFileSync(path.join(__dirname,'../Shared/test_gmidi.js'),'utf8');
let body=source.slice(source.indexOf('const assert='),source.indexOf('function testSuite'));
body=body.replace("if(p===0xea)return scenario?.uartFailOnClear","if(p===0xeb&&scenario?.nativePeer){assert(scenario.nativePeer.reply.length,'missing response');return scenario.nativePeer.reply.shift();}if(p===0xea&&scenario?.nativePeer)return 64+(scenario.nativePeer.reply.length?128:0);if(p===0xea)return scenario?.uartFailOnClear");
body=body.replace("if(sym.flow_wait)assert(ctsLast,'TX while CTS blocked');output.push(v);","if(sym.flow_wait||scenario?.nativePeer)assert(ctsLast,'TX while CTS blocked');if(scenario?.nativePeer)scenario.nativePeer.tx(v);output.push(v);");
body=body.replace("if(p===sym.flow_wait&&!scenario?.frozenCTS)","if(p===sym.poll_delay)m[0x4288]++;\n  if(p===sym.flow_wait&&!scenario?.frozenCTS)");
const {cpu,assert,eq}=new Function('cmd','sym',body+'\nreturn {cpu,assert,eq};')(cmd,sym);
const demos=['GM1FMT0','GM1FMT1','GM2FMT0','GM2FMT1'].map(n=>[n,read('../Shared/demos/'+n+'.MID')]);
console.log('PASS '+runSuite(demos)+' native uploader cases');
