# -*- coding: utf-8 -*-
"""
Created on Wed Oct 24 21:24:48 2018

@author: julian
"""
#%%
""" Import SimpleElastix """
import SimpleITK as sitk

#%%
'''Specify Input Files'''

this_sample = "[[INPUT SAMPLE NUMBER ONLY]]"
# (ie this_sample = '000')
project_directory = "../"
sample_directory = "{}S{}/fullres/".format(project_directory,this_sample)
template_directory = '../../Templates/'

#IF YOU ARE WORKING ON AN OLDER PROJECT WITH TC2 DATA, THE DIMENSIONS FOR THE BELOW MAY NEED TO BE CHANGED TO 5801X4023X190
static_image = sitk.ReadImage(template_directory+"Allen_average_template_10_scaled_5657x3923x190-downsized-8.nii")
mask = sitk.ReadImage(template_directory+"Allen_registration_mask_5657x3923x190_all_erode15_prepped.nii")

#CHANGE RAW CHANNEL FILE NAMES HERE IF YOU NEED TO
filenames16 = [sample_directory+"S"+this_sample+"_RawCh0_fullres.nii", \
	sample_directory+"S"+this_sample+"_RawCh1_fullres.nii", \
	sample_directory+"S"+this_sample+"_RawCh2_fullres.nii"]

#CHANGE PROBABILITY CHANNEL FILE NAMES HERE *****************
filenames8 = [sample_directory+"Probabilities_0.nii", \
	sample_directory+"Probabilities_1.nii", \
	sample_directory+"Probabilities_2.nii", \
	sample_directory+"Probabilities_3.nii", \
	sample_directory+"Probabilities_4.nii", \
	]
'''End Specify Input Files'''

#%%
'''Load ParameterFiles'''
transform_filter = sitk.TransformixImageFilter() #%% Loads a default filter structure
tpvec = sitk.VectorOfParameterMap()
pmap0 = sitk.ReadParameterFile(sample_directory+"TransformParameters.0.txt")
pmap1 = sitk.ReadParameterFile(sample_directory+"TransformParameters.1.txt")
pmap2 = sitk.ReadParameterFile(sample_directory+"TransformParameters.2.txt")
pmap3 = sitk.ReadParameterFile(sample_directory+"TransformParameters.3.txt")

tpvec.append(pmap0)
tpvec.append(pmap1)
tpvec.append(pmap2)
tpvec.append(pmap3)

transform_filter.SetTransformParameterMap(tpvec)
'''End Load ParameterFiles'''
#%%
""" Apply Loops """
# For the "raw" images, the absolute value of the pixels is not important - just rescale and write as 16-bit values
for fname in filenames16:
	moving_image = sitk.ReadImage(fname)
	moving_image.CopyInformation(static_image)
	transform_filter.SetMovingImage(moving_image)
	result_image = transform_filter.Execute()
	hmif = sitk.HistogramMatchingImageFilter()
	hmif.SetNumberOfHistogramLevels(1024)
	hmif.SetNumberOfMatchPoints(1024)
	hmif.ThresholdAtMeanIntensityOn()
	result_image_scaled = hmif.Execute(\
		sitk.Cast(sitk.RescaleIntensity(result_image), sitk.sitkUInt16),moving_image)
	sitk.WriteImage(result_image_scaled, fname+".registered.nii")
# For the Probability Maps, the values **NEED TO STAY AT THE SAME SCALE AS INPUTS** so we need to do some histogram normalization here 
for fname in filenames8:
	moving_image = sitk.ReadImage(fname)
	moving_image.CopyInformation(static_image)
	transform_filter.SetMovingImage(moving_image)
	result_image = transform_filter.Execute()
	hmif = sitk.HistogramMatchingImageFilter()
	hmif.SetNumberOfHistogramLevels(256)
	hmif.SetNumberOfMatchPoints(256)
	hmif.ThresholdAtMeanIntensityOff()
	result_image_scaled = hmif.Execute(\
		sitk.Cast(sitk.RescaleIntensity(result_image), sitk.sitkUInt8), moving_image)
	sitk.WriteImage(result_image_scaled, fname+".registered.nii")
""" End Apply Loops """
#%%
