""" EVA raw data processing.

    Split raw data in separate files per sensor (each MOS and BME)
    Generate trimmed data (complete sequences only)
"""

import os
import re
import matplotlib.pyplot as plt
import sys

ROOT_PATH = r'/Users/luisa/DATAPROCESSING/StanfordData'
PATH_OUT_MOS_DATA = ROOT_PATH + r'/Full runs (raw data)'
PATH_OUT_TRIM = ROOT_PATH + r'/Trimmed data'
PATH_OUT_BME_DATA = ROOT_PATH + r'/BME (data)'
PATH_OUT_ERROR = ROOT_PATH + r'/Error logs'

EXTENSION = 'log'                   # type of file to be processed
UPPERTHRESHOLD = 65534001152        # value in ohms to replace saturated sensors resistance ('inf')

# MOS class contains the properties of each MOS sensor
class MOS:
    def __init__(self, name = 'noMOS', id = '0', file_header = '', param = 3, ramp = []):
        self.name = name            # sensor name (TGS8100, MICS5914, ...)
        self.id = id                # module id
        self.file_header = 'Module ' + str(id) + ': ' + name + file_header
        self.param = param          # number of parameters provided by a module (e.g., timestamp, resistance, voltage --> param = 3)
        self.ramp = ramp            # voltage ramp (HARD CODED)
        self.fname = ''
        self.ispresent = False      # True if module was found in raw data
        self.file_handle = 0        
        
    def soft_reset(self):
        self.fname = ''
        self.ispresent = False
        self.file_handle = 0

# BME class contains the properties of each BME sensor
class BME:
    def __init__(self, name = 'noBME', id = '0', file_header = '', param = 6):
        self.name = name
        self.id = id
        self.file_header = name + file_header
        self.param = param
        self.ispresent = False
        self.file_handle = 0

    def soft_reset(self):
        self.fname = ''
        self.ispresent = False
        self.file_handle = 0


def main():

    mos = []
    bme = []

    # ********** HARDCODED values for MOS and BME **********
    # Important: voltage ramps always need to match those used during acquisition
    # Here we create MOS and BME objects to store the sensor information within this script
    mos.append(MOS(name = 'TGS8100',  id = '1',  file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,30,100,50,100,60]))
    mos.append(MOS(name = 'MICS5914', id = '2',  file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,60,80,50]))
    mos.append(MOS(name = 'GGS2330',  id = '3',  file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,20,65,20]))
    mos.append(MOS(name = 'TGS2600',  id = '4',  file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,25]))
    mos.append(MOS(name = 'TGS2611',  id = '5',  file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,20,65,40]))
    mos.append(MOS(name = 'GGS1330',  id = '6',  file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,20,100,50]))
    mos.append(MOS(name = 'MICS2714', id = '7',  file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,30,100,50,100,60]))
    mos.append(MOS(name = 'MICS5524', id = '8',  file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,30,100,50,100,60]))
    mos.append(MOS(name = 'CO_MFF',   id = '9',  file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,30,100,50,100,60]))
    mos.append(MOS(name = 'VOC_MF1',  id = '10', file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,30,100,50,100,60]))
    mos.append(MOS(name = 'AS_MLV_P2',id = '11', file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,60,100,70,100,80]))
    mos.append(MOS(name = 'poly',     id = '12', file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [0,0]))
    mos.append(MOS(name = 'TGS2602',  id = '13', file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,30,100,50,100,60]))
    mos.append(MOS(name = 'IBM_01',   id = '15', file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,30,100,50,100,60]))
    mos.append(MOS(name = 'IBM_02',   id = '16', file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,30,100,50,100,60]))
    mos.append(MOS(name = 'TGS2620',  id = '17', file_header = '\nTime[ms]\tRes[ohm]\tV[%]\n', param = 3, ramp = [100,30,100,50,100,60]))

    bme.append(BME(name = 'BME680in',       id = "TimeTPHCGTehTih_in",      file_header = "\nTime[ms]\tTemp[C]\tPres[Pa]\tRH[%]\tC_vol\tRes[ohm]\tHtr Temp\tHtr time\n",  param = 8))
    bme.append(BME(name = 'BME680out',      id = "TimeTPHCGTehTih_out",     file_header = "\nTime[ms]\tTemp[C]\tPres[Pa]\tRH[%]\tC_vol\tRes[ohm]\tHtr Temp\tHtr time\n",  param = 8))
    bme.append(BME(name = 'BME680in_ext',   id = "TimeTPHCGTehTih_in_ext",  file_header = "\nTime[ms]\tTemp[C]\tPres[Pa]\tRH[%]\tC_vol\tRes[ohm]\tHtr Temp\tHtr time\n",  param = 8))      
    bme.append(BME(name = 'BME680out_ext',  id = "TimeTPHCGTehTih_out_ext", file_header = "\nTime[ms]\tTemp[C]\tPres[Pa]\tRH[%]\tC_vol\tRes[ohm]\tHtr Temp\tHtr time\n",  param = 8))      
    # *******************************************************

    # FILE SELECTION MENU
    # Allows processing files one at the time or all together
    while True:
        os.chdir(ROOT_PATH) # select folder where files to be processed are located
        
        while True:         # loop for basic error checking on file selection
            val = []        # list of INDICES of files to be processed
            print(f'\nCurrent working path: {os.getcwd()}\n')
            files = [f for f in os.listdir('.') if os.path.isfile(f) and f.endswith(EXTENSION)]  # list all files in current folder
            
            if not files:
                print('\nERROR: No files available for processing in current folder')
                input('Add files and re-run script')
                sys.exit(0)
            else:
                for i,filename in enumerate(files): # print files available for processing
                    print(f"{i+1}) {filename}", sep ='')

                #sel = input("Select one file to process or A (All) or X (eXit): ") # user selection of file
                if len(os.listdir(PATH_OUT_TRIM)) == 0:
                    sel = "A"
                    print("Directory is empty. Ready to process.")
                else:
                    sel = "X"
                    print("Directory is not empty. First process done")
                
                if sel.lower() == 'x' or sel.lower() == 'exit':
                    sys.exit(0)
                elif sel.lower() == 'a' or sel.lower() == 'all':
                    val = range(len(files))      # select all indices for processing
                    break
                elif acceptable(sel,len(files)): # check if selected index is acceptable
                    val.append(int(sel) - 1)
                    break
                print()                          # incorrect selection, restart loop

        # PROCESS SELECTED FILES
        # ----------------------
        for v in val:

            # re-initialize variables every time a new file is to be selected for analysis
            for i in range(len(mos)):
                mos[i].soft_reset()
            for i in range(len(bme)):
                bme[i].soft_reset()

            os.chdir(ROOT_PATH) # select (or re-select) folder where files to be processed are located
            selected_filename = check_filename(files[v]) # generate basic file name

            # create the names (WITHOUT EXTENSION) for the files which will store data for each mos and bme
            for i in range(len(mos)):
                mos[i].fname = selected_filename + '_' + mos[i].name
            for i in range(len(bme)):
                bme[i].fname = selected_filename + '_' + bme[i].name
                
            with open(files[v],'r') as f:

                # reset counters and flags
                linecount = 1
                current_time = 0
                first_error_found = False
                first_module_found = False
                first_error_time = 0

                # *** begin line-by-line scanning of selected file ***
                for line in f:
                    lineIsText = True # treat line as text to be logged unless it's identified as mos or bme data
                    data = line.split()
                    
                    # loop checks if line contains the correct number of parameters for a mos sensor module
                    # and if the value of data[0] (sensor id) can be associated with a module
                    for i in range(len(mos)):
                            
                        # using "param + 1" because each line also contains the module id, not a parameter that gets recorded every line
                        # try/except used in case, by chance, an error line contains the exact number of parameters expected for a MOS
                        if len(data) == mos[i].param + 1 and data[0] == mos[i].id:
                            try:
                                mos[i] = write_to_MOS_file(mos[i], data)
                                current_time = data[1] # store time to timestamp next error line (in case it occurs)
                                lineIsText = False
                                first_module_found = True
                                break # exit for loop after matched id                                    
                            except:
                                print('Error while writing MOS data to file')
                                print(f'Sensor: {mos[i].name}\nFilename: {mos[i].fname}\nError line: {data}')
                                input()
                            
                    # check if line contains the correct number of parameters for a bme and if the value of data[0] can be associated with a bme
                    for i in range(len(bme)):
                        if len(data) == bme[i].param + 1 and data[0] == bme[i].id:
                            # data[3] for bme should be pressure; BME occasionally outputs a line of wrong data, of which P = 70615 (error origin unclear)
                            if data[3] != '70615':
                                try:
                                    bme[i] = write_to_BME_file(bme[i], data)
                                    lineIsText = False
                                    break # exit for loop after matched id
                                except:
                                    print('Error while writing BME data to file')
                                        
                    # save each line not identified as mos or bme data (but only after at least one module is found)
                    if lineIsText and first_module_found:

                        if not first_error_found:
                            os.chdir(PATH_OUT_ERROR)                        # select error log directory
                            fname = selected_filename + '_text.txt'         # generate error log file name
                            ftext = open(fname, 'w')                        # open file to log errors
                            ftext.write('Line#\tTime\t\tError line\n\n')    # write header to file
                            first_error_time = current_time                 # store error time
                            first_error_found = True                        # change flag 

                        buff = str(linecount) + '\t' + str(current_time) + '\t\t' + line
                        ftext.write(buff)

                    linecount += 1
                # *** end of line-by-line scanning of selected file ***
                
                # close each mos and bme file
                for i in range(len(mos)):
                    if mos[i].ispresent:
                        mos[i].file_handle.close()
                for i in range(len(bme)):
                    if bme[i].ispresent:
                        bme[i].file_handle.close()
                
                if first_error_found:
                    os.chdir(PATH_OUT_ERROR) # select error log directory
                    ftext.close()
                    if (int(first_error_time) + 10000) > int(current_time): # ignore errors generated within the last 10s of a run
                        os.remove(fname)
                    else:
                        print(f'\nWARNING: error lines found during processing.\nLog generated as: {fname}')

            # run processing for all mos sensors (do not process polymer sensor, id=12)
            for i in range(len(mos)):
                if mos[i].ispresent and mos[i].id != '12':
                    generate_trimmed_data(mos[i])

            print(f'+++ {files[v]} PROCESSING COMPLETED +++\n')                                                                                        


def acceptable(sel,num_files):
    """Basic error checking on menu selection"""

    try:
        val = int(sel)-1
    except:
        print('ERROR: selection is not a number. Try again')
        return False

    if val >= num_files or val < 0:
        print('ERROR: selection is out of bounds. Try again')
        return False  
    else:
        return True


def write_to_MOS_file(mos, data):
    """Write MOS data (3 parameters: time, resistance, voltage%) to file."""

    os.chdir(PATH_OUT_MOS_DATA) # select mos output directory

    if not mos.ispresent:       # create file if it does not exist and write header    
        filename = mos.fname + '.txt'
        mos.file_handle = open(filename,'w')
        mos.ispresent = True
        mos.file_handle.write(mos.file_header)
        
    buff = data[1] + '\t' + data[2] + '\t' + data[3] + '\n'
    mos.file_handle.write(buff) # write data to mos file
    return mos


def write_to_BME_file(bme, data):
    """Write BME data to file (variable number of parameters defined by each call of the bme class)."""
    
    os.chdir(PATH_OUT_BME_DATA) # select bme output directory

    if not bme.ispresent:       # create file if it does not exist and write header
        filename = bme.fname + '.txt'
        bme.file_handle = open(filename,'w')
        bme.ispresent = True
        bme.file_handle.write(bme.file_header)
                
    # create string to write to file (with variable length depending on bme type)    
    buff = ''
    for i in range(bme.param):
        buff += data[i+1]
        if i < bme.param-1:
            buff += '\t'
        else:
            buff += '\n'
            
    bme.file_handle.write(buff) # write data to bme file
    return bme


def generate_trimmed_data(mos):
    """Save trimmed data for each module."""

    module = [[],[],[]] # will contain series of [times, resistances, voltages%] for given sensor
    sequences_idx = []

    os.chdir(PATH_OUT_MOS_DATA) # select input directory
    filename = mos.fname + '.txt'

    with open(filename,'r') as f:

        f.readline() # read twp lines to skip header
        f.readline()
        for line in f:
            data = line.split()
            module[0].append(int(data[0]))   # time
            module[1].append(float(data[1])) # resistance
            module[2].append(int(data[2]))   # voltage%

        # return starting index and timestamp of ALL sequences for a given sensor
        sequences_idx, _ = find_sequences(module, mos.ramp)
        print(f'{mos.name:10s}->{len(sequences_idx):3d} sequences extracted')
        # print(f'idx: {sequences_idx}\ntime: {sequences_ts}') # for debugging

        os.chdir(PATH_OUT_TRIM) # select directory to save all synchronized sequences
        trimmed_data_filename = mos.fname + '_trimmed.txt'

        with open(trimmed_data_filename, 'w') as ftrim:
            ftrim.write(mos.file_header)
            sequence_data = [[],[],[]]

            for i in range(len(sequences_idx) - 1): # extract sequence data (time, resistance, voltage)
                sequence_data[0] = [time for time in module[0][sequences_idx[i]:sequences_idx[i+1]]]
                sequence_data[1] = [resistance if resistance != float('inf') else UPPERTHRESHOLD for resistance in module[1][sequences_idx[i]:sequences_idx[i+1]]]
                sequence_data[2] = [voltage for voltage in module[2][sequences_idx[i]:sequences_idx[i+1]]]

                for j in range(len(sequence_data[0])):
                    buff = str(sequence_data[0][j]) + '\t' + str(sequence_data[1][j]) + '\t' + str(sequence_data[2][j]) + '\n'
                    ftrim.write(buff)


def check_filename(fname):
    """Create name of file to be generated based on input file"""

    try:
        match = re.findall(r'(.+)[\s\.]',fname)[0]
    except:
        match = 'no-name'
    return match


def find_sequences(data,ramp):
    """Return INDEX and TIMESTAMP of each datapoint beginning a sequence. 
       The last sequence may be incomplete (it typically is).
       data = [time, resistance, voltage%] """

    i_seq = []
    t_seq = []

    for i in range(len(data[0]) - 1):

        # THIS STEP DOES NOT GENERALIZE WELL (only works if transition end-cycle voltage to new-cycle voltage is unique)
        if (data[2][i] == ramp[-1]) and (data[2][i+1] == ramp[0]):
            i_seq.append(i+1)
            t_seq.append(data[0][i+1])

    return i_seq, t_seq


if __name__ == '__main__':
    main()
