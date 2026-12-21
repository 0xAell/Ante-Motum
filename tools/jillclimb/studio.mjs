// Build only after both casts have matched their independent timing oracle.
import './eyes.mjs'
import {execFileSync} from 'node:child_process'
import {mkdirSync, readFileSync, writeFileSync} from 'node:fs'
import {join} from 'node:path'
import {fileURLToPath} from 'node:url'
import assert from 'node:assert/strict'
const root=fileURLToPath(new URL('../../',import.meta.url))
const cli=process.env.LUAU_BIN_DIR ? join(process.env.LUAU_BIN_DIR,process.platform==='win32'?'luau.exe':'luau') : 'luau'
const source=execFileSync(cli,['tools/jillclimb/sheet.luau'],{
  cwd:root,encoding:'utf8',maxBuffer:4000000,timeout:15000,
  env:{PATH:process.env.PATH,...(process.platform==='win32'?{SystemRoot:process.env.SystemRoot}:{})}
})
const lines=source.trim().split(/\r?\n/).map(line=>{
  const [start,duration,actor,role,wave,text,...frames]=line.split('\t')
  assert.equal(frames.length,2*(Math.ceil(Number(duration)/20)+1))
  const samples=frames.join(',').split(',').map(Number)
  assert.ok(samples.every(Number.isFinite))
  return {start:+start,duration:+duration,actor,role,wave,text,samples}
})
const master=readFileSync(join(root,'audio/Voices.ogg')).toString('base64')
const page=readFileSync(new URL('./studio.html',import.meta.url),'utf8')
  .replace('VOICE_DATA',()=>master)
  .replace('CUE_DATA',()=>JSON.stringify(lines).replaceAll('<','\\u003c'))
mkdirSync(join(root,'dist'),{recursive:true})
const out=join(root,'dist','Ante-Motum-dialogue.html')
writeFileSync(out,page)
console.log('Wrote '+lines.length+' cue sheets to '+out)
