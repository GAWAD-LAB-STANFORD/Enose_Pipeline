setwd("/oak/stanford/groups/cgawad/")
library(ggplot2)
library(dplyr)
args = commandArgs(trailingOnly=TRUE)
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/setup.R")
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/helper.R")
library(splines)
library(reshape2)
library(data.table)
nexpt = expt # name of the sample folder
expdat = read.csv(file = sprintf("%s/%s/allexp.csv", data_dir, nexpt))
expdat = expdat %>% arrange(grp, vial, sensor, sniff, osc) %>% 
  group_by(sniffid) %>% mutate(time1 = time - min(time))

# Normalize per sensor
sensortop = expdat %>%  group_by(sample, sensor) %>% summarise(maxval = max(Res)) 
expdat = expdat %>% inner_join(sensortop) %>% group_by(sample, sensor) %>%
  mutate(normres_sens = Res/maxval)

# Normalise per grp and sensor, using sniff 1 to scale values
expdat = expdat %>% group_by(vial, grp, sensor) %>%
  mutate(normres_grpsens = Res/max(Res[sniff==1]))

write.csv(expdat, 
          file= sprintf("%s/%s/allexp.csv", data_dir, nexpt),
          quote=F, row.names = F)


