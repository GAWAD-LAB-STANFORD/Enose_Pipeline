setwd("/oak/stanford/groups/cgawad/")
library(ggplot2)
library(dplyr)
args = commandArgs(trailingOnly=TRUE)
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/setup.R")
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/helper.R")
library(splines)
library(reshape2)
library(data.table)
nexpt = expt
expdat = read.csv(file = sprintf("%s/%s/allexp.csv", data_dir, nexpt))
expdat = expdat %>% arrange(grp, vial, sensor, sniff, osc) %>% 
  group_by(sniffid) %>% mutate(time1 = time - min(time))

# Normalize per sensor
sensortop = expdat %>%  group_by(sample, sensor) %>% summarise(maxval = max(Res))
expdat = expdat %>% inner_join(sensortop) %>% group_by(sample, sensor) %>%
  mutate(normres_sens = Res/maxval)

# Normalise per grp and sensor
expdat = expdat %>% group_by(vial, grp, sensor) %>%
  mutate(normres_grpsens = Res/max(Res[sniff==1]))

write.csv(expdat, 
          file= sprintf("%s/%s/allexp.csv", data_dir, nexpt),
          quote=F, row.names = F)


 # # Comparative plots
# expdat1 = read.csv(file = sprintf("%s/%s/allexp.csv", data_dir, expt_1))
# expdat = rbind(expdat %>% mutate(dt = "sep14"),
#                expdat1 %>% mutate(dt = "sep15"))
# # No normalization
# expdat = expdat %>% group_by(sample, sensor) %>% mutate(normres_scale = Res/max(Res))
# expdat$sampdt = paste(expdat$sample, expdat$dt, sep="_")
# 
# expdat %>% filter(sample != "labair", sniff > 2) %>%
#   ggplot(aes(x=time1, y=normres_scale, group=sniffid, color=as.factor(sample))) + geom_line() + 
#   scale_color_manual(name="",values=c("darkred", "darkblue", "orange")) +
#   facet_grid(sensor~sampdt)
# ggsave("Dev/Enose/figs/Tracings_Sep14_15_nonorm.png", width=9, height=6, dpi=300)
# 
# expdat %>% filter(sample != "labair", sniff > 2) %>%
#   ggplot(aes(x=time1, y=normres_sens, group=sniffid, color=as.factor(sample))) + geom_line() + 
#   scale_color_manual(name="",values=c("darkred", "darkblue", "orange")) +
#   facet_grid(sensor~sampdt)
# ggsave("Dev/Enose/figs/Tracings_Sep14_15_sensnorm.png", width=9, height=6, dpi=300)
# 
# expdat %>% filter(sample != "labair", sniff > 2) %>%
#   ggplot(aes(x=time1, y=normres_grpsens, group=sniffid, color=as.factor(sample))) + geom_line() + 
#   scale_color_manual(name="",values=c("darkred", "darkblue", "orange")) +
#   facet_grid(sensor~sampdt)
# ggsave("Dev/Enose/figs/Tracings_Sep14_15_grpsensnorm.png", width=9, height=6, dpi=300)

# write.csv(expdat %>% filter(dt=="sep15"), 
#           file= sprintf("%s/%s/allexp.csv", data_dir, expt_1),
#           quote=F, row.names = F)
