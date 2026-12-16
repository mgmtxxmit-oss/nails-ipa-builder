#!/bin/bash
# Забирает последний IPA этого билдера в ~/Downloads/nails-ipa и чистит артефакт с GitHub.
# Токен берётся из keychain (git credential для github.com), наружу не печатается.
set -e
OWNER="${OWNER:-mgmtxxmit-oss}"
BUILDER="${BUILDER:-nails-ipa-builder}"
ACCT=$(security find-internet-password -s github.com 2>/dev/null | sed -nE 's/.*"acct"<blob>="(.*)".*/\1/p' | head -1)
TOKEN=$(security find-internet-password -s github.com -a "$ACCT" -w)
if [ -z "$TOKEN" ]; then echo "не удалось взять токен из keychain"; exit 1; fi
OUT="$HOME/Downloads/nails-ipa"; mkdir -p "$OUT"
export TOKEN OWNER BUILDER OUT
node -e '
const fs=require("fs");
const T=process.env.TOKEN, O=process.env.OWNER, B=process.env.BUILDER, OUT=process.env.OUT;
const H={Authorization:"Bearer "+T,Accept:"application/vnd.github+json"};
const api=`https://api.github.com/repos/${O}/${B}/actions`;
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
async function get(u,opt){for(let i=1;i<=6;i++){try{return await fetch(u,{...opt,redirect:opt&&opt.redirect})}catch(e){if(i===6)throw e;await sleep(4000)}}}
(async()=>{
  const runs=await (await get(`${api}/runs?per_page=5&status=completed&conclusion=success`,{headers:H})).json();
  const run=(runs.workflow_runs||[])[0];
  if(!run){console.log("нет успешных прогонов");process.exit(1)}
  console.log("run",run.id,run.created_at,"→",Math.round((new Date(run.updated_at)-new Date(run.created_at))/60000),"мин");
  const arts=await (await get(`${api}/runs/${run.id}/artifacts`,{headers:H})).json();
  const a=(arts.artifacts||[])[0];
  if(!a){console.log("артефакт не найден");process.exit(1)}
  const z=await get(`${api}/artifacts/${a.id}/zip`,{headers:H,redirect:"manual"});
  const loc=z.headers.get("location");
  const buf=Buffer.from(await (await get(loc)).arrayBuffer());
  fs.writeFileSync(`${OUT}/artifact.zip`,buf);
  console.log("zip",(buf.length/1048576).toFixed(1),"MB →",`${OUT}/artifact.zip`);
  await get(`${api}/artifacts/${a.id}`,{headers:H,method:"DELETE"});
  console.log("артефакт",a.id,"удалён с GitHub");
})();
'
cd "$OUT" && unzip -o -q artifact.zip && rm -f artifact.zip && ls -lh "$OUT"
echo "Дальше: AirDrop файла .ipa на iPhone → AltStore Classic → My Apps → + "
