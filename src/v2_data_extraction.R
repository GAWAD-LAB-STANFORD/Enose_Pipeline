rm(list=ls())

# first load packages
library(dplyr)
library(tidyr)
library(ggplot2)
library(lubridate)

setwd("/oak/stanford/groups/cgawad/Scripts/Enose/src")

# read in data
input_df <- read.delim("/oak/stanford/groups/cgawad/Scripts/Enose/src/test_data.txt", header=TRUE, comment.char = '#')

# separate time column based on T
input_df2 <- input_df %>% separate(X_time, c(NA, "Time"), sep = "T")

# convert time to seconds
input_df2$Time<- hms(input_df2$Time)
input_df2$Time<- as.numeric(input_df2$Time)

# subtract minimum time for each sensor to create a time course
input_df2 <-  input_df2 %>%
  group_by(X_measurement) %>%
  mutate(course = Time - min(Time))

# Plot separated by sensor and colored by phase of sensor
dev.off()
ggplot(input_df2, aes(x=course, y=X_value, group=X_measurement, colour=phase, fill=phase)) + geom_point() + geom_line() + facet_wrap(~ X_measurement) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1, size=20, lineheight=0.2, colour="black"), panel.grid.major = element_line(colour = "black"), 
        legend.text=element_text(size=15), panel.background = element_rect(fill="white"), panel.grid.major.x = element_blank() , 
        panel.grid.major.y = element_line( size=.1, color="black" ), plot.title= element_text(size=20)) + ylab("Voltage") + xlab("Time (Seconds)") +
  scale_y_continuous(limits=c(0,2.00), breaks = seq(0,2,by = 0.4)) 

# Save plot
ggsave(file="/oak/stanford/groups/cgawad/Scripts/Enose/src/test.pdf")

