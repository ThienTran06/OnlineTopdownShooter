// Godot 4.7.2's Emscripten glue saves the scissor enable bit before its
// fullscreen blit. Chromium can answer isEnabled locally, while getParameter
// may force the CPU to wait for the graphics queue. Read the actual bit every
// frame, including after resizing and context restoration. Never assume false.
const blit = 'blitOffscreenFramebuffer:context=>{var gl=context.GLctx;var prevScissorTest=';
const restore = 'if(prevScissorTest)gl.disable(3089);';
const original = blit + 'gl.getParameter(3089);' + restore;
const optimized = blit + 'gl.isEnabled(3089);' + restore;

export function optimizePresent(source) {
  // Fail open on another engine template. No monkey-patching of the browser
  // or changes to other GL queries, the clipping rectangle or framebuffer.
  if (source.includes(optimized)) return { source, status: 'already optimized' };
  if (source.indexOf(original) < 0 || source.indexOf(original) !== source.lastIndexOf(original)) {
    return { source, status: 'unrecognized template' };
  }
  return { source: source.replace(original, optimized), status: 'optimized' };
}
