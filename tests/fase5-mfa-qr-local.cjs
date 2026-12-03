const fs=require('fs'),vm=require('vm'),assert=require('assert/strict'),path=require('path');
const dir=path.resolve(__dirname,'..'),html=fs.readFileSync(path.join(dir,'index.html'),'utf8');
const js=html.slice(html.indexOf('function erpMfaTotpUri'),html.indexOf('function erpClearEnrollment'));
const ctx=vm.createContext({URL,encodeURIComponent});vm.runInContext(fs.readFileSync(path.join(dir,'vendor/erp-qrcode.js'),'utf8'),ctx);vm.runInContext(js,ctx);
const run=s=>vm.runInContext(s,ctx);
const secret='JBSWY3DPEHPK3PXP',base='otpauth://totp/Domus%20Terra%20ERP?secret='+secret+'&issuer=Domus%20Terra%20ERP&algorithm=SHA1&digits=6&period=30';
ctx.totp={secret};assert.equal(run('erpMfaTotpUri(totp)'),base);
ctx.totp={secret,uri:base};assert.equal(run('erpMfaTotpUri(totp)'),base);
ctx.totp={secret,uri:'https://example.com/?secret='+secret};assert.equal(run('erpMfaTotpUri(totp)'),base);
ctx.totp={secret,uri:base.replace(secret,'AAAAAAAAAAAAAAAA')};assert.equal(run('erpMfaTotpUri(totp)'),base);
ctx.totp={secret:'INVALID!'};assert.equal(run('erpMfaTotpUri(totp)'),'');
ctx.totp={secret};const matrix=run('erpQrMatrix(erpMfaTotpUri(totp))');
assert(matrix.length>=21&&matrix.length<=177&&(matrix.length-17)%4===0);
assert(matrix.every(row=>row.length===matrix.length&&row.every(v=>typeof v==='boolean')));
for(const [y,x] of [[0,0],[0,matrix.length-7],[matrix.length-7,0]])for(let dy=0;dy<7;dy++)for(let dx=0;dx<7;dx++){
  const v=dy===0||dy===6||dx===0||dx===6||(dy>=2&&dy<=4&&dx>=2&&dx<=4);
  assert.equal(matrix[y+dy][x+dx],v);
}
const rects=[],g={fillStyle:'',fillRect(...a){rects.push([this.fillStyle,...a])}};ctx.canvas={hidden:true,getContext:()=>g};
assert.equal(run('erpMfaDrawQr(totp,canvas)'),true);
assert.equal(ctx.canvas.hidden,false);
assert.equal(ctx.canvas.width,(matrix.length+8)*6);
assert.deepEqual(rects[0],['#fff',0,0,ctx.canvas.width,ctx.canvas.height]);
assert.equal(rects.length-1,matrix.flat().filter(Boolean).length);
assert(rects.slice(1).every(r=>r[0]==='#000'&&r[1]>=24&&r[2]>=24&&r[3]===6&&r[4]===6));
ctx.totp={secret:'INVALID!'};assert.equal(run('erpMfaDrawQr(totp,canvas)'),false);
console.log('15 comprobaciones satisfactorias: URI TOTP, QR local, patrones QR, margen y canvas.');
