How to produce resitance time traces from an EVA dataset
--------------------------------------------------------

1. Please do not change the name of the data folder from EVA.

2. Upload EVA data to folder /oak/stanford/groups/cgawad/Enose/########

3. Fill the samplesheet.csv with correct expt information.

4. Run the script to obtain resistance curve. 
   a. The script is currently at /oak/stanford/groups/cgawad/Script/Enose/IBM.
      So you can submit using the following command:
        sbatch /oak/stanford/groups/cgawad/Script/Enose/IBM/locp.sh Data_Folder_Name            
      For example:
        sbatch /oak/stanford/groups/cgawad/Script/Enose/IBM/locp.sh 2021-02-02_142543_1air.2media.345bac3s9.678ctl3s4

5. Find results in Results folder inside Data folder 




