// Modelo de informe con control de ámbito. La exportación reutiliza el generador XLSX del ERP.
function erpIdentityHtml(value){return String(value??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&apos;'}[c]));}
function contaXlsxXML(v){return erpIdentityHtml(String(v??'').replace(/[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFE\uFFFF]/g,''));}
function contaXlsxCol(i){let s='';for(i++;i>0;i=Math.floor((i-1)/26))s=String.fromCharCode(65+(i-1)%26)+s;return s;}
function contaXlsxZip(files){
  const enc=new TextEncoder(),parts=[],central=[],tabla=Uint32Array.from({length:256},(_,i)=>{for(let j=0;j<8;j++)i=(i&1)?(0xedb88320^(i>>>1)):i>>>1;return i>>>0;});
  const crc=bytes=>{let c=0xffffffff;for(const b of bytes)c=tabla[(c^b)&255]^(c>>>8);return (c^0xffffffff)>>>0;};
  const h=(n,fields)=>{const b=new Uint8Array(n),v=new DataView(b.buffer);for(const [p,z,x] of fields)z===2?v.setUint16(p,x,true):v.setUint32(p,x,true);return b;};
  let offset=0,centralSize=0;
  for(const [nombre,contenido] of Object.entries(files)){
    const name=enc.encode(nombre),data=enc.encode(contenido),sum=crc(data);
    const local=h(30,[[0,4,0x04034b50],[4,2,20],[12,2,33],[14,4,sum],[18,4,data.length],[22,4,data.length],[26,2,name.length]]);
    const cen=h(46,[[0,4,0x02014b50],[4,2,20],[6,2,20],[14,2,33],[16,4,sum],[20,4,data.length],[24,4,data.length],[28,2,name.length],[42,4,offset]]);
    parts.push(local,name,data);central.push(cen,name);offset+=local.length+name.length+data.length;centralSize+=cen.length+name.length;
  }
  const n=Object.keys(files).length,end=h(22,[[0,4,0x06054b50],[8,2,n],[10,2,n],[12,4,centralSize],[16,4,offset]]);
  const out=new Uint8Array(offset+centralSize+end.length);let p=0;for(const b of [...parts,...central,end]){out.set(b,p);p+=b.length;}return out;
}
function contaXlsxLibro(hojas){
  const x=contaXlsxXML,ns='http://schemas.openxmlformats.org/spreadsheetml/2006/main',rel='http://schemas.openxmlformats.org/officeDocument/2006/relationships',pr='http://schemas.openxmlformats.org/package/2006/relationships',xml='<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  const files={};
  files['[Content_Types].xml']=xml+'<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'+hojas.map((_,i)=>'<Override PartName="/xl/worksheets/sheet'+(i+1)+'.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>').join('')+'</Types>';
  files['_rels/.rels']=xml+'<Relationships xmlns="'+pr+'"><Relationship Id="rId1" Type="'+rel+'/officeDocument" Target="xl/workbook.xml"/></Relationships>';
  files['xl/workbook.xml']=xml+'<workbook xmlns="'+ns+'" xmlns:r="'+rel+'"><sheets>'+hojas.map((s,i)=>'<sheet name="'+x(s.nombre)+'" sheetId="'+(i+1)+'" r:id="rId'+(i+1)+'"/>').join('')+'</sheets></workbook>';
  files['xl/_rels/workbook.xml.rels']=xml+'<Relationships xmlns="'+pr+'">'+hojas.map((_,i)=>'<Relationship Id="rId'+(i+1)+'" Type="'+rel+'/worksheet" Target="worksheets/sheet'+(i+1)+'.xml"/>').join('')+'<Relationship Id="rId'+(hojas.length+1)+'" Type="'+rel+'/styles" Target="styles.xml"/></Relationships>';
  files['xl/styles.xml']=xml+'<styleSheet xmlns="'+ns+'"><fonts count="3"><font><sz val="11"/><name val="Calibri"/></font><font><b/><color rgb="FFFFFFFF"/><sz val="11"/><name val="Calibri"/></font><font><b/><color rgb="FF173B59"/><sz val="11"/><name val="Calibri"/></font></fonts><fills count="4"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill><fill><patternFill patternType="solid"><fgColor rgb="FF173B59"/><bgColor indexed="64"/></patternFill></fill><fill><patternFill patternType="solid"><fgColor rgb="FFEAF0F5"/><bgColor indexed="64"/></patternFill></fill></fills><borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="5"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="4" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1"/><xf numFmtId="0" fontId="2" fillId="3" borderId="0" xfId="0" applyFont="1" applyFill="1"/><xf numFmtId="4" fontId="2" fillId="3" borderId="0" xfId="0" applyFont="1" applyFill="1" applyNumberFormat="1"/></cellXfs><cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>';
  hojas.forEach((s,i)=>{
    const meta=s.meta.map(v=>({v:[v]})),rows=[...meta,{v:s.headers,header:true},...s.rows],head=meta.length+1,n=s.headers.length,last=contaXlsxCol(n-1);
    const data=rows.map((r,j)=>'<row r="'+(j+1)+'">'+r.v.map((v,k)=>{
      if(v===null||v===undefined||v==='')return '';
      const ref=contaXlsxCol(k)+(j+1),num=typeof v==='number';
      if(num&&!Number.isFinite(v))throw Error('Importe inválido en el informe.');
      const style=r.header?2:r.total?(num?4:3):num?(r.integer&&r.integer.includes(k)?0:1):0;
      return '<c r="'+ref+'" s="'+style+'"'+(num?'><v>'+v+'</v>':' t="inlineStr"><is><t xml:space="preserve">'+x(v)+'</t></is>')+'</c>';
    }).join('')+'</row>').join('');
    const merges=meta.length?'<mergeCells count="'+meta.length+'">'+meta.map((_,j)=>'<mergeCell ref="A'+(j+1)+':'+last+(j+1)+'"/>').join('')+'</mergeCells>':'';
    files['xl/worksheets/sheet'+(i+1)+'.xml']=xml+'<worksheet xmlns="'+ns+'"><sheetViews><sheetView workbookViewId="0"><pane ySplit="'+head+'" topLeftCell="A'+(head+1)+'" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews><cols>'+s.headers.map((_,k)=>'<col min="'+(k+1)+'" max="'+(k+1)+'" width="'+(s.widths?.[k]||18)+'" customWidth="1"/>').join('')+'</cols><sheetData>'+data+'</sheetData>'+merges+'<pageMargins left="0.3" right="0.3" top="0.5" bottom="0.5" header="0.2" footer="0.2"/></worksheet>';
  });
  return contaXlsxZip(files);
}

export function journalReport(scope,identity,headers,lines){
 if(!scope?.empresa||identity?.empresa_id!==scope.empresa||!Array.isArray(headers)||!Array.isArray(lines)||[...headers,...lines].some(r=>r?.empresa_id!==scope.empresa))throw new Error('No se permite mezclar empresas en un informe');
 const byId=new Map();for(const h of headers){if(typeof h.id!=='string'||byId.has(h.id))throw new Error('Asiento duplicado');byId.set(h.id,h);}
 const rows=[];let debits=0,credits=0;
 for(const p of lines){const h=byId.get(p.asiento_id);if(!h)throw new Error('Partida sin asiento propio');if(h.anulado)continue;const n=Number(p.monto);if(!Number.isFinite(n)||n<=0||!['D','C'].includes(p.tipo))throw new Error('Partida inválida');const cents=Math.round(n*100);if(p.tipo==='D')debits+=cents;else credits+=cents;rows.push({id:h.id,fecha:String(h.fecha||''),descripcion:String(h.descripcion||''),cuenta:String(p.cuenta_codigo||''),debe:p.tipo==='D'?cents/100:0,haber:p.tipo==='C'?cents/100:0});}
 rows.sort((a,b)=>a.fecha.localeCompare(b.fecha)||a.id.localeCompare(b.id));
 const datos=identity.datos||{};return Object.freeze({empresa_id:scope.empresa,nombre:String(datos.nombreEmpresa||'Empresa'),razon:String(datos.razonSocial||''),nit:String(datos.nit||''),direccion:String(datos.direccion||''),rows,debe:debits/100,haber:credits/100});
}
export function journalXlsx(report){return contaXlsxLibro([{nombre:'Diario General',meta:[report.nombre,report.razon,'NIT: '+report.nit+' | '+report.direccion,'DIARIO GENERAL — DEMOSTRACIÓN','Importes en GTQ'],headers:['Asiento','Fecha','Descripción','Cuenta','Debe (Q)','Haber (Q)'],widths:[16,15,45,19,18,18],rows:[...report.rows.map(r=>({v:[r.id,r.fecha,r.descripcion,r.cuenta,r.debe,r.haber]})),{v:['TOTAL','','','',report.debe,report.haber],total:true}]}]);}
