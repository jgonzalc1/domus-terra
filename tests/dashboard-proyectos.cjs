// El dashboard toma presupuesto y uso de los proyectos (mismos cálculos que la pantalla Proyectos).
const fs=require('fs'),vm=require('vm'),assert=require('assert');
const t=fs.readFileSync(__dirname+'/../index.html','utf8');
const i=t.indexOf('function renderDashboard()');const j=t.indexOf('// ---- Gráfica de cotizaciones',i);assert(i>0&&j>i);
const src=t.slice(i,j)+'\n}';
const els={};const el=()=>({textContent:'',innerHTML:'',getContext:()=>({})});
const charts=[];
const ctx=vm.createContext({Map,String,Math,parseFloat,
  document:{getElementById:k=>els[k]||(els[k]=el())},
  getClientes:()=>[{id:'c1',nombre:'Ana Pérez'},{id:'c2',nombre:'Beto'}],
  allMateriales:()=>[{presupuesto:999,usado:999,categoria:'x'}],getMateriales:()=>[{presupuesto:999,usado:999}],
  getProyectos:()=>[{id:'p1',nombre:'Casa A',clienteId:'c1'},{id:'p2',nombre:'Casa B',clienteId:'c1'},{id:'p3',nombre:'Local',clienteId:'c2'}],
  calcPresupTotal:id=>({p1:1000,p2:500,p3:200})[id],calcCostoReal:id=>({p1:400,p2:100,p3:0})[id],
  fmt:n=>String(n),clienteEstadoInfo:()=>['Activo',''],erpIdentityHtml:s=>String(s),
  chartEjecucion:null,chartDistribucion:null,Chart:function(c,cfg){charts.push(cfg);this.destroy=()=>{};}});
vm.runInContext(src,ctx);ctx.renderDashboard();
assert.equal(els['stat-presupuesto'].textContent,'Q1700');
assert.equal(els['stat-usado'].textContent,'Q500');
assert.equal(els['stat-saldo'].textContent,'Q1200');
assert.equal(els['stat-usado-pct'].textContent,'29% ejecutado');
assert.match(els['dashboard-clientes-tabla'].innerHTML,/Q1500/);
assert.deepEqual(charts[0].data.labels,['Casa A','Casa B','Local']);
assert.deepEqual(charts[0].data.datasets[0].data,[1000,500,200]);
console.log('OK: dashboard con presupuesto de proyectos.');
