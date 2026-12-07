import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import test from 'node:test';
import { lines } from '../src/sound.js';

test('each caption has the recorded line for its speaker and the right offline duration', async () => {
  const root = new URL('../', import.meta.url);
  const { audio } = JSON.parse(await readFile(new URL('media-provenance.json', root), 'utf8'));
  for (const [id, line] of Object.entries(lines)) {
    const file = line.speaker.toLowerCase() + '-' + id + '.mp3';
    const track = audio.find((entry) => entry.file === file);
    assert.ok(track, file);
    assert.ok(Math.abs(track.seconds - line.seconds) < 0.02, file + ' caption duration');
    const bytes = await readFile(new URL('public/audio/' + file, root));
    assert.equal(createHash('sha256').update(bytes).digest('hex'), track.sha256);
  }
});
