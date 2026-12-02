function(el,x,data) {
  var widgetMap=this;
  function bindWhenReady() {
    // Leaflet defers layer creation inside a hidden dashboard tab.
    if (!widgetMap.layerManager || !el.querySelector('.q1-bedroom')) {
      setTimeout(bindWhenReady,80); return;
    }
    if (el._q1BoundMap===widgetMap) return;
    el._q1BoundMap=widgetMap;
  var map=widgetMap, rows=HTMLWidgets.dataframeToD3(data.rows),
      bedroom=el.querySelector('.q1-bedroom'), metric=el.querySelector('.q1-metric'),
      select=document.getElementById('q1-area-select'), panel=document.getElementById('q1-map-detail'),
      current=data.initial, colors=data.colours;
  function fmt(v) { return Number(v).toLocaleString('en-US',{maximumFractionDigits:0}); }
  function esc(s) { return String(s).replace(/[&<>"']/g,function(c){return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c];}); }
  function row(id) { return rows.find(function(r){return r.area_id===id && r.bedroom_key===bedroom.value;}); }
  function valid(v) { return v!==null && v!==undefined && Number.isFinite(Number(v)); }
  function cuts() {return metric.value==='median'?data.priceCuts:[.25,.5,.65,.75,.8,.85,.9];}
  function paint(value) {
    if(!valid(value))return '#DCE1E5';
    return colors[cuts().filter(function(c){return Number(value)>=c;}).length];
  }
  function share(r,name,label) {
    return label+': '+(valid(r[name+'_share'])?(100*r[name+'_share']).toFixed(1)+'% ('+r[name+'_yes']+'/'+r[name+'_known']+' known records)':'not shown; known n='+r[name+'_known']);
  }
  function contents(r) {
    var str='<strong>'+esc(r.neighbourhood)+'</strong> &middot; '+(bedroom.value==='All'?'All bedrooms':esc(bedroom.value)+' bedrooms')+' &middot; n='+fmt(r.n);
    if(!r.shown) return str+'<br>Price and facilities are hidden: '+(r.base_n<data.minimumArea?'overall area n &lt; '+data.minimumArea:'subgroup n &lt; '+data.minimumCell)+'.';
    return str+'<br>Median nightly price: <b>JPY '+fmt(r.median)+'</b><div class="q1-facilities"><span>'+share(r,'kitchen','Kitchen listed')+'</span><span>'+share(r,'washer','Washer listed')+'</span><span>'+share(r,'both','Both listed')+'</span></div>Unknown equipment records: '+fmt(r.unknown)+'.';
  }
  var legend=L.control({position:'bottomright'});
  legend.onAdd=function(){ var div=L.DomUtil.create('div','q1-map-legend'); L.DomEvent.disableClickPropagation(div); return div; };
  legend.addTo(map);
  function updateLegend() {
    var price=metric.value==='median', label=price?'Median nightly price (JPY)':metric.options[metric.selectedIndex].text;
    var bounds=cuts(), labels=colors.map(function(c,i){
      var format=price?fmt:function(v){return fmt(v*100)+'%';};
      if(i===0)return '< '+format(bounds[0]);
      if(i===7)return '≥ '+format(bounds[6]);
      return format(bounds[i-1])+' – < '+format(bounds[i]);
    });
    legend.getContainer().innerHTML='<b>'+label+'</b><div class="q1-band-legend">'+colors.map(function(c,i){return '<div><span style="display:inline-block;width:17px;height:12px;margin-right:7px;background:'+c+'"></span>'+labels[i]+'</div>';}).join('')+'</div><div>Grey: insufficient sample / no records</div>';

  }
  function selectArea(id) {
    current=id; select.value=id;
    rows.filter(function(r){return r.bedroom_key==='All';}).forEach(function(r){
      var l=map.layerManager.getLayer('shape',r.area_id);
      if(l)l.setStyle({weight:r.area_id===id?3:1,color:r.area_id===id?'#F8924C':'white'});
    });
    panel.innerHTML=contents(row(id));
  }
  function update() {
    rows.filter(function(r){return r.bedroom_key===bedroom.value;}).forEach(function(r){
      var l=map.layerManager.getLayer('shape',r.area_id);
      if(l){l.setStyle({fillColor:paint(r[metric.value])});l.unbindTooltip();l.bindTooltip(contents(r),{sticky:true});}

    });
    updateLegend();selectArea(current);
  }
  rows.filter(function(r){return r.bedroom_key==='All';}).sort(function(a,b){return a.neighbourhood.localeCompare(b.neighbourhood);}).forEach(function(r){
    var option=document.createElement('option');option.value=r.area_id;option.textContent=r.neighbourhood;select.appendChild(option);
    ['shape'].forEach(function(kind){var layer=map.layerManager.getLayer(kind,r.area_id);if(layer)layer.on('click',function(){selectArea(r.area_id);});});
  });
  L.DomEvent.disableClickPropagation(el.querySelector('.q1-map-controls'));
  L.DomEvent.disableScrollPropagation(el.querySelector('.q1-map-controls'));
  bedroom.addEventListener('change',update);metric.addEventListener('change',update);
  select.addEventListener('change',function(){selectArea(select.value);});update();
  }
  bindWhenReady();
}
