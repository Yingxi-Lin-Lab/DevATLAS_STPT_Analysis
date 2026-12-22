#!/bin/bash

if [ $# -lt 4 ]
	then
		echo "Usage: `basename $0` [Project_name] [input_batch] [sample_folder] [input_path]"
		exit 0
fi
module add ilastik/1.4.1;
/cm/shared/apps/ilastik/1.4.1/run_ilastik.sh --headless --project $1 --readonly=1 --export_source=Probabilities --output_format='tif sequence' --output_filename_format=../Probabilities/$2/Probabilities/$3/{nickname}_{result_type}_{slice_index}.tif --export_dtype=uint8 --output_axis_order=cxy --pipeline_result_drange="(0.0,1.0)" --export_drange="(0,255)" "$4" 
