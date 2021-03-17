# Experimental setup

data_dir = "/oak/stanford/groups/cgawad/Enose"
distmat_dir = "distmats"


#########################################################################
expt = args[1]
##########################################################################

DESC_V = 100 # The value of V on the descending part of Res - time curve
SNIFF_LEN = 800
var_to_featurise = "normres_grpsens" # measurement that will be used for featurization
sample_sheet = "sample_sheet.csv"
# samples = c("labair",
#             "plasma",
#             "plasma_lobac",
#             "plasma_hibac")


################ Sample Sheet #############################
sample_sheet = paste(paste(data_dir, expt, sep="/"), "SampleSheet.csv", sep="/")
ss_dat = list()
start = 1e+5
con = file(sample_sheet, "r")
i = 0
while ( TRUE ) {
  i = i + 1
  line = readLines(con, n = 1)
  if ( length(line) == 0 ) {
    break
  }
  if (any(grepl("\\[Data]", line))) {start = i}
  if (i > start){
    ss_dat[i - start] = strsplit(line, ",")
  }
  
}

close(con)
ss_dat = do.call(rbind, ss_dat)
colnames(ss_dat) = ss_dat[1,]
ss_dat = ss_dat[-1,]
ss_dat = data.frame(ss_dat)
samples = ss_dat$Sample_ID
# samples = c("labair", 
#             "Bacteria2",
#             "Normal3",
#             "Bacteria4",
#             "Normal5",
#             "Bacteria6",
#             "Normal7",
#             "Media")

# sensors = c("GGS1330",
#             "IBM_01",
#             "IBM_02",
#             "MICS2714",
#             "MICS5524",
#             "TGS2600",
#             "TGS2602",
#             "TGS2611",
#             "TGS2620",
#             "VOC_MF1")

sensors = colnames(ss_dat)[grepl("^Sensor_", colnames(ss_dat))]
sensors = gsub("^Sensor_", "", sensors)
