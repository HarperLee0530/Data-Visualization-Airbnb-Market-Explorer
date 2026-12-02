# Offline Leaflet polygons: no remote map tiles. A click updates a true Tukey
# boxplot from the same exported per-area statistics used in the static chart.
area_explorer <- function(result) {
  g<-result$areas$geometry
  pal<-leaflet::colorBin(map_palette,g$map_median,bins=map_breaks,right=FALSE,na.color="#B8BEC5")
  label<-paste0(g$neighbourhood," | n=",g$n,
    ifelse(g$shown,paste0(" | median JPY ",round(g$median))," | below display threshold"))
  map<-leaflet::leaflet(g,options=leaflet::leafletOptions(minZoom=4)) |>
    leaflet::addPolygons(layerId=~area_id,fillColor=~pal(map_median),fillOpacity=.85,
      color="white",weight=1,label=label,highlightOptions=leaflet::highlightOptions(weight=3,color="#F8924C")) |>
    leaflet::fitBounds(as.numeric(result$areas$box['xmin']),as.numeric(result$areas$box['ymin']),
      as.numeric(result$areas$box['xmax']),as.numeric(result$areas$box['ymax'])) |>
    leaflet::addLegend(pal=pal,values=~map_median,title="Median JPY / night",opacity=.85,na.label="n < 20 / no data")
  rows<-result$areas$table |> select(area_id,neighbourhood,n,shown,lower,q1,median,q3,upper,p10,p90)
  htmlwidgets::onRender(map, "function(el,x,data){
    var map=this, rows=HTMLWidgets.dataframeToD3(data.rows), select=document.getElementById('area-select'), panel=document.getElementById('area-detail');
    var min=data.min, max=data.max;
    function px(v){return 65+590*(Math.log(v)-Math.log(min))/(Math.log(max)-Math.log(min));}
    function fmt(v){return Number(v).toLocaleString('en-US',{maximumFractionDigits:0});}
    function update(id){
      var d=rows.find(function(r){return r.area_id===id;}); if(!d)return; select.value=id;
      rows.forEach(function(r){var l=map.layerManager.getLayer('shape',r.area_id);if(l)l.setStyle({weight:r.area_id===id?3:1,color:r.area_id===id?'#F8924C':'white'});});
      panel.replaceChildren();var title=document.createElement('h3');title.textContent=d.neighbourhood+' · n='+fmt(d.n);panel.appendChild(title);
      var text=document.createElement('p');panel.appendChild(text);
      if(!d.shown){text.textContent='Insufficient sample; price statistics are not shown for this neighbourhood. Full sample counts remain in the results table.';return;}
      text.textContent='Median nightly price ¥'+fmt(d.median)+'；P10–P90：¥'+fmt(d.p10)+'–¥'+fmt(d.p90)+'。';
      var ns='http://www.w3.org/2000/svg', svg=document.createElementNS(ns,'svg');svg.setAttribute('viewBox','0 0 720 150');svg.setAttribute('role','img');svg.setAttribute('aria-label','Selected neighbourhood price boxplot');
      function shape(tag,attrs){var e=document.createElementNS(ns,tag);Object.keys(attrs).forEach(function(k){e.setAttribute(k,attrs[k]);});svg.appendChild(e);return e;}
      shape('line',{x1:px(d.lower),x2:px(d.upper),y1:55,y2:55,stroke:'#83C7DC','stroke-width':3});
      [d.lower,d.upper].forEach(function(v){shape('line',{x1:px(v),x2:px(v),y1:40,y2:70,stroke:'#83C7DC','stroke-width':2});});
      shape('rect',{x:px(d.q1),y:30,width:Math.max(1,px(d.q3)-px(d.q1)),height:50,fill:'#FFF4D9',stroke:'#83C7DC'});
      shape('line',{x1:px(d.median),x2:px(d.median),y1:30,y2:80,stroke:'#F8924C','stroke-width':3});
      [5000,10000,20000,40000,80000,160000].filter(function(v){return v>=min && v<=max;}).forEach(function(v){shape('line',{x1:px(v),x2:px(v),y1:95,y2:102,stroke:'#2E5D87'});shape('text',{x:px(v),y:122,'text-anchor':'middle','font-size':15,fill:'#2E5D87'}).textContent=fmt(v);});
      shape('text',{x:360,y:145,'text-anchor':'middle','font-size':14,fill:'#2E5D87'}).textContent='Nightly price (JPY, shared log scale)';panel.appendChild(svg);
    }
    rows.forEach(function(r){var o=document.createElement('option');o.value=r.area_id;o.textContent=r.neighbourhood+' (n='+r.n+')';select.appendChild(o);var layer=map.layerManager.getLayer('shape',r.area_id);if(layer)layer.on('click',function(){update(r.area_id);});});
    select.addEventListener('change',function(){update(select.value);});update(data.initial);
  }",data=list(rows=rows,min=min(rows$lower[rows$shown]),max=max(rows$upper[rows$shown]),
               initial=rows$area_id[which.max(rows$n)]))
}
