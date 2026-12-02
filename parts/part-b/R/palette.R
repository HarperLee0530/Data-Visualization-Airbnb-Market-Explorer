# Fixed, ordered bands: low = cool, high = warm. Missing values stay neutral.
part_b_palette <- c('#2E5D87','#4F93C2','#83C7DC','#C9EDE8',
                    '#FFF4D9','#FDC567','#F8924C','#EF6F6C')
price_cuts <- c(10000,12500,14000,15000,17500,20000,25000)
price_band_labels <- c('<10,000','10,000–12,500','12,500–14,000','14,000–15,000',
                       '15,000–17,500','17,500–20,000','20,000–25,000','≥25,000')
price_bands <- function(values) {
  out <- matrix(findInterval(as.vector(values),price_cuts)+1,
    nrow=nrow(values),ncol=ncol(values))
  out[is.na(values)] <- NA_real_
  out
}
band_colour_scale <- function() do.call(c,lapply(seq_along(part_b_palette),function(i)
  list(list((i-1)/8,part_b_palette[i]),list(i/8,part_b_palette[i]))))
