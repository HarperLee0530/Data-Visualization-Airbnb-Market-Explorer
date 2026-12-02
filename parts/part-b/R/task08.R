# High price is defined in the whole positive-priced comparable sample BEFORE
# model filtering. Strictly above Q75; all ties at the cutoff stay outside.
run_task08 <- function(base, minimum_area_n=20L) {
  cutoff <- q(base$price_local,.75)
  complete <- base |> filter(!is.na(area_id),!is.na(bedrooms),!is.na(has_kitchen),
                             !is.na(has_washer),!is.na(host_id)) |>
    mutate(high=as.numeric(price_local>cutoff))
  support <- complete |> group_by(area_id,neighbourhood_cleansed) |>
    summarise(n=n(),high=sum(high),kitchen_yes=sum(has_kitchen),washer_yes=sum(has_washer),.groups="drop") |>
    mutate(in_model=n>=minimum_area_n & high>=5 & n-high>=5)
  d <- complete |> filter(area_id %in% support$area_id[support$in_model]) |>
    mutate(area=factor(neighbourhood_cleansed),kitchen=as.numeric(has_kitchen),washer=as.numeric(has_washer),
           bedroom=as.numeric(bedrooms))
  reference <- names(sort(table(d$area),decreasing=TRUE))[1]
  d$area <- relevel(d$area,ref=reference)
  fit <- glm(high~area+bedroom+kitchen+washer,data=d,family=binomial(),x=TRUE,y=TRUE)
  stopifnot(fit$converged,fit$rank==ncol(fit$x),all(is.finite(coef(fit))))
  X <- fit$x; mu <- fitted(fit); n <- nrow(X); k <- ncol(X)
  score <- rowsum(X*(d$high-mu),d$host_id); g <- nrow(score)
  bread <- chol2inv(chol(crossprod(X*sqrt(mu*(1-mu)))))
  vc <- (g/(g-1))*((n-1)/(n-k))*tcrossprod(bread%*%t(score))
  contrast <- function(a,b,label,comparison) {
    design <- function(z) model.matrix(delete.response(terms(fit)),z,contrasts.arg=fit$contrasts)
    A<-design(a); B<-design(b); pa<-plogis(A%*%coef(fit)); pb<-plogis(B%*%coef(fit))
    grad<-colMeans(B*as.vector(pb*(1-pb))-A*as.vector(pa*(1-pa)))
    est<-100*mean(pb-pa);se<-100*sqrt(drop(t(grad)%*%vc%*%grad));margin<-qt(.975,g-1)*se
    data.frame(condition=label,comparison=comparison,n_standardized=nrow(a),estimate=est,
               lo95=est-margin,hi95=est+margin)
  }
  # Amenity contrasts use areas with at least five observed listings of each
  # status. Bedrooms compare only 0 with 1, within areas supporting both.
  contrasts <- list()
  for(v in c("kitchen","washer")) {
    ids <- d |> group_by(area) |> summarise(yes=sum(.data[[v]]==1),no=sum(.data[[v]]==0),.groups="drop") |>
      filter(yes>=5,no>=5) |> pull(area)
    a<-d[d$area %in% ids,];b<-a;a[[v]]<-0;b[[v]]<-1
    contrasts[[v]]<-contrast(a,b,if(v=="kitchen") "Kitchen listed" else "Washer listed","Listed versus not listed")
  }
  ids <- d |> group_by(area) |> summarise(zero=sum(bedroom==0),one=sum(bedroom==1),.groups="drop") |>
    filter(zero>=5,one>=5) |> pull(area)
  a<-d[d$area %in% ids & d$bedroom %in% c(0,1),];b<-a;a$bedroom<-0;b$bedroom<-1
  contrasts$bedroom<-contrast(a,b,"One bedroom","1 versus 0 bedrooms")
  for(area in setdiff(levels(d$area),reference)) {
    a<-d;b<-d;a$area<-factor(reference,levels=levels(d$area));b$area<-factor(area,levels=levels(d$area))
    contrasts[[paste0("area_",area)]]<-contrast(a,b,area,paste0("Area versus ",reference))
  }
  estimates <- bind_rows(contrasts) |> mutate(group=if_else(grepl("^Area",comparison),"Neighbourhood","Amenities / bedrooms"))
  estimates$condition <- factor(estimates$condition,levels=estimates$condition[order(estimates$estimate)])
  chart <- ggplot(estimates,aes(estimate,condition)) +
    geom_vline(xintercept=0,linetype="dashed",colour="#2E5D87") +
    geom_segment(aes(x=lo95,xend=hi95,yend=condition),linewidth=1,colour="#FDC567") +
    geom_point(aes(colour=group),size=3) +
    scale_colour_manual(values=c("Neighbourhood"="#4F93C2","Amenities / bedrooms"="#EF6F6C"),guide="none") + facet_grid(group~.,scales="free_y",space="free_y",labeller=label_wrap_gen(width=14)) +
    labs(title="Conditions associated with a high nightly price",x="Adjusted probability difference (percentage points)",y=NULL,
      caption=paste0("High price > JPY ",cutoff,". Areas versus ",reference,"; amenities: listed vs not listed; bedrooms: 1 vs 0.\n95% host-clustered intervals; model-based associations. Contrast populations differ; see CSV.")) + b_theme() +
    theme(strip.text.y=element_text(angle=0,size=10))
  diagnostic <- data.frame(base_n=nrow(base),q75=cutoff,ties_at_q75=sum(base$price_local==cutoff),
    high_n=sum(base$price_local>cutoff),complete_n=nrow(complete),fit_n=nrow(d),hosts=g,
    areas=nlevels(d$area),reference_area=reference,converged=fit$converged,rank=fit$rank)
  save_table(estimates,"task08_adjusted_associations");save_table(diagnostic,"task08_diagnostics")
  save_table(support,"task08_area_support");save_chart(chart,"task08",12,10)
  list(table=estimates,diagnostics=diagnostic,chart=chart)
}
