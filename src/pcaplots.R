setwd("/oak/stanford/groups/cgawad")
args = commandArgs(trailingOnly=TRUE)
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/helper.R")
source("/oak/stanford/groups/cgawad/Scripts/Enose/src/setup.R")

library(dplyr)
library(ggsci)
library(ggplot2)
library(scatterplot3d)

fn= sprintf("%s/%s/feats_%s.csv", data_dir, expt, var_to_featurise)
feats = GetFeats(fn, expt=expt)
featsmat = feats[, -c(1:4, which(colnames(feats)=="sample"))]
featsmat = as.matrix(featsmat)
featsmat = scale(featsmat, scale=F)

dec = svd(featsmat)

# screeplot
scree = dec$d^2/sum(dec$d^2)
screedf = data.frame(pcnum = 1:length(scree), propvar = scree)
ggplot(screedf[1:20,], aes(x = pcnum, y = propvar)) + geom_bar(stat="identity") + xlab("Number of principal components") +
  ylab("Proportion of variance explained")
ggsave(file=sprintf("%s/%s/figs/pca_scree.png", data_dir, expt))

numpcs = 3
pcs = featsmat %*% dec$v[, 1:numpcs]
dfpcs = data.frame(PC1=pcs[,1], PC2=pcs[,2], PC3 = pcs[,3])
dfpcs$vial = feats$vial
dfpcs$sample = feats$sample
ggplot(dfpcs, aes(x=PC1, y=PC2, col=vial)) + geom_point() + scale_color_nejm()
ggsave(file=sprintf("%s/%s/figs/pca_vial.png", data_dir, expt))
p = ggplot(dfpcs, aes(x=PC1, y=PC2, col=sample)) + geom_point() + scale_color_nejm()
ggsave(file=sprintf("%s/%s/figs/pca_sample.png", data_dir, expt))

def_col = pal_nejm("default")(8)
vialno = as.numeric(as.factor(dfpcs$vial))

jpeg(sprintf("%s/%s/figs/pca_3d_scatter.jpg", data_dir, expt))
scatterplot3d(dfpcs[, 1:3], color = def_col[vialno], pch=16)
legend("top", horiz=T,legend = paste('Vials', 1:8), col =  pal_nejm("default")(8), pch = 16, bty="n")
dev.off()
