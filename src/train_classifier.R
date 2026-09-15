setwd("/oak/stanford/groups/cgawad")
args = commandArgs(trailingOnly=TRUE)
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/helper.R")
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/setup.R")
library(dplyr)
library(ROCR)
library(caret)
library(xgboost)

fn= sprintf("%s/%s/feats_%s.csv", data_dir, expt, var_to_featurise)

feats = GetFeats(fn, expt=expt)
rx = paste(sensors, collapse="|")
# Check if samle sheet has label definition
if ("label" %in% colnames(ss_dat)) {
  z = ss_dat %>% filter(!is.na(label)) %>% select(Vial_Position, label) %>%
    mutate(vial = paste("vial", "Vial_Position", sep="")) %>% 
    select(vial, label)
  feats = feats %>% inner_join(z)
  
} else {
  feats = feats %>% filter(grepl("^Control", sample) | grepl("^Bacter", sample))
  feats$label = sapply(feats$sample, function(x) ifelse(grepl("^Control", x), "Control", "Bacteria"))
}

feats = feats %>% select(c(colnames(feats)[grepl(rx, colnames(feats))], "label"))
nfolds = as.numeric(args[2])
folds <- createFolds(factor(feats$label), k = nfolds)

mod_list = list()
for(j in 1:length(folds)){
  print(sprintf("CV iteration %d", j))
  test = feats[folds[[j]], ]
  train = feats[unlist(folds[-j]),]
  mod_list[[j]] = XGBoostPerformance(train, test)
}

# AUC mean and SE
auc_mean = mean(sapply(mod_list, function(x) x$auc))
auc_se = sd(sapply(mod_list, function(x) x$auc))/sqrt(nfolds)
bestfoldix = which.max(sapply(mod_list, function(x) x$auc))
aucdf = data.frame(auc_mean=auc_mean, auc_se = auc_se)
print(auc_mean)
print(bestfoldix)

jpeg(sprintf("%s/%s/figs/auroc_train.jpg", data_dir, expt))
plot(mod_list[[bestfoldix]]$rocurve)
dev.off()
model = XGBoostPerformance(feats, test=NA)
saveRDS(model, file=sprintf("%s/%s/model/xboost_class_%s", data_dir, expt, paste(unique(feats$label), collapse="_")))
write.csv(file=sprintf("%s/%s/model/xboost_class_%s.csv", data_dir, expt, paste(unique(feats$label), collapse="_")), aucdf)
