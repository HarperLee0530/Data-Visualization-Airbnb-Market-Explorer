# Chinese presentation only. Read existing results; do not rewrite English assets.
source('R/common.R',local=TRUE,encoding='UTF-8')
area_names_zh <- c(
 'Edogawa Ku'='江户川区','Mizuho Machi'='瑞穗町','Katsushika Ku'='葛饰区',
 'Shinagawa Ku'='品川区','Koto Ku'='江东区','Hinode Machi'='日之出町',
 'Higashiyamato Shi'='东大和市','Chiyoda Ku'='千代田区','Minato Ku'='港区',
 'Komae Shi'='狛江市','Chuo Ku'='中央区','Fussa Shi'='福生市','Bunkyo Ku'='文京区',
 'Shinjuku Ku'='新宿区','Adachi Ku'='足立区','Sumida Ku'='墨田区','Nerima Ku'='练马区',
 'Taito Ku'='台东区','Kodaira Shi'='小平市','Koganei Shi'='小金井市',
 'Higashimurayama Shi'='东村山市','Hino Shi'='日野市','Kunitachi Shi'='国立市',
 'Kokubunji Shi'='国分寺市','Miyake Mura'='三宅村','Kozushima Mura'='神津岛村',
 'Itabashi Ku'='板桥区','Setagaya Ku'='世田谷区','Oshima Machi'='大岛町',
 'Ota Ku'='大田区','Nakano Ku'='中野区','Niijima Mura'='新岛村',
 'Shibuya Ku'='涩谷区','Toshima Mura'='利岛村','Toshima Ku'='丰岛区',
 'Mikurajima Mura'='御藏岛村','Aogashima Mura'='青岛村','Chofu Shi'='调布市',
 'Suginami Ku'='杉并区','Tama Shi'='多摩市','Hachijo Machi'='八丈町',
 'Akishima Shi'='昭岛市','Arakawa Ku'='荒川区','Machida Shi'='町田市',
 'Nishitokyo Shi'='西东京市','Meguro Ku'='目黑区','Hinohara Mura'='桧原村',
 'Hamura Shi'='羽村市','Fuchu Shi'='府中市','Ogasawara Mura'='小笠原村',
 'Kita Ku'='北区','Tachikawa Shi'='立川市','Hachioji Shi'='八王子市',
 'Higashikurume Shi'='东久留米市','Mitaka Shi'='三鹰市','Kiyose Shi'='清濑市',
 'Okutama Machi'='奥多摩町','Musashino Shi'='武藏野市',
 'Musashimurayama Shi'='武藏村山市','Ome Shi'='青梅市','Inagi Shi'='稻城市',
 'Akiruno Shi'='秋留野市')
area_zh <- function(x) {
  out <- unname(area_names_zh[as.character(x)])
  ifelse(is.na(out),as.character(x),out)
}
condition_zh <- function(x) {
  x <- area_zh(x)
  dplyr::recode(x,'Kitchen listed'='记录有厨房','Washer listed'='记录有洗衣机','One bedroom'='1 间卧室')
}
table_zh <- function(x) {
  for (nm in intersect(c('neighbourhood','neighbourhood_cleansed'),names(x))) x[[nm]] <- area_zh(x[[nm]])
  if ('condition' %in% names(x)) x$condition <- condition_zh(x$condition)
  if ('comparison' %in% names(x)) {
    x$comparison <- vapply(x$comparison,function(v) {
      if(grepl('^Area versus ',v)) return(paste0('地区相对于',area_zh(sub('^Area versus ','',v))))
      if(v=='Listed versus not listed') return('记录有与未列出相比')
      if(v=='1 versus 0 bedrooms') return('1 间与 0 间卧室相比')
      v
    },character(1))
  }
  if ('equipment' %in% names(x)) x$equipment <- dplyr::recode(x$equipment,
    'K+ W+'='厨房和洗衣机均列出','K+ W-'='仅列出厨房',
    'K- W+'='仅列出洗衣机','K- W-'='两者均未列出','Unknown'='设备记录未知')
  if ('shown' %in% names(x)) x$shown <- ifelse(x$shown,'是','否')
  headers <- c(neighbourhood='地区',neighbourhood_cleansed='地区',area_id='地区编码',
    bedroom_key='卧室数',bedrooms='卧室数',equipment='设备记录类别',n='样本量',median='中位数（日元）',
    shown='达到展示门槛',n__Not_listed='未列出洗衣机：样本量',n__Washer_listed='记录有洗衣机：样本量',
    median__Not_listed='未列出洗衣机：中位数',median__Washer_listed='记录有洗衣机：中位数',
    difference_jpy='中位数差（日元）',difference_pct='中位数差（%）',condition='条件',
    comparison='比较方式',n_standardized='标准化样本量',estimate='概率差（百分点）',
    lo95='95% 区间下限',hi95='95% 区间上限')
  for(i in seq_along(x)) if(names(x)[i] %in% names(headers)) names(x)[i] <- headers[names(x)[i]]
  knitr::kable(x,format='html',row.names=FALSE,digits=2)
}
cn_theme <- function() b_theme() + theme(text=element_text(family='Microsoft YaHei'))
cn_paired <- function(w,minimum_n=5) {
  w <- w |> arrange(bedrooms,difference_jpy)
  w$label <- factor(area_zh(w$neighbourhood_cleansed),levels=area_zh(unique(w$neighbourhood_cleansed)))
  ggplot(w,aes(y=label)) +
    geom_segment(aes(x=median__Not_listed,xend=median__Washer_listed,yend=label),colour='#FDC567',linewidth=1) +
    geom_point(aes(x=median__Not_listed,colour='未列出洗衣机'),size=3) +
    geom_point(aes(x=median__Washer_listed,colour='记录有洗衣机'),size=3) +
    geom_text(aes(x=median__Not_listed,label=paste0('n=',n__Not_listed)),vjust=1.9,size=2.7,colour=orange) +
    geom_text(aes(x=median__Washer_listed,label=paste0('n=',n__Washer_listed)),vjust=-.9,size=2.7,colour=teal) +
    facet_wrap(~bedrooms,scales='free_y',labeller=as_labeller(function(x) paste0('卧室数：',x))) +
    scale_colour_manual(values=c('未列出洗衣机'=orange,'记录有洗衣机'=teal),name=NULL) +
    scale_x_continuous(labels=scales::label_comma(),expand=expansion(mult=.18)) +
    labs(title='同一地区、相同卧室数下的洗衣机记录与价格中位数',
      x='每晚挂牌价格中位数（日元）',y=NULL,
      caption=paste0('每个端点均要求 n ≥ ',minimum_n,'。设备记录未知者单独报告。描述性关联，不代表洗衣机溢价。')) + cn_theme()
}
cn_difference <- function(w) {
  d <- w |> mutate(cell=paste0(area_zh(neighbourhood_cleansed),'｜',bedrooms,' 间卧室'),
    direction=if_else(difference_jpy>=0,'记录有洗衣机组更高或相等','记录有洗衣机组更低')) |> arrange(difference_jpy)
  d$cell <- factor(d$cell,levels=d$cell)
  ggplot(d,aes(x=difference_jpy,y=cell,fill=direction)) + geom_col(width=.65) +
    geom_vline(xintercept=0,colour='#2E5D87',linewidth=.5) +
    geom_text(aes(label=sprintf('%+.0f',difference_jpy),hjust=ifelse(difference_jpy>=0,-.12,1.12)),colour='#2E5D87',size=3) +
    scale_fill_manual(values=c('记录有洗衣机组更高或相等'='#83C7DC','记录有洗衣机组更低'='#F8924C'),name=NULL) +
    scale_x_continuous(labels=scales::label_comma(),expand=expansion(mult=.18)) +
    labs(title='同类房源内：洗衣机记录对应的价格中位数差',
      subtitle='差值 = 记录有洗衣机组中位数 − 未列出洗衣机组中位数',
      x='每晚挂牌价格中位数差（日元）',y=NULL,
      caption='同一地区、相同卧室数；每组均要求 n ≥ 5。描述性差异，不代表因果效应。') + cn_theme()
}
cn_adjusted <- function(e,m) {
  e$condition <- factor(condition_zh(e$condition),levels=condition_zh(e$condition[order(e$estimate)]))
  e$group <- factor(e$group,levels=c('Amenities / bedrooms','Neighbourhood'),labels=c('设施 / 卧室数','地区'))
  ggplot(e,aes(estimate,condition)) +
    geom_vline(xintercept=0,linetype='dashed',colour='#2E5D87') +
    geom_segment(aes(x=lo95,xend=hi95,yend=condition),linewidth=1,colour='#FDC567') +
    geom_point(colour=teal,size=3) + facet_grid(group~.,scales='free_y',space='free_y') +
    labs(title='哪些条件与较高的每晚价格相关？',x='调整后的概率差（百分点）',y=NULL,
      caption=paste0('高价 > ',format(m$q75,big.mark=','),' 日元。地区相对于',area_zh(m$reference_area),
        '；设施：记录有与未列出相比；卧室数：1 间与 0 间相比。\n按房东聚类的 95% 区间；模型关联。不同条件的标准化样本不同。')) +
    cn_theme() + theme(strip.text.y=element_text(angle=0,size=10))
}
cn_share <- function(h,m) {
  h <- h |> arrange(share,neighbourhood_cleansed)
  h$label <- factor(area_zh(h$neighbourhood_cleansed),levels=area_zh(h$neighbourhood_cleansed))
  overall <- sum(h$high)/sum(h$n)
  ggplot(h,aes(x=share,y=label)) + geom_col(fill='#83C7DC',width=.65) +
    geom_vline(xintercept=overall,linetype='dashed',colour='#EF6F6C') +
    geom_text(aes(label=paste0(scales::percent(share,accuracy=.1),' (',high,'/',n,')')),
      hjust=-.12,size=3.4,colour='#2E5D87') +
    scale_x_continuous(limits=c(0,1),breaks=seq(0,1,.2),labels=scales::label_percent(),expand=expansion(mult=c(0,.02))) +
    labs(title='各地区观测到的高价房源占比',
      subtitle=paste0('同一模型样本：n=',m$fit_n,'｜高价 > ',m$q75,' 日元'),
      x='观测到的高价房源占比',y=NULL,
      caption=paste0('标签：占比（高价房源数 / 总房源数）。\n虚线：模型样本整体占比 = ',scales::percent(overall,accuracy=.1),'。未经调整的描述性比例。')) + cn_theme()
}
