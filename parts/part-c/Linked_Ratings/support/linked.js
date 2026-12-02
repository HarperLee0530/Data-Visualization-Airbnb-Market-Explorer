(() => {
  // Patch only the saved map's navigation hook, before htmlwidgets binds it.
  const widget = document.querySelector('#location-panel .leaflet');
  const config = document.querySelector('script[data-for="'+widget.id+'"]');
  const options = JSON.parse(config.textContent);
  const hook = options.jsHooks.render.find(item => item.code.includes('function resetOverview'));
  const travel = 'duration:1.2,animate:!window.matchMedia("(prefers-reduced-motion: reduce)").matches';
  const original = hook.code;
  hook.code = original.replace('map.fitBounds(layer.getBounds(), {padding:[35,35],maxZoom:14,animate:false})',
      'map.stop().flyToBounds(layer.getBounds(), {padding:[35,35],maxZoom:14,'+travel+'})')
    .replace('if(districtEdge){map.removeLayer(districtEdge);districtEdge=null;}\n   setLegend(false);',
      'map.stop(); var departing=districtEdge; districtEdge=null; if(departing)map.once("moveend",function(){map.removeLayer(departing)});\n   setLegend(false);')
    .replace('map.setView(openingView.center,openingView.zoom,{animate:false})',
      'map.flyTo(openingView.center,openingView.zoom,{'+travel+'})')
    .replace('else {map.fitBounds(overviewBounds,{animate:false});}', 'else {map.flyToBounds(overviewBounds,{'+travel+'});}')
    .replace('if(location.hash==="#locations")setTimeout(openExample,180);','');
  config.textContent = JSON.stringify(options);

  const data = JSON.parse(document.getElementById('linked-data').textContent);
  const names = {accuracy:'Accuracy',cleanliness:'Cleanliness',checkin:'Check-in',
    communication:'Communication',location:'Location',value:'Value'};
  const svg = document.getElementById('density-svg');
  const maxCount = Math.max(...Object.values(data).flatMap(d=>d.bins.map(b=>b.n)));
  const accents = { accuracy:'#4F93C2', cleanliness:'#83C7DC', checkin:'#FDC567',
    communication:'#EF6F6C', location:'#389061', value:'#F8924C' };
  function densityRamp(hex) {
    const rgb = [1,3,5].map(start=>parseInt(hex.slice(start,start+2),16));
    return [0.24,0.46,0.72,1,1.18,1.36,1.54].map(weight=>{
      const channels=rgb.map(value=>Math.round(weight<=1
        ? 255+(value-255)*weight : value*(2-weight)));
      return 'rgb('+channels.join(',')+')';
    });
  }
  const thresholds = [1,5,20,80,320,1280,5120];

  const ns='http://www.w3.org/2000/svg';
  function add(tag,attrs,text,parent=svg) {
    const el=document.createElementNS(ns,tag);
    Object.entries(attrs).forEach(([k,v])=>el.setAttribute(k,v));
    if(text!==undefined) el.textContent=text;
    parent.append(el);return el;
  }
  let selected=Object.keys(data).sort((a,b)=>data[b].rho-data[a].rho)[0];
  let bounds=[1,5,1,5];
  const reset=document.createElement('button');
  reset.textContent='Reset zoom'; reset.hidden=true;
  reset.type='button';
  reset.onclick=()=>{bounds=[1,5,1,5];draw(selected)};
  let drag=null;
  function point(e){
    return new DOMPoint(e.clientX,e.clientY).matrixTransform(svg.getScreenCTM().inverse());
  }
  svg.onpointerdown=e=>{
    const p=point(e);
    if(e.button!==0 || p.x<64 || p.x>344 || p.y<12 || p.y>292)return;
    svg.setPointerCapture(e.pointerId);
    drag={p,rect:add('rect',{x:p.x,y:p.y,fill:'#4782ad', 'fill-opacity':.18,stroke:'#315f83'})};
  };
  function corner(e){
    const p=point(e);
    return {x:Math.max(64,Math.min(344,p.x)),y:Math.max(12,Math.min(292,p.y))};
  }
  svg.onpointermove=e=>{
    if(!drag)return;
    const a=drag.p,b=corner(e);
    Object.entries({x:Math.min(a.x,b.x),y:Math.min(a.y,b.y),width:Math.abs(a.x-b.x),height:Math.abs(a.y-b.y)}).forEach(([k,v])=>drag.rect.setAttribute(k,v));
  };
  svg.onpointercancel=()=>{if(drag)drag.rect.remove();drag=null};
  svg.onpointerup=e=>{
    if(!drag)return;
    const a=drag.p,b=corner(e);drag.rect.remove();drag=null;
    if(Math.abs(a.x-b.x)<8 || Math.abs(a.y-b.y)<8)return;
    const [l,r,t,u]=bounds;
    const X=x=>l+(x-64)*(r-l)/280,Y=y=>t+(292-y)*(u-t)/280;
    bounds=[X(Math.min(a.x,b.x)),X(Math.max(a.x,b.x)),Y(Math.max(a.y,b.y)),Y(Math.min(a.y,b.y))];
    draw(selected);
  };
  function draw(key){
    if(key!==selected)bounds=[1,5,1,5];
    const [xl,xr,yl,yr]=bounds;
    reset.hidden=xr-xl>=3.99999 && yr-yl>=3.99999;
    selected=key;
    const colors=densityRamp(accents[key]);
    const color=n=>colors[thresholds.filter(t=>n>=t).length-1];
    const d=data[key], axis=64, top=12, side=280, bottom=top+side;
    svg.replaceChildren();
    document.getElementById('density-summary').textContent=names[key]+' vs overall rating · Spearman ρ = '+d.rho.toFixed(3)+' · n = '+d.n.toLocaleString('en-US');
    const defs=add('defs',{}), clip=add('clipPath',{id:'density-clip'},undefined,defs);
    add('rect',{x:axis-2,y:top-2,width:side+4,height:side+4},undefined,clip);
    for(let i=0;i<5;i++){
      const x=axis+i*side/4,y=bottom-i*side/4;
      add('path',{d:'M'+x+' '+top+'V'+bottom+' M'+axis+' '+y+'H'+(axis+side),stroke:'#e2e9ec',fill:'none'});
      add('text',{x,y:bottom+18,'text-anchor':'middle'},Number((xl+i*(xr-xl)/4).toFixed(2)));
      add('text',{x:axis-10,y:y+4,'text-anchor':'end'},Number((yl+i*(yr-yl)/4).toFixed(2)));
    }
    const group=add('g',{'clip-path':'url(#density-clip)'});
    const scaleX=4/(xr-xl),scaleY=4/(yr-yl);
    const transform='translate('+axis+' '+bottom+') scale('+scaleX+' '+scaleY+') translate('+(-axis-(xl-1)*side/4)+' '+(-bottom+(yl-1)*side/4)+')';
    const marks=add('g',{transform},undefined,group);

    const range=(v,r)=>Math.max(1,v-r).toFixed(2)+'–'+Math.min(5,v+r).toFixed(2);
    for(const b of d.bins){
      const sx=1+.08*(b.col+(b.row%2)/2),sy=1+.08*b.row*Math.sqrt(3)/2;
      const x=axis+(sx-1)*side/4,y=bottom-(sy-1)*side/4,r=.08*side/4/Math.sqrt(3);
      const pts=Array.from({length:6},(_,i)=>{const a=(i*60+30)*Math.PI/180;return [x+r*Math.cos(a),y+r*Math.sin(a)].join(',')});
      const hex=add('polygon',{points:pts.join(' '),fill:color(b.n)},undefined,marks);
      const label=names[key]+' '+range(sx,.04)+' · Overall '+range(sy,.08/Math.sqrt(3))+' · '+b.n+' listings';
      add('title',{},label,hex);
    }
    const points=d.trend.map(p=>[axis+(p.x-xl)*side/(xr-xl),bottom-(p.y-yl)*side/(yr-yl)].join(',')).join(' ');
    const trend=add('g',{'pointer-events':'none','clip-path':'url(#density-clip)'});
    add('polyline',{points,fill:'none',stroke:'#fff','stroke-width':3.7},undefined,trend);
    add('polyline',{points,fill:'none',stroke:'#293e4a','stroke-width':1.9},undefined,trend);
    add('line',{x1:370,x2:389,y1:249,y2:249,stroke:'#293e4a','stroke-width':2});
    add('text',{x:395,y:253},'Linear fit');
    add('text',{x:axis+side/2,y:bottom+44,'text-anchor':'middle'},names[key]+' rating');
    add('text',{transform:'translate(20 152) rotate(-90)','text-anchor':'middle'},'Overall rating');
    add('text',{x:370,y:45,'font-weight':'bold'},'Listings / hex');
    thresholds.forEach((n,i)=>{if(n>maxCount)return;add('rect',{x:370,y:58+i*24,width:17,height:14,fill:color(n)});add('text',{x:393,y:70+i*24},n.toLocaleString('en-US')+'+');});
    document.querySelectorAll('#correlation circle[data-id]').forEach(c=>c.setAttribute('aria-pressed',c.getAttribute('data-id')===key));
  }
  function bind(){
    document.querySelectorAll('#correlation circle[data-id], #correlation svg text').forEach(el=>{
      const key=el.getAttribute('data-id')||Object.keys(names).find(k=>names[k].toLowerCase()===el.textContent.trim().toLowerCase());
      if(!data[key]||el.dataset.linked)return;
      if(el.matches('circle')) el.style.fill=accents[key];
      el.dataset.linked='true';el.classList.add('dimension-label');el.setAttribute('tabindex','0');el.setAttribute('role','button');
      el.setAttribute('aria-label','Show '+names[key]+' scores');
      el.onclick=()=>draw(key);el.onkeydown=e=>{if([' ','Enter'].includes(e.key)){e.preventDefault();draw(key)}};
      if(el.tagName.toLowerCase()==='circle')el.setAttribute('aria-pressed',key===selected);
    });
  }
  function installRoomFilter() {
    const plot=document.querySelector('#room-types .js-plotly-plot');
    const title=document.querySelector('#room-types .chart-title');
    if(!plot?.data || !title || title.querySelector('select')) return;
    const label=document.createElement('label');
    label.className='room-rating-filter';
    label.textContent='Rating type ';
    const select=document.createElement('select');
    select.add(new Option('All ratings','all'));
    plot.data.forEach(trace=>select.add(new Option(names[trace.name] || 'Overall',trace.name)));
    label.append(select); title.append(label);
    Plotly.relayout(plot,{'legend.y':-0.15,'legend.yanchor':'top','legend.font.size':15,
      'xaxis.tickfont.size':15,'yaxis.tickfont.size':15,'margin.b':92});
    function highlight(){
      plot.querySelectorAll('.scatterlayer .trace').forEach(group=>{
        const trace=plot._fullData.find(t=>group.classList.contains('trace'+t.uid));
        const active=trace && trace.name===select.value;
        if(select.value==='all'){
          group.style.removeProperty('opacity');
          group.querySelectorAll('.js-line').forEach(line=>line.style.removeProperty('stroke-width'));
        }else{
          group.style.setProperty('opacity',active?'1':'0.26','important');
          group.querySelectorAll('.js-line').forEach(line=>line.style.setProperty('stroke-width',active?'4px':'2px','important'));
        }
      });
    }
    select.addEventListener('change',highlight);
    plot.on('plotly_afterplot',highlight);
    for(const event of ['pointerover','pointermove','pointerout','pointerleave']){
      plot.addEventListener(event,()=>{if(select.value!=='all')requestAnimationFrame(highlight)});
    }
  }
  window.addEventListener('load',()=>{
    const title=document.querySelector('#linked-density .chart-title');
    Object.assign(title.style,{display:'flex',alignItems:'center',justifyContent:'space-between',flexWrap:'wrap',gap:'6px'});
    Object.assign(reset.style,{marginLeft:'auto',fontSize:'13px',flexShrink:'0'});
    title.append(reset);
    installRoomFilter();
    const tips={
      distribution:'Drag across the histogram to select an overall rating range and update the six rating distributions.',
      dimensions:'Select a range in the histogram to compare its six rating distributions with Tokyo overall.',
      correlation:'Select a radar point to see how that dimension relates to the overall rating.',
      'linked-density':'Drag to zoom in, or hover over a hexagon to see its score range and listing count.',
      'room-types':'Choose a rating type to highlight its line across room types.',
      facilities:'Hover over a dot to inspect ratings for homes with or without a listed amenity.'
    };
    for(const [id,text] of Object.entries(tips)){
      const tip=document.createElement('div');
      tip.className='interaction-tip';tip.textContent=text;
      document.querySelector('#'+id+' .chart-title').after(tip);
    }
    const mapPanel=document.querySelector('#location-panel');
    function moveScale(){
      const scale=mapPanel.querySelector('.leaflet-control-scale');
      const corner=mapPanel.querySelector('.leaflet-bottom.leaflet-right');
      if(scale && corner && scale.parentNode!==corner)corner.append(scale);
    }
    moveScale();
    new MutationObserver(moveScale).observe(mapPanel,{childList:true,subtree:true});
  });
  draw(selected);bind();
  new MutationObserver(bind).observe(document.getElementById('correlation'),{childList:true,subtree:true});
})();