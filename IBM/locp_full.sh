#!/bin/bash
#
#SBATCH --job-name=Enose
#SBATCH --mem=8GB
#SBATCH --time=6:00:00
#SBATCH --cpus-per-task=2
#SBATCH --partition=cgawad
#SBATCH --error=/oak/stanford/groups/cgawad/Enose/Sherlock_Run_log/%A_%x.err
#SBATCH --output=/oak/stanford/groups/cgawad/Enose/Sherlock_Run_log/%A_%x.out

# Disabled copy over function #
# Copy over the raw data from the given to the target location
# Run the two (modified) pre-processing scripts written by IBM

echo "Enose analysis start $(date)"
echo "Setting reference directory $(date)"
BASEDIR="/oak/stanford/groups/cgawad/Scripts/Enose/"
SAMPLE=$1
shift
# Proportion of total time to truncate the data at (the res-time data will be truncated to the nearest run)
BASE_DATA_DIR="/oak/stanford/groups/cgawad/Enose/${SAMPLE}"
cd $BASE_DATA_DIR
cp *.csv SampleSheet.csv
echo "Backup raw data"
if [ ! -d "raw_data" ]; then
    mkdir raw_data
    mv homing/ raw_data/
    mv EVA* raw_data/
    cp SampleSheet.csv raw_data/
fi
echo "Now use data in folder directory to run script"
RESULTS_DIR="$(date '+%Y-%m-%d-%H-%M-%S')_Results"
cp -r ./raw_data/homing/ ./
cp ./raw_data/EVA* ./
cp ./raw_data/*SampleSheet.csv ./SampleSheet.csv
FULL="${BASE_DATA_DIR}/Full"
TRIMMED="${BASE_DATA_DIR}/Trimmed"
BME="${BASE_DATA_DIR}/BME"
ERROR="${BASE_DATA_DIR}/Error"
FIGS="${BASE_DATA_DIR}/figs"
echo "Result folder: $SAMPLE in $RESULTS_DIR"

res="abs"
START_TIME=0
STOP_TIME=10000
while getopts sl:u: flag
do
    case $flag in
        s) res="scaled"
           ;;
        l) START_TIME="$OPTARG"
           ;;
        u) STOP_TIME="$OPTARG"
           ;;
    esac
done
echo "Resistance trace curve mode: $res"
echo "start time: $START_TIME"
echo "stop time:  $STOP_TIME"
echo "Make result directories"
mkdir $BASE_DATA_DIR/Full
mkdir $BASE_DATA_DIR/Trimmed
mkdir $BASE_DATA_DIR/BME
mkdir $BASE_DATA_DIR/Error
mkdir $BASE_DATA_DIR/figs

###IBM script###
echo "Start IBM script $(date)"

# Load python modules
ml python/3.6.1
ml py-scipystack/1.0_py36
# Make food dict
SSNAME="${BASE_DATA_DIR}/SampleSheet.csv"
python3 ${BASEDIR}/IBM/make_food_dict.py $SSNAME
echo "Define the location of raw data in the rename script"
# Note: the substitute arguments for sed are separated by % instead of the usual /
sed "/^PATH /s%=.*$%= r'${BASE_DATA_DIR}'%" ${BASEDIR}/IBM/rename_filenames_without_label.py > rename.py
# Rename log files to reflect the true labels
# Renaming raw data files
python3 -u rename.py
# Edit unbundling script to include correct directories for trimmed, error data etc

echo "Now unbundling raw data..."
sed "/^ROOT_PATH /s%=.*$%= r'${BASE_DATA_DIR}'%" ${BASEDIR}/IBM/raw-data-processing.py > raw.py
sed "/^PATH_OUT_MOS_DATA /s%=.*$%= r'${FULL}'%; /^PATH_OUT_TRIM /s%=.*$%= r'${TRIMMED}'%; 
     /^PATH_OUT_BME_DATA /s%=.*$%= r'${BME}'%; /^PATH_OUT_ERROR /s%=.*$%= r'${ERROR}'%;" raw.py > raw.fixed.py
python3 -u raw.fixed.py
echo "Done IBM script $(date)"


###SRC script###
echo "Start SRC $(date)"
echo "Start consolidating data $(date)"
ml R/4.0.2
Rscript ${BASEDIR}/src/consolidate_data.R $SAMPLE $START_TIME $STOP_TIME
echo "Done consolidating data $(date)"
sleep 20
echo "Start normalizing data $(date)"
Rscript ${BASEDIR}/src/normalize.R $SAMPLE $START_TIME $STOP_TIME
echo "Done normalizing data $(date)"
sleep 20
echo "Start trace.R $(date)"
Rscript ${BASEDIR}/src/trace.R $SAMPLE $res $START_TIME $STOP_TIME
echo "Done trace.R $(date)"
echo "Done SRC $(date)"

mkdir $RESULTS_DIR
mv Full $RESULTS_DIR/Full
mv Trimmed $RESULTS_DIR/Trimmed
mv BME $RESULTS_DIR/BME
mv Error $RESULTS_DIR/Error
mv figs $RESULTS_DIR/figs
mv allexp.csv $RESULTS_DIR/allexp.csv
mv SampleSheet.csv $RESULTS_DIR/SampleSheet.csv
rm -r __pycache__
rm rename.py raw.py raw.fixed.py food_dict.py SampleSheet.csv
rm -r homing/ 
rm EVA*

# Run feature generation, PCA plots and model training
mkdir $RESULTS_DIR/model
Rscript ${BASEDIR}/src/feats.R $SAMPLE/$RESULTS_DIR
echo "Done feats.R $(date)"
Rscript ${BASEDIR}/src/pcaplots.R $SAMPLE/$RESULTS_DIR                            
echo "Done pcaplots.R $(date)"
Rscript ${BASEDIR}/src/train_classifier.R $SAMPLE/$RESULTS_DIR 5
echo "Done train_classifier.R $(date)"

echo "Enose analysis done $(date)"
