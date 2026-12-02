run_task05 <- function(base, geo, minimum_n) {
  summary <- base |> group_by(area_id) |> summarise(n = n(), p10 = q(price_local,.1),
    q1 = q(price_local,.25), median = median(price_local), q3 = q(price_local,.75),
    p90 = q(price_local,.9), .groups = "drop")
  # Tukey whiskers are computed from actual prices, not from percentile proxies.
  whiskers <- base |> group_by(area_id) |> summarise(
    lower = min(price_local[price_local >= q(price_local,.25)-1.5*IQR(price_local)]),
    upper = max(price_local[price_local <= q(price_local,.75)+1.5*IQR(price_local)]), .groups="drop")
  table <- geo |> select(area_id, neighbourhood) |> left_join(summary, by="area_id") |>
    left_join(whiskers, by="area_id") |> mutate(n = coalesce(n, 0L),
      shown = n >= minimum_n, map_median = if_else(shown, median, NA_real_))
  shown <- sf::st_drop_geometry(table) |> filter(shown) |> arrange(median)
  box <- map_frame(geo, shown$area_id)
  save_table(table, "task05_neighbourhoods")
  stopifnot(sum(table$n)==nrow(base))
  list(table=sf::st_drop_geometry(table), geometry=table, chart=NULL, box=box)
}

run_task06 <- function(base, geo, minimum_n, budget_min, budget_max, box) {
  budget <- base |> filter(price_local >= budget_min, price_local <= budget_max)
  stopifnot(nrow(budget)>0)
  counts <- budget |> group_by(area_id) |> summarise(before=n(),
    retained=sum(has_kitchen %in% TRUE), not_listed=sum(has_kitchen %in% FALSE),
    unknown=sum(is.na(has_kitchen)), .groups="drop")
  table <- geo |> select(area_id,neighbourhood) |> left_join(counts,by="area_id") |>
    mutate(across(c(before,retained,not_listed,unknown),~coalesce(.x,0L)),
      lost=before-retained, retention=if_else(before>0,retained/before,NA_real_),
      not_listed_share=if_else(before>0,not_listed/before,NA_real_),
      unknown_share=if_else(before>0,unknown/before,NA_real_),
      shown=before>=minimum_n,
      kitchen_map=if_else(shown,retention,NA_real_),
      no_kitchen_map=if_else(shown,not_listed_share,NA_real_))
  shown <- sf::st_drop_geometry(table) |> filter(shown) |> arrange(retention,neighbourhood)
  if (!nrow(shown)) stop("No areas meet the Task 06 display threshold.")
  box <- map_frame(geo, shown$area_id)
  proportion_map <- function(value, title) {
    ggplot(table) + geom_sf(aes(fill=.data[[value]]),colour="white",linewidth=.25) +
      scale_fill_gradient(low="#FFF4D9",high=teal,limits=c(0,1),
        breaks=c(0,.25,.5,.75,1),labels=scales::label_percent(),
        na.value="#B8BEC5",name="Share of budget listings",
        guide=guide_colourbar(barwidth=grid::unit(4.5,"cm"),
          barheight=grid::unit(.3,"cm"),title.position="top")) +
      coord_sf(xlim=box[c("xmin","xmax")],ylim=box[c("ymin","ymax")],expand=FALSE) +
      labs(title=title) + theme_void(base_size=12) +
      theme(plot.title=element_text(face="bold",colour=ink),legend.position="bottom")
  }
  maps <- patchwork::wrap_plots(
    proportion_map("kitchen_map","Kitchen listed (%)"),
    proportion_map("no_kitchen_map","Kitchen not listed (%)"),nrow=1,guides="collect") & theme(legend.position="bottom")
  shown$label <- factor(paste0(shown$neighbourhood,"  (n=",shown$before,")"),
                        levels=paste0(shown$neighbourhood,"  (n=",shown$before,")"))
  bars <- shown |> select(label,retained,not_listed,unknown) |>
    tidyr::pivot_longer(c(retained,not_listed,unknown),names_to="status",values_to="count") |>
    mutate(status=factor(status,levels=c("retained","not_listed","unknown"),
      labels=c("Kitchen listed","Kitchen not listed","Unknown"))) |>
    group_by(label) |> mutate(share=count/sum(count),
      percent_label=if_else(share>=.05,scales::percent(share,accuracy=.1),"")) |> ungroup()
  stacked <- ggplot(bars,aes(x=share,y=label,fill=status)) +
    geom_col(position=position_fill(reverse=TRUE),width=.75,orientation="y") +
    geom_text(aes(label=percent_label),position=position_fill(vjust=.5,reverse=TRUE),
      size=3,colour="#2E5D87") +
    scale_fill_manual(values=c("Kitchen listed"=teal,"Kitchen not listed"=orange,
      "Unknown"="#FDC567"),drop=FALSE) +
    scale_x_continuous(limits=c(0,1),breaks=seq(0,1,.25),
      labels=scales::label_percent(),expand=expansion(mult=0)) +
    labs(title="Normalized stacked bar chart",x="Share of budget listings",y=NULL,fill=NULL) +
    b_theme() + theme(legend.text=element_text(size=10)) +
    guides(fill=guide_legend(nrow=2,byrow=TRUE))
  chart <- patchwork::wrap_plots(maps,stacked,widths=c(1.4,1.15)) +
    patchwork::plot_annotation(caption=sprintf(
      "Budget: JPY %s–%s inclusive. Both maps: 0–100%%, darker = higher share. Grey areas: budget n < %d.\nEach bar totals 100%% of its area's budget listings. Not listed does not confirm absence; unknown amenities remain separate.",
      budget_min,budget_max,minimum_n))
  stopifnot(sum(table$before)==nrow(budget),all(table$retained+table$not_listed+table$unknown==table$before),
    all(abs(table$retention+table$not_listed_share+table$unknown_share-1)<1e-10,na.rm=TRUE))
  save_table(table,"task06_kitchen_retention");save_chart(chart,"task06",16,9)
  list(table=sf::st_drop_geometry(table),chart=chart,n=nrow(budget))
}
