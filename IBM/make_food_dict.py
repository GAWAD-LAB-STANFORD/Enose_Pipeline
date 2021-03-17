import sys

f = open(sys.argv[1], 'r')
lines = f.readlines()
start = [x for x, y in enumerate(lines) if y.startswith('[Data]')]
lines = lines[start[0]+2:]
d = {l.split(',')[0]:l.split(',')[2] for l in lines}
output = "food_dict = " + str(d)
file1 = open('food_dict.py', 'w') 
file1.write(output) 
file1.close()
