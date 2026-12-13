const $ = id => document.getElementById(id);
const faces = {
  happy: ['(^_^)','HAPPY'], tired: ['(-_-)z','TIRED'],
  hungry: ['(o_o)~','HUNGRY'], feverish: ['(>_<)','FEVERISH'],
  scared: ['(O_O)!','SCARED'], worried: ['(._.)?','WORRIED'],
  sleeping: ['(u_u)','SLEEPING']
};
let chart;
function setMetric(id,bar,value,max=100,suffix='%'){
  $(id).textContent = value == null ? 'N/A' : `${Number(value).toFixed(1)}${suffix}`;
  $(bar).style.width = `${Math.max(0,Math.min(100,(Number(value)||0)/max*100))}%`;
}
async function getJSON(path){
  const r=await fetch(path+'?t='+Date.now(),{cache:'no-store'});
  if(!r.ok) throw new Error(`${path}: HTTP ${r.status}`);
  return r.json();
}
function showPet(mood,reason){
  const [face,label]=faces[mood]||faces.happy;
  $('petFace').textContent=face;$('moodPill').textContent=label;$('moodReason').textContent=reason||'No additional details.';
}
function renderChart(rows){
  const labels=rows.map(r=>new Date(Number(r.epoch)*1000).toLocaleTimeString([], {hour:'2-digit',minute:'2-digit',second:'2-digit'}));
  const values=rows.map(r=>Number(r.cpu_percent));
  if(!window.Chart){$('historyChart').replaceWith(Object.assign(document.createElement('p'),{textContent:'Chart library unavailable; CSV history is still being recorded.'}));return;}
  if(chart){chart.data.labels=labels;chart.data.datasets[0].data=values;chart.update('none');return;}
  chart=new Chart($('historyChart'),{type:'line',data:{labels,datasets:[{label:'CPU %',data:values,borderColor:'#70e0c0',backgroundColor:'#70e0c018',fill:true,tension:.35,pointRadius:0,borderWidth:2} ]},options:{responsive:true,maintainAspectRatio:false,plugins:{legend:{display:false}},scales:{x:{ticks:{color:'#8297ae',maxTicksLimit:6},grid:{display:false}},y:{min:0,max:100,ticks:{color:'#8297ae',callback:v=>v+'%'},grid:{color:'#ffffff10'}}}}});
}
function renderAlerts(alerts){
  $('alertCount').textContent=`${alerts.length} EVENTS`;
  $('alerts').innerHTML=alerts.length?alerts.slice(0,5).map(a=>`<div class="alert"><span class="alert-dot"></span><div><p>${escapeHTML(a.message||'System event')}</p><time>${escapeHTML(a.time||'')}</time></div></div>`).join(''):'<p class="empty">No alerts yet. Your guard dog is on watch.</p>';
}
function escapeHTML(s){return String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));}
async function refresh(){
  try{
    const [current,history,alerts]=await Promise.all([
     getJSON('../data/current.json'),
getJSON('../data/history.json').catch(()=>null),
getJSON('../data/alerts.json').catch(()=>[])
    ]);
    $('connection').textContent='Connected · live system data';
    setMetric('cpu','cpuBar',current.cpu_percent);
    setMetric('memory','memoryBar',current.memory_percent);
    setMetric('disk','diskBar',current.disk_free_percent);
    setMetric('temp','tempBar',current.temperature_c,100,'°C');
    showPet(current.mood,current.reason);
    $('updated').textContent='Updated '+new Date(current.epoch*1000).toLocaleTimeString();
    renderAlerts(alerts);
    // Only recent security events make the creature scared.
const securityEvent = alerts.some(a =>
  a.source === 'guard' &&
  Number.isFinite(Date.parse(a.time)) &&
  Date.now() - Date.parse(a.time) <= 20000 &&
  Date.now() - Date.parse(a.time) >= 0
);

if (securityEvent) {
  showPet('scared', 'The guard dog detected a recent security event. Review the recent alerts.');
}

    try{
   const p=await getJSON('../data/prediction.json');
      $('predictionState').textContent=p.status==='trouble'?'Potential trouble':'Looking stable';
      $('predictionReason').textContent=p.reason;
      $('predictedCpu').textContent=`${Number(p.predicted_cpu_percent).toFixed(1)}%`;
      $('predictionMethod').textContent=`${p.method} · ${p.horizon_minutes}-minute outlook`;
      if(p.status==='trouble' && current.mood==='happy' && !securityEvent)showPet('worried','The brain predicts possible trouble: '+p.reason);
    }catch(e){$('predictionReason').textContent='Waiting for the brain to produce its first prediction.';}
  }catch(e){
    $('connection').textContent='Waiting for collector data…';
  }
}
refresh();setInterval(refresh,5000);
