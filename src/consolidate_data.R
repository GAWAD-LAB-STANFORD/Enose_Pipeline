setwd("/oak/stanford/groups/cgawad/")
library(ggplot2)
library(dplyr)
library(reshape2)
args = commandArgs(trailingOnly=TRUE)
source("Scripts/Enose/src/setup.R")
source("Scripts/Enose/src/helper.R")


cexpt = expt
HTP = TRUE # Should in-vial relative humidity, temperature and pressure be included as features

files = list.files(sprintf("%s/%s/Trimmed", data_dir, cexpt))
files = files[grepl(".txt$", files)]
experiments = apply(expand.grid(samples, sensors), 1, function(x) 
  paste(x[1], x[2], sep="_"))
qdat = GetQDat(data_dir, cexpt)
GetSniffs = function(v){
  
  vlevels = unique(v)
  ncyc = 0
  vruns = rle(v)
  nruns = length(vruns$lengths)
  
  accl = vector()
  accv = vector()
  cyc_start = 1
  sniffs = rep(0, length(v))
  for(j in 1:nruns){
    
    accl = c(accl, vruns$lengths[j])
    accv = c(accv, vruns$values[j])
    if (all(vlevels %in% accv)) {
      ncyc = ncyc + 1
      cyc_end = cyc_start+sum(accl)-1
      #print (c(ncyc, cyc_start, cyc_end))
      sniffs[cyc_start:cyc_end] = ncyc
      cyc_start = cyc_end + 1
      accl = vector()
      accv = vector()
      
    }
  }
  sniffs
}
print (samples)
print (sensors)
expdat = list()
ix = 0
for(i in 1:length(sensors)){
  for(j in 1:length(samples)){
    ix = ix + 1
    print(ix)
    experiment = paste(samples[j], sensors[i], sep="_")
    print (experiment)
    fileset = files[grepl(experiment, files)]
    dat = list()
    for(k in 1:length(fileset)){
      
      fn = sprintf("%s/%s/Trimmed/%s",data_dir, cexpt,fileset[k])
      d = read.table(fn, stringsAsFactors = F)
      d = d[-c(1,2), ]
      if (nrow(d)==0) {next}
      colnames(d) = c("Time", "Res", "V")
      d$grp = substr(fileset[k], 16, 21)
      vruns = rle(d$V)
      d$osc = do.call(c, lapply(1:length(vruns$lengths), function(x) rep(x, vruns$lengths[x])))
      d$sniff = GetSniffs(d$V)
      vial_first = regexpr("vial[1-8]", fn)[1]
      d$vial = substring(fn, vial_first, vial_first+4)
      date_first = regexpr("EVA_", fn)[1]+4
      d$date = substring(fn, date_first, date_first+9)
      d = within(d, {
        Time = as.numeric(Time)
        Res = as.numeric(Res)
        V = as.numeric(V)
        time = Time - min(Time)
      })
      dat[[k]] = d
    }
    dsup = do.call(rbind, dat)
    dsup$sample = samples[j]
    dsup$sensor = sensors[i]
    expdat[[ix]] = dsup
  }
}
expdat = do.call(rbind, expdat)
expdat = expdat %>% group_by(grp, vial, sensor) %>% 
  mutate(sniffid = sprintf("%s_%s_%s_%d", grp[1], vial[1], sensor[1], sniff))
expdat = expdat %>% group_by(sample, sensor, grp) %>%
  mutate(normres = Res/max(Res))

start_time = args[2]
stop_time = args[3]
k = expdat %>% group_by(vial, grp) %>% summarise(first = min(Time), last=max(Time), duration = (last-first)/(1000*60)) %>% 
  arrange(first) %>% ungroup() %>% mutate(expt_time = cumsum(duration))
upper = which(k$expt_time >= as.numeric(stop_time))
lower = which(k$expt_time <= as.numeric(start_time))
if (length(upper)==0) {upper=nrow(k)} else {upper = min(upper)}
if (length(lower)==0) {lower=0} else {lower = max(lower)}
k = k[lower:upper,]

expdat = expdat %>% filter(grp %in% k$grp)

write.csv(expdat, 
          file= sprintf("%s/%s/allexp.csv", data_dir, cexpt),
          quote=F, row.names = F)



