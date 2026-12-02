# Shared definitions. Prices are nightly listing prices, not transactions.
library(dplyr)
library(ggplot2)
ink <- "#2E5D87"
teal <- "#83C7DC"
orange <- "#F8924C"
b_theme <- function() theme_minimal(base_size = 13) + theme(
  text = element_text(colour = ink), panel.grid.minor = element_blank(),
  plot.title = element_text(face = "bold"), legend.position = "bottom",
  plot.caption = element_text(hjust = 0, size = 10),
  axis.text = element_text(colour = ink), plot.margin = margin(10, 12, 10, 10))
q <- function(x, p) unname(quantile(x, p, type = 7))
save_table <- function(x, name) readr::write_csv(sf::st_drop_geometry(x),
  file.path("tables", paste0(name, ".csv")), na = "")
save_chart <- function(x, name, width = 13, height = 7.5) ggplot2::ggsave(
  file.path("figures", paste0(name, ".png")), x, width = width, height = height,
  dpi = 170, bg = "white", device = grDevices::png, type = "cairo")

# Crop the static map to ALL areas passing the display threshold, including
# Mitaka. Full geography and all 62 area rows remain available in the report.
map_frame <- function(geo, ids) {
  box <- sf::st_bbox(geo[geo$area_id %in% ids, ])
  box[c("xmin", "ymin")] <- box[c("xmin", "ymin")] - .025
  box[c("xmax", "ymax")] <- box[c("xmax", "ymax")] + .025
  box
}
map_palette <- c("#2E5D87","#4F93C2","#83C7DC","#C9EDE8","#FFF4D9","#FDC567","#F8924C","#EF6F6C")
map_breaks <- c(-Inf,12500,13500,14000,14500,15000,17000,19000,Inf)
map_labels <- c("< 12,500","12,500–13,500","13,500–14,000","14,000–14,500","14,500–15,000","15,000–17,000","17,000–19,000",">= 19,000")
draw_map <- function(geo, value, title, limits, box, money = FALSE) {
  geo$.price_band <- cut(geo[[value]], breaks=map_breaks, labels=map_labels, right=FALSE)
  ggplot(geo) + geom_sf(aes(fill=.price_band), colour="white", linewidth=.25) +
    scale_fill_manual(values=setNames(map_palette,map_labels), drop=FALSE,
      na.value="#B8BEC5", breaks=c(map_labels,NA), labels=c(map_labels,"n < 20 / no data"),
      name="Median JPY / night", guide=guide_legend(ncol=3,byrow=TRUE,title.position="top")) +
    coord_sf(xlim=box[c("xmin","xmax")],ylim=box[c("ymin","ymax")],expand=FALSE) +
    labs(title=title) + theme_void(base_size=12) +
    theme(plot.title=element_text(face="bold",colour=ink),legend.position="bottom",
          legend.text=element_text(size=8),legend.key.size=grid::unit(.28,"cm"))
}
