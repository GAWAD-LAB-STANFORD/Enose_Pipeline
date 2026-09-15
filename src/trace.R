setwd("/oak/stanford/groups/cgawad")
args = commandArgs(trailingOnly=TRUE)
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/helper.R")
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/setup.R")

library(splines)
library(reshape2)
library(data.table)
library(ggsci)
library(dplyr)
library(ggplot2)

print("reading dat")
expdat = read.csv(file = sprintf("%s/%s/allexp.csv", data_dir, expt))
print("read...")

start_time = args[3]
stop_time = args[4]

ssl = melt(ss_dat[,c("Vial_Position", colnames(ss_dat)[grepl(paste(sensors, collapse="|"), colnames(ss_dat))])], id.vars="Vial_Position")
ssl = ssl %>% filter(value==1) %>% mutate(variable = gsub("^Sensor_", "", variable), Vial_Position = paste("vial", Vial_Position, sep=""))
ed = expdat %>% inner_join(ssl, by=c("vial"="Vial_Position", "sensor"="variable"))

# The default scale for resistance is absolute scale
if (args[2]=="scaled") {
  yresp = "normres"
  yresp_lab = "Scaled resistance"
  fac_scale = "fixed"
}  else {
  yresp = "Res"
  yresp_lab = "Resistance"
  fac_scale = "free"
}

p=ed  %>% ggplot(aes(x=time1/1000, y=get(yresp), group=sniffid, col=factor(vial))) + geom_line() +
  xlab("Time (sec)") + ylab(yresp_lab
) + 
  facet_grid(sensor~sample, scales=fac_scale) + scale_color_nejm(name="Vial")
ts = gsub(" ", "_", Sys.time())
ggsave(file=sprintf("%s/%s/figs/trace_%s_start%s_stop%s.jpg", data_dir, expt, ts, start_time, stop_time), height=8, width=8)

