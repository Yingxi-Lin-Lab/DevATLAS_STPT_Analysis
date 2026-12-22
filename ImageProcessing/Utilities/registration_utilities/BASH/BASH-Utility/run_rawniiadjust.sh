#!/bin/bash

if [ $# -lt 1 ]
	then
		echo "Input arugments are -- sample directory -- "
		exit 0
fi

echo "Success"
module load matlab/2018b tiff/gcc/4.0.7
echo "Success"
cd $1
matlab -nosplash -nodesktop -r "run('raw_nii_adjust_script.m')"
echo "Success"