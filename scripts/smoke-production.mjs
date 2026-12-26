import assert from 'node:assert/strict';
import * as simulation from 'miniflare';
const createSimulator = (options) => new simulation.Miniflare(typeof simulation.convertV4MiniflareOptions === 'function' ? simulation.convertV4MiniflareOptions(options) : options);
import { existsSync, readFileSync } from 'node:fs';
const path='/'+ 'a'.repeat(64);
assert.ok(existsSync('dist/worker.js'));
assert.ok(existsSync('dist/quickjs.wasm'));
const base={modules:[{type:'ESModule',path:'dist/worker.js',contents:readFileSync('dist/worker.js','utf8')},{type:'CompiledWasm',path:'dist/quickjs.wasm',contents:readFileSync('dist/quickjs.wasm')}],compatibilityDate:'2026-10-20',compatibilityFlags:['nodejs_compat'],kvNamespaces:['SUB_STORE_DATA']};
const opts={...base,bindings:{SUB_STORE_FRONTEND_BACKEND_PATH:path,SERVE_FRONTEND:'true',SCRIPT_ENGINE:'quickjs',SUB_STORE_PUSH_SERVICE:'test-secret-not-for-response'}};
const mf=createSimulator(opts);
try {
  const root=await mf.dispatchFetch('http://localhost/');
  assert.equal(root.status,200);assert.match(root.headers.get('content-type')||'',/text\/html/);
  assert.equal((await mf.dispatchFetch('http://localhost/api/utils/worker-status')).status,401);
  assert.equal((await mf.dispatchFetch('http://localhost/%61pi/utils/worker-status',{method:'POST'})).status,401);
  assert.equal((await mf.dispatchFetch('http://localhost/%73hare/sub/test')).status,403);
  const ok=await mf.dispatchFetch('http://localhost'+path+'/api/utils/worker-status');
  assert.equal(ok.status,200);
  const data=await ok.json();assert.equal(data.status,'success');assert.equal(data.data.kv.bound,true);assert.equal(data.data.auth.managementApiPublic,false);
  const env=await mf.dispatchFetch('http://localhost'+path+'/api/utils/env');
  assert.equal(env.status,200);assert.ok(!(await env.text()).includes('test-secret-not-for-response'));
  console.log('Smoke: front end, management authorization, encoded paths, KV binding and secret redaction passed');
} finally {await mf.dispose();}
const denied=createSimulator({...base,bindings:{SERVE_FRONTEND:'true'}});
try {assert.equal((await denied.dispatchFetch('http://localhost/api/utils/worker-status')).status,503);} finally {await denied.dispose();}
console.log('Smoke: missing secret fails closed');
