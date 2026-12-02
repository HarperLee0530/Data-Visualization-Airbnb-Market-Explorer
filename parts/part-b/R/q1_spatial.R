source("R/palette.R",local=TRUE,encoding="UTF-8")
# Question 1 only. No changes to the washer comparisons or high-price model.
q1_equipment <- function(kitchen, washer) {
  dplyr::case_when(is.na(kitchen) | is.na(washer) ~ 'Unknown',
    kitchen & washer ~ 'K+ W+', kitchen & !washer ~ 'K+ W-',
    !kitchen & washer ~ 'K- W+', TRUE ~ 'K- W-')
}

q1_prepare <- function(base, areas, geometry, minimum_area_n=20L, minimum_cell_n=5L) {
  qualified <- areas |> dplyr::filter(n >= minimum_area_n) |>
    dplyr::arrange(dplyr::desc(median), neighbourhood)
  bedroom_levels <- as.character(sort(unique(base$bedrooms[!is.na(base$bedrooms)])))
  if (anyNA(base$bedrooms)) bedroom_levels <- c(bedroom_levels, 'Unknown')
  d <- base |> dplyr::mutate(
    bedroom_key=ifelse(is.na(bedrooms), 'Unknown', as.character(bedrooms)),
    equipment=q1_equipment(has_kitchen, has_washer))
  equipment_levels <- c('K+ W+', 'K+ W-', 'K- W+', 'K- W-', 'Unknown')
  cells <- d |> dplyr::group_by(area_id, bedroom_key, equipment) |>
    dplyr::summarise(n=dplyr::n(), median=median(price_local), .groups='drop')
  cells <- tidyr::expand_grid(area_id=qualified$area_id,
    bedroom_key=bedroom_levels, equipment=equipment_levels) |>
    dplyr::left_join(cells, by=c('area_id','bedroom_key','equipment')) |>
    dplyr::left_join(areas |> dplyr::select(area_id,neighbourhood),by='area_id') |>
    dplyr::mutate(n=dplyr::coalesce(n,0L), shown=n>=minimum_cell_n,
      median=dplyr::if_else(shown,median,NA_real_))
  # All bedroom counts and exact bedroom counts are separate, explicit strata.
  map_rows <- dplyr::bind_rows(d |> dplyr::mutate(bedroom_key='All'),d) |>
    dplyr::group_by(area_id,bedroom_key) |>
    dplyr::summarise(n=dplyr::n(),median=median(price_local),
      kitchen_known=sum(!is.na(has_kitchen)), kitchen_yes=sum(has_kitchen %in% TRUE),
      washer_known=sum(!is.na(has_washer)), washer_yes=sum(has_washer %in% TRUE),
      both_known=sum(!is.na(has_kitchen)&!is.na(has_washer)),
      both_yes=sum(has_kitchen %in% TRUE & has_washer %in% TRUE),
      unknown=sum(is.na(has_kitchen)|is.na(has_washer)),.groups='drop')
  map_rows <- tidyr::expand_grid(area_id=areas$area_id,bedroom_key=c('All',bedroom_levels)) |>
    dplyr::left_join(map_rows,by=c('area_id','bedroom_key')) |>
    dplyr::left_join(areas |> dplyr::select(area_id,neighbourhood,base_n=n),by='area_id') |>
    dplyr::mutate(dplyr::across(c(n,kitchen_known,kitchen_yes,washer_known,washer_yes,both_known,both_yes,unknown),~dplyr::coalesce(.x,0L)),
      shown=base_n>=minimum_area_n & n>=dplyr::if_else(bedroom_key=='All',minimum_area_n,minimum_cell_n),
      median=dplyr::if_else(shown,median,NA_real_),
      kitchen_share=dplyr::if_else(shown & kitchen_known>=minimum_cell_n,kitchen_yes/pmax(kitchen_known,1),NA_real_),
      washer_share=dplyr::if_else(shown & washer_known>=minimum_cell_n,washer_yes/pmax(washer_known,1),NA_real_),
      both_share=dplyr::if_else(shown & both_known>=minimum_cell_n,both_yes/pmax(both_known,1),NA_real_))
  domain <- range(c(cells$median,map_rows$median),na.rm=TRUE)
  domain <- c(floor(domain[1]/1000)*1000,ceiling(domain[2]/1000)*1000)
  # Point-on-surface in a projected CRS keeps markers inside their polygons.
  centers <- sf::st_transform(geometry,3857) |>
    sf::st_point_on_surface() |> sf::st_transform(4326) |> sf::st_coordinates()
  bbox <- sf::st_bbox(geometry[geometry$area_id %in% qualified$area_id,])
  stopifnot(sum(cells$n)==sum(base$area_id %in% qualified$area_id),
    sum(map_rows$n[map_rows$bedroom_key=='All'])==nrow(base),
    all(is.na(cells$median[!cells$shown])))
  list(cells=cells,map_rows=map_rows,areas=areas,qualified=qualified,
    geometry=geometry,centers=centers,bedrooms=bedroom_levels,
    domain=domain,bbox=bbox,minimum_area_n=minimum_area_n,minimum_cell_n=minimum_cell_n,
    base_n=nrow(base),unknown=sum(d$equipment=='Unknown'))
}

q1_load <- function() {
  base <- readr::read_csv('data/tokyo_part_b.csv.gz',show_col_types=FALSE,
    col_types=readr::cols(id=readr::col_character(),host_id=readr::col_character())) |>
    dplyr::filter(is_entire_for_two,price_status=='positive',is.finite(price_local),price_local>0)
  areas <- readr::read_csv('tables/task05_neighbourhoods.csv',show_col_types=FALSE)
  geo <- sf::st_read('data/tokyo_neighbourhoods.geojson',quiet=TRUE)
  q1_prepare(base,areas,geo)
}

q1_styles <- function() htmltools::tags$style(htmltools::HTML(
  paste(readLines('dashboard_assets/q1.css',warn=FALSE,encoding='UTF-8'),collapse='\n')))

q1_map <- function(q) {
  price_palette <- leaflet::colorBin(part_b_palette,domain=q$domain,bins=c(-Inf,price_cuts,Inf),right=FALSE,pretty=FALSE,na.color='#DCE1E5')
  g <- q$geometry |>
    dplyr::left_join(q$map_rows |> dplyr::filter(bedroom_key=='All') |>
      dplyr::select(area_id,median,both_share),by='area_id')
  opts <- paste0('<option value="',c('All',q$bedrooms),'">',
    c('All bedrooms',paste(q$bedrooms,'bedrooms')),'</option>',collapse='')
  controls <- paste0('<div class="q1-map-controls"><label>Bedroom count<select class="q1-bedroom">',opts,
    '</select></label><label>Map colour<select class="q1-metric">',
    '<option value="median">Median nightly price</option><option value="kitchen_share">Kitchen listed (%)</option>',
    '<option value="washer_share">Washer listed (%)</option><option value="both_share">Both listed (%)</option>',
    '</select></label></div>')
  map <- leaflet::leaflet(g,height=540,options=leaflet::leafletOptions(minZoom=4)) |>
    leaflet::addPolygons(layerId=~area_id,fillColor=~price_palette(median),fillOpacity=1,
      color='white',weight=1,label=~neighbourhood,
      highlightOptions=leaflet::highlightOptions(weight=2,color='#F8924C',bringToFront=FALSE)) |>
    leaflet::addControl(html=controls,position='topright') |>
    leaflet::fitBounds(as.numeric(q$bbox['xmin'])-.015,as.numeric(q$bbox['ymin'])-.015,
      as.numeric(q$bbox['xmax'])+.015,as.numeric(q$bbox['ymax'])+.015)
  map <- htmlwidgets::onRender(map,
    paste(readLines('dashboard_assets/q1_map.js',warn=FALSE,encoding='UTF-8'),collapse='\n'),
    data=list(rows=q$map_rows,domain=q$domain,colours=part_b_palette,priceCuts=price_cuts,minimumArea=q$minimum_area_n,
      minimumCell=q$minimum_cell_n,initial=q$qualified$area_id[which.max(q$qualified$n)]))
  htmltools::tagList(q1_styles(),htmltools::tags$div(class='q1-map-view',
    htmltools::tags$p(class='q1-chart-note',
      'Choose one colour metric: median price, kitchen-listed share, washer-listed share, or both-listed share. Blue-to-red bands indicate low-to-high values; read the interval legend. Click an area for exact values.'),
    map,htmltools::tags$div(class='q1-area-control',htmltools::tags$label('Inspect a neighbourhood ',
      htmltools::tags$select(id='q1-area-select'))),
    htmltools::tags$div(id='q1-map-detail',class='q1-detail','aria-live'='polite')))
}

q1_heatmap <- function(q,compact=FALSE) {
  # Columns cross exact bedroom count with JOINT kitchen/washer records.
  # All panels share an absolute JPY scale; zeros are never used for missing cells.
  area_order <- rev(q$qualified$neighbourhood)
  categories <- c('K+ W+','K+ W-','K- W+','K- W-')
  modes <- c(list(list(label='0 & 1 bedrooms',beds=intersect(c('0','1'),q$bedrooms),cats=categories)),
    lapply(q$bedrooms,function(b) list(label=paste(b,'bedrooms'),beds=b,cats=categories)),
    list(list(label='Unknown equipment records',beds=q$bedrooms,cats='Unknown')))
  p <- plotly::plot_ly(height=if(compact) 700 else 800)
  states <- list()
  for (i in seq_along(modes)) {
    mode <- modes[[i]]
    columns <- tidyr::expand_grid(bedroom_key=mode$beds,equipment=mode$cats)
    xlabels <- paste0(columns$bedroom_key,' BR<br>',columns$equipment)
    prices <- matrix(NA_real_,nrow=length(area_order),ncol=nrow(columns))
    support <- matrix(0,nrow=length(area_order),ncol=nrow(columns))
    tips <- matrix('',nrow=length(area_order),ncol=nrow(columns))
    for (j in seq_len(nrow(columns))) {
      z <- q$cells |> dplyr::filter(bedroom_key==columns$bedroom_key[j],equipment==columns$equipment[j])
      z <- z[match(area_order,z$neighbourhood),]
      prices[,j] <- z$median
      support[,j] <- ifelse(z$n==0,0,1)
      description <- switch(columns$equipment[j],
        'K+ W+'='Kitchen listed / washer listed',
        'K+ W-'='Kitchen listed / washer not listed',
        'K- W+'='Kitchen not listed / washer listed',
        'K- W-'='Kitchen not listed / washer not listed',
        'Unknown'='Unknown kitchen or washer record')
      tips[,j] <- paste0(z$neighbourhood,'<br>',columns$bedroom_key[j],' bedrooms<br>',description,
        '<br>n = ',z$n,ifelse(z$shown,paste0('<br>Median: JPY ',format(round(z$median),big.mark=',',trim=TRUE)),
          ifelse(z$n==0,'<br>No listings','<br>Below sample threshold; price hidden')))
    }
    # Grey support layer retains hover information for suppressed/empty cells.
    p <- plotly::add_heatmap(p,x=xlabels,y=area_order,z=support,text=tips,
      hoverinfo='text',visible=i==1,zmin=0,zmax=1,
      colorscale=list(list(0,'#F2F4F6'),list(1,'#CBD3DB')),
      showscale=FALSE,xgap=3,ygap=2,hoverongaps=FALSE)
    p <- plotly::add_heatmap(p,x=xlabels,y=area_order,z=price_bands(prices),text=tips,
      hoverinfo='text',visible=i==1,zmin=.5,zmax=8.5,
      colorscale=band_colour_scale(),
      showscale=TRUE,xgap=3,ygap=2,hoverongaps=FALSE,
      colorbar=list(title=list(text='Median JPY',side='top'),thickness=14,len=.85,tickmode='array',tickvals=1:8,ticktext=price_band_labels))
    states[[i]] <- list(label=mode$label,x=xlabels,price=prices,n=support)
  }
  p <- plotly::layout(p,
    font=list(family='Arial, sans-serif',size=if(compact) 10 else 12,color='#2E5D87'),
    margin=list(l=if(compact) 95 else 125,r=125,t=if(compact) 110 else 65,b=if(compact) 25 else 70),
    xaxis=list(title='',type='category',tickangle=0,automargin=TRUE,side=if(compact) 'top' else 'bottom',
      categoryorder='array',categoryarray=states[[1]]$x),
    yaxis=list(title='',type='category',categoryorder='array',categoryarray=area_order,automargin=TRUE),
    paper_bgcolor='white',plot_bgcolor='white',
    hoverlabel=list(bgcolor='white',font=list(color='#203B50')),
    updatemenus=list(list(type='dropdown',x=0,y=1.06,xanchor='left',yanchor='bottom',
      bgcolor='#FFFFFF',bordercolor='#ADC5D5',
      buttons=lapply(seq_along(modes),function(i) list(label=modes[[i]]$label,method='update',
        args=list(list(visible=rep(seq_along(modes)==i,each=2)),
          list(xaxis=list(title='',type='category',tickangle=0,automargin=TRUE,side=if(compact) 'top' else 'bottom',
            categoryorder='array',categoryarray=states[[i]]$x)))))))) |>
    plotly::config(displaylogo=FALSE,scrollZoom=FALSE,
      modeBarButtonsToRemove=c('select2d','lasso2d'),
      toImageButtonOptions=list(format='png',filename='Q1_location_bedrooms_equipment',scale=2))
  htmltools::tagList(q1_styles(),htmltools::tags$div(class='q1-heatmap-view',
    htmltools::tags$p(class='q1-chart-note',
      paste0('K = kitchen; W = washer. + = listed; - = not listed. Hover for prices and sample sizes.',if(compact) ' Scroll inside this panel to see all areas.' else ' Each column is a joint bedroom/equipment category.')),
    p,htmltools::tags$p(class='q1-support-key',
      htmltools::tags$span(class='q1-swatch q1-empty'), 'No listings ',
      htmltools::tags$span(class='q1-swatch q1-small'),paste0('n < ',q$minimum_cell_n,'; price hidden. '),
      'Rows follow the overall area median; the price scale stays fixed across selections.')))
}

q1_value <- function(q,area,bedroom,equipment,field='median') {
  row <- q$cells |> dplyr::filter(neighbourhood==area,bedroom_key==as.character(bedroom),.data$equipment==.env$equipment)
  stopifnot(nrow(row)==1L)
  row[[field]]
}
