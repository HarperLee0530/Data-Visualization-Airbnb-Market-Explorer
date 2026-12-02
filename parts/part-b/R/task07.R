# Each row compares the same area AND exact bedroom count. Never pool bedroom
# counts before calculating the two washer-group medians.
run_task07 <- function(base, minimum_group_n) {
  classified <- base |> mutate(washer_status=case_when(is.na(has_washer)~"Unknown list",
    has_washer~"Washer listed",TRUE~"Not listed"))
  all_groups <- classified |> group_by(area_id,neighbourhood_cleansed,bedrooms,washer_status) |>
    summarise(n=n(),median=median(price_local),q1=q(price_local,.25),q3=q(price_local,.75),.groups="drop")
  known <- all_groups |> filter(!is.na(bedrooms),washer_status!="Unknown list") |>
    select(area_id,neighbourhood_cleansed,bedrooms,washer_status,n,median) |>
    tidyr::pivot_wider(names_from=washer_status,values_from=c(n,median),names_sep="__")
  names(known) <- gsub(" ","_",names(known))
  known <- known |> mutate(shown=coalesce(n__Washer_listed>=minimum_group_n & n__Not_listed>=minimum_group_n,FALSE),
    difference_jpy=median__Washer_listed-median__Not_listed,
    difference_pct=100*(median__Washer_listed/median__Not_listed-1))
  shown <- known |> filter(shown) |> arrange(bedrooms,difference_jpy)
  if(!nrow(shown)) stop("No washer comparison cells meet the minimum sample size.")
  shown$label <- factor(shown$neighbourhood_cleansed,levels=unique(shown$neighbourhood_cleansed))
  chart <- ggplot(shown,aes(y=label)) +
    geom_segment(aes(x=median__Not_listed,xend=median__Washer_listed,yend=label),colour="#FDC567",linewidth=1) +
    geom_point(aes(x=median__Not_listed,colour="Not listed"),size=3) +
    geom_point(aes(x=median__Washer_listed,colour="Washer listed"),size=3) +
    geom_text(aes(x=median__Not_listed,label=paste0("n=",n__Not_listed)),vjust=1.9,size=2.7,colour=orange) +
    geom_text(aes(x=median__Washer_listed,label=paste0("n=",n__Washer_listed)),vjust=-.9,size=2.7,colour=teal) +
    facet_wrap(~bedrooms,scales="free_y",labeller=label_both) +
    scale_colour_manual(values=c("Not listed"=orange,"Washer listed"=teal),name=NULL) +
    scale_x_continuous(labels=scales::label_comma(),expand=expansion(mult=.18)) +
    labs(title="Washer records and median price within the same area and bedroom count",
      x="Median nightly price (JPY)",y=NULL,
      caption=paste0("Each endpoint needs n >= ",minimum_group_n,". Unknown amenity lists are reported separately. Descriptive association, not a washer premium.")) + b_theme()
  save_table(all_groups,"task07_all_groups");save_table(known,"task07_matched_cells")
  save_table(filter(all_groups,washer_status=="Unknown list" | is.na(bedrooms)),"task07_unknown")
  save_chart(chart,"task07",14,10)
  list(table=known,shown=shown,all_groups=all_groups,chart=chart,
    unknown=sum(is.na(base$has_washer)),bedroom_missing=sum(is.na(base$bedrooms)))
}
