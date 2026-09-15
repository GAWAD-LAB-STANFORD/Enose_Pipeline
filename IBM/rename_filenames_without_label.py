""" EVA raw data processing. Add label to files to be processed.
"""

import os
from os.path import isfile, join 
import re
from food_dict import food_dict

# Log files to be processed should be placed in this path:
PATH = r'/Users/vibhuagarwal/Dev/Enose2/IBM/StanfordData'
os.chdir(PATH)


# loop through files with log extension
for filename in [f for f in os.listdir(PATH) if isfile(join(PATH, f)) and f[-3:]=='log']:
    
    # excludes files that already contain one of the selected food name
    for food in food_dict.values():
        if food in filename:
            continue
    
    # add label to unlabelled file
    if 'vial' in filename:
        vial_number = re.findall('_vial(\d).',filename)[0]
        new_filename = filename[:-4] + '_' + food_dict[vial_number] + filename[-4:]
        os.rename(filename,new_filename)
