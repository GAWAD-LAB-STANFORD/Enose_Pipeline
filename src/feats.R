setwd("/oak/stanford/groups/cgawad")
args = commandArgs(trailingOnly=TRUE)
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/helper.R")
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/setup.R")
library(ggplot2)
library(dplyr)
library(splines)
library(reshape2)
library(data.table)

fexpt = expt
expdat = read.csv(file = sprintf("%s/%s/allexp.csv", data_dir, fexpt))
feat_type = "old"
expdat = expdat %>% group_by(vial, sensor) %>% do(Impute(.))
ssl = melt(ss_dat[,c("Vial_Position", colnames(ss_dat)[grepl(paste(sensors, collapse="|"), colnames(ss_dat))])], id.vars="Vial_Position")
ssl = ssl %>% filter(value==1) %>% mutate(variable = gsub("^Sensor_", "", variable), Vial_Position = paste("vial", Vial_Position, sep=""))
expdat = expdat %>% inner_join(ssl, by=c("vial"="Vial_Position", "sensor"="variable"))

######### old features
if (feat_type=="old"){
  feats = expdat %>% group_by(sensor, vial, grp, sniff, osc) %>% do(FitSpline(.))
} else {
  feats = expdat %>% group_by(sensor, vial, grp, sniff, osc) %>% do(FitVAR(.))
}
feats = feats %>% group_by(grp, vial, sniff, sensor) %>% mutate(osc = osc - min(osc) + 1)
if (feat_type=="old"){
  featsw = feats %>% ungroup() %>% mutate(sensosc = paste(sensor, osc, sep="_")) %>%
    dplyr::select(grp, date, vial, sniff, sensosc, X1, X2, X3, X4, X5) %>% 
    arrange(grp, vial, sniff, sensosc)
  featsw = dcast(setDT(featsw), grp + date + vial + sniff ~ sensosc, value.var=c("X1", "X2", "X3", "X4", "X5"))
  featsfn = sprintf("%s/%s/feats_%s.csv", data_dir, fexpt, var_to_featurise)
} else {
  featsw = feats %>% ungroup() %>% mutate(sensosc = paste(sensor, osc, sep="_")) %>%
    dplyr::select(grp, date, vial, sniff, sensosc, X1, X2, X3) %>% 
    arrange(grp, vial, sniff, sensosc)
  featsw = dcast(setDT(featsw), grp + date + vial + sniff ~ sensosc, value.var=c("X1", "X2", "X3"))
  featsfn = sprintf("%s/%s/feats_new_%s.csv", data_dir, expt, var_to_featurise)

}
  
write.csv(featsw, file= featsfn, quote=F, row.names = F)

