import test from 'node:test';
import assert from 'node:assert/strict';
import { runInNewContext } from 'node:vm';
import { optimizePresent } from '../scripts/webgl-present.mjs';

const blit = 'blitOffscreenFramebuffer:context=>{var gl=context.GLctx;var prevScissorTest=gl.getParameter(3089);if(prevScissorTest)gl.disable(3089);gl.blitFramebuffer();if(prevScissorTest)gl.enable(3089)}';
test('only the scissor read in the known blit changes, once per export', () => {
  const extra = 'gl.getParameter(3089);gl.getParameter(36006);';
  const { source } = optimizePresent(blit + extra);
  assert.equal(source, blit.replace('getParameter', 'isEnabled') + extra);
  assert.equal(optimizePresent(source).source, source);
});

test('unknown or ambiguous glue is untouched', () => {
  for (const js of ['', blit + blit, blit.replace('3089', '9999'), blit.replace('gl.disable', 'gl.enable')]) {
    assert.deepEqual(optimizePresent(js), { source: js, status: 'unrecognized template' });
  }
});

test('the presentation blit sees no clip and restores both possible states', () => {
  for (const js of [blit, optimizePresent(blit).source]) {
    const { blitOffscreenFramebuffer } = runInNewContext('({' + js + '})');
    let clipped;
    let blits = 0;
    function scissor(key) {
      assert.equal(key, 0x0c11);
      return clipped;
    }
    const GLctx = {
      getParameter: scissor, isEnabled: scissor,
      enable() { clipped = true; },
      disable() { clipped = false; },
      blitFramebuffer() { assert.equal(clipped, false); blits++; },
    };
    for (const initial of [false, true, false]) {
      clipped = initial;
      blitOffscreenFramebuffer({ GLctx });
      assert.equal(clipped, initial);
    }
    assert.equal(blits, 3);
  }
});
