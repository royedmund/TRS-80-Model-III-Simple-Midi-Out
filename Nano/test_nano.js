// Compare Nano CTS-only player with original GMIDI framed protocol.
const fs=require('fs'),path=require('path');
const read=n=>Array.from(fs.readFileSync(path.join(__dirname,n)));
const map=n=>Object.fromEntries(fs.readFileSync(path.join(__dirname,n),'utf8').trim().split('\n').map(l=>{let [v,k]=l.split(' ');return[k,parseInt(v,16)]}));
const cmd=read('NANOMIDI.CMD'),sym=map('NANOMIDI.MAP'),baseline=read('../Shared/GMIDI.CMD'),baseSym=map('../Shared/GMIDI.MAP');
const source=fs.readFileSync(path.join(__dirname,'../Shared/test_gmidi.js'),'utf8');
const {cpu,assert,eq}=new Function('cmd','sym',source.slice(source.indexOf('const assert='),source.indexOf('function testSuite'))+'\nreturn {cpu,assert,eq};')(cmd,sym);
function suite(demos){
 let cases=0,stats=[];
 for(const [name,mid] of demos)for(const mode of ['6','7','8','9'])for(const merge of mid[9]===1?[82,83]:[null]){
  let keys=[50,0,...(merge?[merge]:[]),Number(mode)+48,1],s={keys,clear:[]};
  let a=cpu(mid,mode,-1,s,baseline,baseSym),b=cpu(mid,mode,-1,s);
  assert(eq(a.output,b.output)&&a.ticks===b.ticks,'wire/timing '+name+' '+mode+' '+merge);
  assert(b.ctsReads>=b.output.length&&b.sp===0xf000&&!b.opened&&b.consoleText.includes('End of MIDI file.'),'EOF '+name);
  stats.push({name,mode,merge,old:a.steps,new:b.steps});cases++;
 }
 const tr=[0,144,60,80,0x87,0x40,128,60,0,0,255,81,3,6,26,128,0x83,0,144,64,90,96,128,64,0,0,255,47,0];
 const mid=[77,84,104,100,0,0,0,6,0,0,0,1,0,96,77,84,114,107,0,0,0,tr.length,...tr];
 const plain=cpu(mid,'6');
 const run=s=>cpu(mid,'6',-1,{keys:[50,0,54,1],clear:[],...s});
 let r=run({ctsPauseAt:8,ctsPauseReads:10});assert(eq(r.output,plain.output)&&r.blockedReads===10,'CTS pause/resume');cases++;
 r=run({ctsStuck:true});assert(!r.output.length&&!r.opened&&r.consoleText.includes('CTS/UART TIMEOUT'),'CTS timeout');cases++;
 r=run({ctsStuck:true,frozenCTS:true});assert(!r.output.length&&!r.opened&&r.consoleText.includes('CTS/UART TIMEOUT'),'frozen clock');cases++;
 r=run({keys:[50,0,80,54,1],ctsInvert:true});assert(eq(r.output,plain.output)&&r.consoleText.includes('CTS READY LOW'),'polarity');cases++;
 r=run({ctsPauseAt:8,ctsPauseReads:10,ctsKeyAt:3});assert(r.output.at(-1)===252&&!r.opened&&r.sp===0xf000,'BREAK blocked');cases++;
 r=run({ctsPauseAt:8,ctsPauseReads:10,ctsKeyAt:3,ctsKey:2});assert(r.output.at(-1)===254&&!r.opened&&r.sp===0xf000,'CLEAR blocked');cases++;
 r=cpu(mid,'6',-1,{keys:[50,0,13,51,0,13,1],clear:[6]});assert(r.paths.length===3&&r.closed===2&&r.output.filter(b=>b===254).length===3,'CLEAR restart');cases++;
 return {cases,stats};
}
const demos=['GM1FMT0','GM1FMT1','GM2FMT0','GM2FMT1'].map(n=>[n,read('../Shared/demos/'+n+'.MID')]);
console.log(JSON.stringify(suite(demos)));
