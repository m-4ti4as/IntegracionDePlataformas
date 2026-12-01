// Ejecutar con node pruebas/correo-apps-script.js. Dobles locales, sin enviar correos.
const fs = require('node:fs'), vm = require('node:vm'), path = require('node:path');
const assert = require('node:assert/strict'), crypto = require('node:crypto');
const props = new Map([['SEND_KEY','prueba']]), enviados = [];
let cuota = 10, falla = false;
const ctx = {
  ContentService: {MimeType:{JSON:'json'}, createTextOutput:s=>({setMimeType:()=>JSON.parse(s)})},
  PropertiesService:{getScriptProperties:()=>({getProperty:k=>props.get(k),setProperty:(k,v)=>props.set(k,v)})},
  LockService:{getScriptLock:()=>({tryLock:()=>true,releaseLock:()=>{}})},
  Utilities:{DigestAlgorithm:{SHA_256:'sha256'},Charset:{UTF_8:'utf8'},
    computeDigest:(a,s)=>crypto.createHash(a).update(s).digest(),base64EncodeWebSafe:b=>b.toString('base64url'),
    base64Decode:s=>Buffer.from(s,'base64'),newBlob:(bytes,mime,nombre)=>({bytes,mime,nombre})},
  MailApp:{getRemainingDailyQuota:()=>cuota,sendEmail:m=>{enviados.push(m);if(falla)throw Error('incierto');}}
};
vm.createContext(ctx);
vm.runInContext(fs.readFileSync(path.join(__dirname,'../google-correo/Banner.gs'),'utf8'),ctx);
vm.runInContext(fs.readFileSync(path.join(__dirname,'../google-correo/Code.gs'),'utf8'),ctx);
const base={id:'f1:cupon',clave:'prueba',destinatario:'demo@example.com',asunto:'Tu cupón',mensaje:'PELUDITOS-29NOV'};
const send=updates=>ctx.doPost({postData:{contents:JSON.stringify({...base,...updates})}}).estado;
assert.equal(send({clave:'otra'}),'denegado');
assert.equal(send({destinatario:'a@b.cl,c@d.cl'}),'invalido');
assert.equal(send({}),'aceptado');assert.equal(send({}),'aceptado');assert.equal(enviados.length,1);
assert.equal(send({mensaje:'Cambio'}),'revisar');
const editado = 'Texto editado <Luna> & familia\nSegunda línea';
assert.equal(send({id:'f2:campana',asunto:'Cumpleaños',mensaje:editado}),'aceptado');
assert.ok(enviados[1].htmlBody.includes('Texto editado &lt;Luna&gt; &amp; familia<br>Segunda línea'));
for (const correo of enviados) {
  assert.ok(correo.body.endsWith('\n\nPeluditos Pet Chile\n+56923939291'));
  assert.ok(correo.htmlBody.endsWith('</a></div>'));
  assert.ok(correo.htmlBody.indexOf('cid:bannerPeluditos') > correo.htmlBody.indexOf('</div>'));
  assert.ok(correo.htmlBody.includes('href="https://wa.me/56923939291"'));
  assert.equal(correo.inlineImages.bannerPeluditos.mime,'image/png');
  assert.equal(correo.inlineImages.bannerPeluditos.bytes.subarray(0,8).toString('hex'),'89504e470d0a1a0a');
}
cuota=0;assert.equal(send({id:'f3:campana'}),'sin_cuota');
cuota=1;falla=true;assert.equal(send({id:'f3:campana'}),'revisar');falla=false;
assert.equal(send({id:'f3:campana'}),'revisar');assert.equal(enviados.length,3);
console.log('OK cupón, campaña, banner PNG, versión de texto, cuota, duplicados y respuesta incierta');
