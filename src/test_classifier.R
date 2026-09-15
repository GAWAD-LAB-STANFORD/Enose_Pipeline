setwd("/oak/stanford/groups/cgawad")
args = commandArgs(trailingOnly=TRUE)
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/helper.R")
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/setup.R")
library(dplyr)
library(ROCR)
library(caret)
library(xgboost)

fn= sprintf("%s/%s/feats_%s.csv", data_dir, args[2], var_to_featurise)
feats = GetFeats(fn)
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

model = readRDS(sprintf("%s/%s/model/xboost_class_Control_Bacteria", data_dir, expt))
p = predict(model ,feats, type="prob")
pred = prediction(p[,2], feats$label)
auc_ROCR <- performance(pred, measure = "auc")
rocurve = performance(pred, "tpr", "fpr")
prcurve = performance(pred, "prec", "rec")
auc = auc_ROCR@y.values[[1]]


jpeg(sprintf("%s/%s/figs/auroc_test.jpg", data_dir, expt))
plot(rocurve)
text(x=0.55, 0.4, sprintf("AUROC: %.2f", auc))
dev.off()
