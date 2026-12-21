import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { join } from 'node:path'
import { comparePolicy } from './engine.mjs'

const luau = process.env.LUAU_BIN_DIR
  ? join(process.env.LUAU_BIN_DIR, process.platform === 'win32' ? 'luau.exe' : 'luau')
  : 'luau'
const output = execFileSync(luau, ['tools/jillclimb/fixture.luau'], {
  cwd: new URL('../../', import.meta.url),
  encoding: 'utf8',
  timeout: 30000,
  maxBuffer: 65536,
  env: {
    PATH: process.env.PATH,
    ...(process.platform === 'win32' ? { SystemRoot: process.env.SystemRoot } : {}),
  },
})
const rows = output
  .trim()
  .split(/\r?\n/)
  .map((line) => {
    assert.match(line, /^\d+ \d+ (wait|flow|step) \d+ [01]$/)
    const [fps, ms, action, world, landed] = line.split(' ')
    return { fps: Number(fps), ms: Number(ms), action, worldUs: Number(world), landed: landed === '1' }
  })
const observations = [200, 500, 1000, 2000].map((elapsedMs) => ({
  elapsedMs,
  room: 'Reception',
  opening: 'stagger',
}))
const actions = ['wait', 'flow', 'step']
assert.equal(rows.length, 48)
const outcomes = observations.map(({ elapsedMs }) => {
  const entries = {}
  for (const action of actions) {
    const variants = rows.filter((r) => r.ms === elapsedMs && r.action === action)
    assert.deepEqual(
      variants.map((r) => r.fps),
      [30, 60, 120, 240],
    )
    const { worldUs, landed } = variants[0]
    assert.ok(variants.every((r) => r.worldUs === worldUs && r.landed === landed))
    if (action === 'wait') {
      assert.equal(worldUs, 50000)
      assert.equal(landed, elapsedMs >= 500)
    } else assert.ok(worldUs > 50000)
    entries[action] = { worldUs, landed }
  }
  return entries
})
const policy = comparePolicy(observations, actions, (x) => (x.elapsedMs <= 200 ? 'flow' : 'wait'))
const selected = outcomes.map((options, i) => options[policy.actions[i]])
console.log(JSON.stringify({ observations, outcomes, selected, policy }))
