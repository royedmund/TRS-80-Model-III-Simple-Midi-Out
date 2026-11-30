// Restricted Z80/FreHD mock. Compare burst expansion against maintained GMIDI.
const fs=require('fs'),path=require('path');
const read=n=>Array.from(fs.readFileSync(path.join(__dirname,n)));
const map=n=>Object.fromEntries(fs.readFileSync(path.join(__dirname,n),'utf8').trim().split('\n').map(l=>{let [v,k]=l.split(' ');return[k,parseInt(v,16)]}));
const cmd=read('PICOMIDI.CMD'),sym=map('PICOMIDI.MAP'),baseline=read('../Shared/GMIDI.CMD'),baseSym=map('../Shared/GMIDI.MAP');
const source=fs.readFileSync(path.join(__dirname,'../Shared/test_gmidi.js'),'utf8');
const {cpu,assert,eq}=new Function('cmd','sym',source.slice(source.indexOf('const assert='),source.indexOf('function testSuite'))+'\nreturn {cpu,assert,eq};')(cmd,sym);
function expand(wire,rate){
 assert(eq(wire.slice(0,3),[254,246,rate+64]),'Pico start');let out=[254,246,rate],runs=0;
 for(let i=3;i<wire.length;){
  let tag=wire[i++],n=wire[i++];
  if(tag===244){assert(n>=1&&n<=8,'run size');runs++;for(let j=0;j<n;j++)out.push(242,0);}
  else if(tag===241){out.push(tag,n,...wire.slice(i,i+5));i+=5;}
  else{assert((tag===242||tag===243)&&n<=127&&i+n<=wire.length,'frame');out.push(tag,n,...wire.slice(i,i+n));i+=n;}
 }
 return {out,runs};
}
function suite(demos){
 const result=[];
 for(const [name,mid] of demos)for(const mode of ['6','7','8','9'])for(const merge of mid[9]===1?[82,83]:[null]){
  let keys=[50,0,...(merge?[merge]:[]),Number(mode)+48,1],s={keys,clear:[]};
  const p=cpu(mid,mode,-1,s,baseline,baseSym),q=cpu(mid,mode,-1,s);
  const e=expand(q.output,Number(mode)%2?30:25);
  assert(eq(e.out,p.output)&&p.ticks===q.ticks,'expanded stream differs '+name+' '+mode+' '+merge);
  assert(q.consoleText.includes('End of MIDI file.')&&q.paths.length===2&&q.sp===0xf000&&!q.opened,'EOF '+name);
  const row=String.fromCharCode(...q.dashboards[0].slice(11*64,12*64));
  assert(row.includes(Number(mode)>=8?'PICO FAST':'PICO BURST'),'Pico mode display '+row);
  result.push({name,mode,merge,old:p.output.length,bytes:q.output.length,runs:e.runs,ticks:q.ticks,oldSteps:p.steps,steps:q.steps});
 }
 // Long silent rest, tempo change, nonzero deltas and 30Hz rate.
 const tr=[0,144,60,80,0x87,0x40,128,60,0,0,255,81,3,6,26,128,0x83,0,144,64,90,96,128,64,0,0,255,47,0];
 const long=[77,84,104,100,0,0,0,6,0,0,0,1,0,96,77,84,114,107,0,0,0,tr.length,...tr];
 for(let mode of ['6','7','8','9']){
  let a=cpu(long,mode,-1,null,baseline,baseSym),b=cpu(long,mode),e=expand(b.output,Number(mode)%2?30:25);
  assert(eq(e.out,a.output)&&e.runs>0&&b.output.length<a.output.length&&a.ticks===b.ticks,'long rest '+mode);
  result.push({name:'Long-rest fixture',mode,old:a.output.length,bytes:b.output.length,runs:e.runs,ticks:b.ticks,oldSteps:a.steps,steps:b.steps});
 }
 let clear=cpu(long,'6',-1,{keys:[50,0,13,51,0,13,1],clear:[6]});
 assert(clear.paths.length===3&&clear.closed===2&&clear.sp===0xf000&&clear.output.filter(b=>b===254).length===3,'CLEAR inside burst and default ENTER restart');
 assert(clear.dashboards.every(d=>String.fromCharCode(...d.slice(11*64,12*64)).includes('MODE 6')),'default mode 6');
 let stop=cpu(long,'8',6,{keys:[50,0,56],clear:[]});assert(stop.paths.length===1&&stop.closed===1&&stop.output.at(-1)===252,'BREAK inside burst');
 // Pause after some actual bytes, preserve packet order when receiver resumes.
 let paused=cpu(long,'6',-1,{keys:[50,0,54,1],clear:[],ctsPauseAt:8,ctsPauseReads:10});
 let plain=cpu(long,'6');
 assert(eq(paused.output,plain.output)&&paused.blockedReads===10&&paused.ctsReads>=paused.output.length,'CTS pause/resume');
 let blocked=cpu(long,'6',-1,{keys:[50,0,54],clear:[],ctsStuck:true});
 assert(blocked.output.length===0&&blocked.consoleText.includes('CTS/UART TIMEOUT')&&!blocked.opened&&blocked.sp===0xf000,'CTS timeout startup');
 let frozen=cpu(long,'6',-1,{keys:[50,0,54],clear:[],ctsStuck:true,frozenCTS:true});
 assert(frozen.output.length===0&&frozen.consoleText.includes('CTS/UART TIMEOUT')&&!frozen.opened,'frozen clock bounded wait');
 let inverse=cpu(long,'6',-1,{keys:[50,0,80,54,1],clear:[],ctsInvert:true});
 assert(eq(inverse.output,plain.output)&&inverse.consoleText.includes('CTS READY: E8 BIT 7 LOW'),'polarity option');
 let aborted=cpu(long,'6',-1,{keys:[50,0,54],clear:[],ctsPauseAt:8,ctsPauseReads:10,ctsKeyAt:3});
 assert(aborted.output.at(-1)===252&&!aborted.opened&&aborted.sp===0xf000,'BREAK during CTS wait');
 let cancelled=cpu(long,'6',-1,{keys:[50,0,54,1],clear:[],ctsPauseAt:8,ctsPauseReads:10,ctsKeyAt:3,ctsKey:2});
 assert(cancelled.output.at(-1)===254&&!cancelled.opened&&cancelled.sp===0xf000,'CLEAR during CTS wait');
 return result;
}
const demos=['GM1FMT0','GM1FMT1','GM2FMT0','GM2FMT1'].map(n=>[n,read('../Shared/demos/'+n+'.MID')]);
for(const r of suite(demos))console.log(JSON.stringify(r));
console.log('PASS 36 Pico checks (30 prior plus six flow-control cases)');
