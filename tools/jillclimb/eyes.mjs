// Independent timing oracle. Only amplitudes and tick counts cross the VM boundary.
import assert from 'node:assert/strict'
import {execFileSync} from 'node:child_process'
import {join} from 'node:path'
import {replay} from './engine.mjs'

const command = process.env.LUAU_BIN_DIR ? join(process.env.LUAU_BIN_DIR,process.platform==='win32'?'luau.exe':'luau') : 'luau'
const data = execFileSync(command,['tools/jillclimb/eyes.luau'],{
  cwd:new URL('../../',import.meta.url),timeout:15000,encoding:'utf8',
  env:{PATH:process.env.PATH,...(process.platform==='win32'?{SystemRoot:process.env.SystemRoot}:{})}
}).trim().split(/\r?\n/).map(line=>{
  const [role,ms,wave,stamp,...poses]=line.split(' ')
  assert.match(role,/^[a-z]+$/)
  assert.match(wave,/^[A-P]+$/)
  assert.equal(poses.length,60)
  return {input:[role,+ms,wave],onset:+stamp,poses:poses.map(Number)}
})
assert.ok(data.length>50)

function sample(input,copy) {
  const [role,d,wave]=input
  let onset=-1
  for(let i=0;i<wave.length;i++) if (wave.charCodeAt(i)>=71) {onset=40*i;break}
  const result=[onset]
  function gate(t,from,to){
    const a=Math.min(1,Math.max(0,(t-from)/(to-from)))
    return (3-2*a)*a*a
  }
  const side=copy?-1:1
  for (const ms of [-1,0,onset-32,onset+70,onset+170,onset+302,onset+530,d-21,d,d+1]) {
    let x=0,y=0,n=0
    if(onset>=0 && ms>=0 && ms<d) {
      const release=gate(ms,d,d-170)
      if(role===(copy?'copy':'clerk')){
        const v=gate(ms,onset-62,onset+28)*gate(ms,onset+660,onset+350)*release
        x=side*12000*v;y=-4000*v
      }else{
        const a=ms-onset-(copy?92:57)
        const g=gate(a,0,82)*gate(a,910,470)*release
        const k=gate(a,77,205)*gate(a,484,231)*release
        const high=role==='wire'
        x=side*(high?9000:23000)*g
        y=(high?14000:3000)*g
        n=(high?18000:35000)*k
      }
    }
    result.push(Math.round(x),Math.round(y),Math.round(n))
  }
  return result
}

const setup=[String(sample),'let lines=null;function listen(batch){if(lines)throw Error("prior cue");lines=batch;return batch.map(t=>sample(t,false))}']
const branches=[], expected=[]
for(let i=0;i<data.length;i+=8) {
  const batch=data.slice(i,i+8)
  branches.push({name:'cues-'+(i+1),expr:'listen('+JSON.stringify(batch.map(t=>t.input))+')',then:'lines.map(t=>sample(t,true))'})
  expected.push([0,30].map(k=>batch.map(t=>[t.onset,...t.poses.slice(k,k+30)])))
}
const result=replay({setup,branches})
assert.deepEqual(result,replay({setup,branches}))
assert.deepEqual(result.rows.map(r=>[r.value,r.next]),expected)
console.log(JSON.stringify({lines:data.length,poses:data.length*20,plan:result.planHash,engine:result.engineHash,fuel:result.totalFuel}))
