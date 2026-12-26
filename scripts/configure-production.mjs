import {readFileSync,writeFileSync} from 'node:fs';
const id=process.env.SUB_STORE_DATA_KV_ID,icon=process.env.SUB_STORE_ICON;
if(!/^[a-f0-9]{32}$/.test(id||'')) throw Error('Invalid KV binding configuration');
if(!icon||new URL(icon).protocol!=='https:') throw Error('Invalid icon configuration');
const config=readFileSync('wrangler.toml','utf8').replace('${SUB_STORE_DATA_KV_ID}',id).replace('"__SUB_STORE_ICON__"',JSON.stringify(icon));
if(config.includes('__SUB_STORE_ICON__')||config.includes('${SUB_STORE_DATA_KV_ID}')) throw Error('Config replacement failed');
writeFileSync('wrangler.toml',config);
