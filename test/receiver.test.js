import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import test from 'node:test';

test('the documented wrist receiver is a self-contained textured glTF', async () => {
  const root = new URL('../', import.meta.url);
  const provenance = JSON.parse(await readFile(new URL('media-provenance.json', root), 'utf8'));
  const [receiver] = provenance.models;
  const glb = await readFile(new URL(receiver.file, root));
  assert.equal(createHash('sha256').update(glb).digest('hex'), receiver.sha256);
  assert.equal(glb.toString('ascii', 0, 4), 'glTF');
  assert.equal(glb.readUInt32LE(4), 2);
  assert.equal(glb.readUInt32LE(8), glb.length);
  const jsonEnd = 20 + glb.readUInt32LE(12);
  const asset = JSON.parse(glb.toString('utf8', 20, jsonEnd));
  assert.equal(asset.buffers.length, 1);
  assert.equal(asset.buffers[0].uri, undefined);
  assert.equal(glb.toString('ascii', jsonEnd + 4, jsonEnd + 8), 'BIN\0');
  const primitives = asset.meshes.flatMap((mesh) => mesh.primitives);
  const faces = primitives.reduce(
    (sum, primitive) => sum + asset.accessors[primitive.indices].count / 3,
    0,
  );
  assert.equal(faces, receiver.triangles);
  const housing = asset.materials[primitives[0].material];
  for (const map of [
    housing.pbrMetallicRoughness.baseColorTexture,
    housing.pbrMetallicRoughness.metallicRoughnessTexture,
    housing.normalTexture,
    housing.emissiveTexture,
  ]) {
    const image = asset.images[asset.textures[map.index].source];
    assert.equal(image.uri, undefined);
    const view = asset.bufferViews[image.bufferView];
    assert.ok(view.byteLength > 0 && view.byteOffset + view.byteLength <= asset.buffers[0].byteLength);
  }
});
