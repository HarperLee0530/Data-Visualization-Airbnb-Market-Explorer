# Question 2 only. Use the comparison definition and percentage chart from
# PartB改, without sourcing its unrelated Question 1 / Question 3 analyses.
q2_prepare <- function(base, minimum_area_n=20L, minimum_group_n=5L) {
  qualified <- base |> dplyr::count(area_id) |>
    dplyr::filter(n >= minimum_area_n) |> dplyr::pull(area_id)
  comparisons <- dplyr::bind_rows(lapply(c('has_kitchen','has_washer'),function(f) {
    other <- setdiff(c('has_kitchen','has_washer'),f)
    d <- base |> dplyr::filter(area_id %in% qualified, !is.na(bedrooms),
      !is.na(.data[[f]]), !is.na(.data[[other]])) |>
      dplyr::mutate(state=.data[[f]],other_state=.data[[other]])
    a <- d |> dplyr::group_by(neighbourhood_cleansed,bedrooms,other_state,state) |>
      dplyr::summarise(n=dplyr::n(),med=median(price_local),.groups='drop')
    yes <- a |> dplyr::filter(state) |> dplyr::select(-state)
    no <- a |> dplyr::filter(!state) |> dplyr::select(-state)
    dplyr::inner_join(yes,no,
      by=c('neighbourhood_cleansed','bedrooms','other_state'),suffix=c('_yes','_no')) |>
      dplyr::filter(n_yes>=minimum_group_n,n_no>=minimum_group_n) |>
      dplyr::mutate(equipment=ifelse(f=='has_kitchen','Kitchen','Washer'),
        pct=100*(med_yes/med_no-1),yen=med_yes-med_no)
  }))
  stopifnot(nrow(comparisons)>0,all(is.finite(comparisons$pct)))
  comparisons
}

q2_dumbbell <- function(comparisons, minimum_group_n=5L) {
  # Preserve the original two endpoints, yellow connectors, bedroom facets,
  # linear JPY axis and sample labels. Only the equipment and exact strata change.
  panels <- lapply(c('Kitchen','Washer'),function(eq) {
    d <- comparisons |> dplyr::filter(equipment==eq) |>
      dplyr::arrange(bedrooms,yen)
    other <- if(eq=='Kitchen') 'Washer' else 'Kitchen'
    d$label <- paste0(d$neighbourhood_cleansed,' | other=',d$other_state)
    d$label <- factor(d$label,levels=unique(d$label))
    d$tip <- paste0(d$neighbourhood_cleansed,'<br>Bedrooms: ',d$bedrooms,
      '<br>',other,': ',ifelse(d$other_state,'listed','not listed'),
      '<br>',eq,' listed: JPY ',round(d$med_yes),' (n=',d$n_yes,')',
      '<br>',eq,' not listed: JPY ',round(d$med_no),' (n=',d$n_no,')',
      '<br>Difference: ',sprintf('%+.1f%%',d$pct),' / JPY ',round(d$yen))
    listed <- paste(eq,'listed')
    chart <- ggplot2::ggplot(d,ggplot2::aes(y=label,text=tip)) +
      ggplot2::geom_segment(ggplot2::aes(x=med_no,xend=med_yes,yend=label),
        colour='#FDC567',linewidth=1) +
      ggplot2::geom_point(ggplot2::aes(x=med_no,colour='Not listed'),size=3) +
      ggplot2::geom_point(ggplot2::aes(x=med_yes,colour=listed),size=3) +
      ggplot2::geom_text(ggplot2::aes(x=med_no,label=paste0('n=',n_no)),
        vjust=1.9,size=2.7,colour='#F8924C') +
      ggplot2::geom_text(ggplot2::aes(x=med_yes,label=paste0('n=',n_yes)),
        vjust=-.9,size=2.7,colour='#83C7DC') +
      ggplot2::facet_wrap(~bedrooms,scales='free_y',labeller=ggplot2::label_both) +
      ggplot2::scale_colour_manual(values=stats::setNames(c('#F8924C','#83C7DC'),
        c('Not listed',listed)),name=NULL) +
      ggplot2::scale_x_continuous(labels=scales::label_comma(),
        expand=ggplot2::expansion(mult=.18)) +
      ggplot2::labs(title=paste(eq,'records and median price within the same area and bedroom count'),
        x='Median nightly price (JPY)',y=NULL,
        caption=paste0(other,' record held constant; each endpoint n >= ',minimum_group_n,
          '. Descriptive associations, not causal effects.')) + b_theme()
    chart <- chart + ggplot2::scale_y_discrete(expand=ggplot2::expansion(add=.9))
    panel_rows <- max(table(d$bedrooms))
    widget <- plotly::ggplotly(chart,tooltip='text',height=max(1000,260+60*panel_rows)) |>
      plotly::config(displaylogo=FALSE)
    # ggplotly does not preserve geom_text's vertical justification here.
    # Offset text in data coordinates so glyphs cannot overlap the markers.
    # Reserve at least 60 pixels per comparison row, including both labels.
    for(j in seq_along(widget$x$data)) {
      if(identical(widget$x$data[[j]]$mode,'text')) {
        is_not_listed <- grepl('248,146,76',widget$x$data[[j]]$textfont$color,fixed=TRUE)
        axis_key <- sub('^y','yaxis',widget$x$data[[j]]$yaxis)
        axis <- widget$x$layout[[axis_key]]
        plot_height <- max(1000,260+60*panel_rows) - widget$x$layout$margin$t - widget$x$layout$margin$b
        offset <- 18 * diff(as.numeric(axis$range)) / (plot_height * diff(as.numeric(axis$domain)))
        widget$x$data[[j]]$y <- as.numeric(unlist(widget$x$data[[j]]$y)) + if(is_not_listed) -offset else offset
        widget$x$data[[j]]$textposition <- 'middle center'
        widget$x$data[[j]]$textfont$size <- 11
        widget$x$data[[j]]$textfont$color <- if(is_not_listed) '#2E5D87' else '#4F93C2'
        widget$x$data[[j]]$hoverinfo <- 'skip'
      }
    }
    htmltools::div(class='q2-dumbbell-panel',`data-equipment`=eq,
      style=if(eq=='Kitchen') '' else 'display:none;',widget)
  })
  htmltools::div(id='q2-dumbbell-view',
    htmltools::tags$label(`for`='q2-dumbbell-equipment','Compare equipment: '),
    htmltools::tags$select(id='q2-dumbbell-equipment',
      onchange="var root=this.parentElement, value=this.value; root.querySelectorAll('.q2-dumbbell-panel').forEach(function(panel){var active=panel.dataset.equipment===value;panel.style.display=active?'':'none';if(active){requestAnimationFrame(function(){panel.querySelectorAll('.js-plotly-plot').forEach(function(plot){Plotly.Plots.resize(plot);});});}});",
      htmltools::tags$option(value='Kitchen','Kitchen'),
      htmltools::tags$option(value='Washer','Washer')),
    panels)
}

q2_difference <- function(comparisons) {
  # Retain the requested chart's colours, dropdown, row labels and layout.
  p <- plotly::plot_ly()
  for(eq in c('Kitchen','Washer')) {
    d <- comparisons |> dplyr::filter(equipment==eq) |> dplyr::arrange(pct)
    d$label <- paste(d$neighbourhood_cleansed,paste0(d$bedrooms,' BR'),
      paste0('other=',d$other_state),sep=' | ')
    p <- plotly::add_trace(p,x=d$pct,y=d$label,type='bar',orientation='h',
      marker=list(color=ifelse(d$pct>=0,'#EF6F6C','#4F93C2')),
      text=paste('Listed / not listed n:',d$n_yes,'/',d$n_no,
        '<br>Medians JPY:',round(d$med_yes),'/',round(d$med_no),
        '<br>Difference JPY:',round(d$yen)),
      hovertemplate='%{y}<br>%{x:.1f}%<br>%{text}<extra></extra>',
      visible=eq=='Kitchen',name=eq)
  }
  p |>
    plotly::layout(font=list(family='Segoe UI',color='#2E5D87'),
      paper_bgcolor='white',plot_bgcolor='white',
      margin=list(l=155,r=45,t=65,b=65),
      xaxis=list(title='Median difference (%) · listed versus not listed'),
      yaxis=list(title=''),hovermode='closest',
      updatemenus=list(list(y=1.12,buttons=list(
        list(method='restyle',label='Kitchen',args=list('visible',c(TRUE,FALSE))),
        list(method='restyle',label='Washer',args=list('visible',c(FALSE,TRUE)))))),
      shapes=list(list(type='line',x0=0,x1=0,y0=0,y1=1,yref='paper',
        line=list(color='#2E5D87',dash='dot')))) |>
    plotly::config(displaylogo=FALSE)
}
