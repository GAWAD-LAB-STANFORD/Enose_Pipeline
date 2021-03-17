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

# Truncate to include on trunc_prop of total time
# First order all replicates by start time
k = expdat %>% group_by(vial, grp) %>% summarise(first = min(Time), last=max(Time)) %>% arrange(vial, first)
truncate_prop = args[3] # string
trunc_prop = as.numeric(truncate_prop) # proportion of experiment time from the start that needs to be retained
if (is.na(trunc_prop)) {print("Invalid value of proportion at which to truncate data..using 1 instead"); trunc_prop = 1}

k = k %>% ungroup() %>% mutate(run_interval = last - first)
k = k %>% group_by(vial) %>% mutate(cum_interval = cumsum(run_interval),
                                        trunc_time = max(cum_interval)*trunc_prop,
                                        trunc_grp = min(which(cum_interval >= trunc_time)),
                                        grpno = 1:n())

# Cut off at the first group where the cummulative run interval exceeds truncate_prop
k = k %>% filter(grpno <= trunc_grp)
expdat = expdat %>% filter(grp %in% k$grp)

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
print (ts)
print (class(ts))
ggsave(file=sprintf("%s/%s/figs/trace_%s_%s.jpg", data_dir, expt, ts, truncate_prop), height=8, width=8)

