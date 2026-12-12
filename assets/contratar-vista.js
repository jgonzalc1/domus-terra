'use strict';
(()=>{
 const planes={basico:{precio:199,modulos:7},profesional:{precio:495,modulos:15},empresarial:{precio:895,modulos:17}};
 const select=document.getElementById('plan'),price=document.getElementById('price'),modules=document.getElementById('modules');
 const requested=new URLSearchParams(location.search).get('plan');
 if(Object.hasOwn(planes,requested))select.value=requested;
 function render(){const p=planes[select.value];if(!p)return;price.textContent='Q'+p.precio.toFixed(2)+' / mes';modules.textContent=p.modulos+' módulos empresariales';}
 select.addEventListener('change',render);render();
})();