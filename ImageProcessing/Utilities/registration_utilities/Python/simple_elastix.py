#-*- coding: utf-8 -*-
"""X:\TIBIR\Ramirez_Lab\shared\analysis
Created on June 22 2021

@author: julian

Modified 09/29/23 - AN
"""
#%%
""" Import SimpleElastix """
import SimpleITK as sitk
import os
from pathlib import Path

#%%
"""Define Inputs"""
this_sample = "[[INPUT SAMPLE NUMBER ONLY]]"
# (ie this_sample = '000')
project_directory = "../"
sample_directory = "{}S{}/fullres/".format(project_directory,this_sample)
template_directory = '../../Templates/'
deformation_directory = sample_directory+"/deformation_field/"
image_stacks_directory = sample_directory+"/image_stacks/"


#IF YOU ARE WORKING ON AN OLDER PROJECT WITH TC2 DATA, THE DIMENSIONS FOR THE BELOW MAY NEED TO BE CHANGED TO 5801X4023X190
static_img_filename = template_directory+"Allen_average_template_10_scaled_5657x3923x190-downsized-8.nii"
moving_img_filename = sample_directory+"S"+this_sample+"_RawCh1_fullres.nii"
mask_img_filename = template_directory+"Allen_registration_mask_5657x3923x190_all_erode15_prepped.nii"


"""End Define inputs"""

"""Create Directories"""
p1 = Path(deformation_directory)
p2 = Path(image_stacks_directory)
if not p1.is_dir():
        os.mkdir(sample_directory+'deformation_field')
if not p2.is_dir():
        os.mkdir(sample_directory+'image_stacks')
"""End Create Directories"""

""" Read Images """
static_image = sitk.ReadImage(static_img_filename)
""" Adjust intensity to rational levels"""
minmaxfilt = sitk.MinimumMaximumImageFilter()
minmaxfilt.Execute(static_image)
static_image = static_image - minmaxfilt.GetMinimum()

moving_image = sitk.ReadImage(moving_img_filename)
""" Adjust intensity to rational levels"""
minmaxfilt.Execute(moving_image)
moving_image = moving_image - minmaxfilt.GetMinimum()

moving_image.CopyInformation(static_image)
mask = sitk.ReadImage(mask_img_filename)
mask = sitk.Cast(mask, sitk.sitkUInt8)
mask.CopyInformation(static_image)
""" End Read Images """

#%%
""" Setup Parameter Map """
pmapvec = sitk.VectorOfParameterMap()
## --------------- TRANSLATION TRANSFORMATION --------------
#pmap1 = sitk.GetDefaultParameterMap('translation')
#pmap1['FixedInternalImagePixelType'] = ['unsigned int']
#pmap1['MovingInternalImagePixelType'] = ['unsigned int']
#pmap1['FixedImageDimension'] = ['3']
#pmap1['MovingImageDimension'] = ['3']
#pmap1['UseDirectionCosines'] = ['true']
# ***************** Main Components ************************
#pmap1['Registration'] = ['MultiResolutionRegistration']
#pmap1['Interpolator'] = ['BSplineInterpolator']
#pmap1['ResampleInterpolator'] = ['FinalBSplineInterpolator']
#pmap1['Resampler'] = ['DefaultResampler']

#pmap1['FixedImagePyramid'] = ['FixedSmoothingImagePyramid']
#pmap1['MovingImagePyramid'] = ['MovingSmoothingImagePyramid']

#pmap1['Optimizer'] = ['AdaptiveStochasticGradientDescent']
#pmap1['Transform'] = ['TranslationTransform']
#pmap1['Metric'] = ['AdvancedMattesMutualInformation']
# **************** Transformation **************************
#pmap1['AutomaticScalesEstimation'] = ['true']
#pmap1['AutomaticTransformInitialization'] = ['true']
#pmap1['HowToCombineTransforms'] = ['Compose']
# **************** MultiResolution *************************
#pmap1['NumberOfResolutions'] = ['6']
#pmap1['NumberOfHistogramBins'] = ['16','32','64','128','256','512']
#pmap1['ErodeMask'] = ['false']
#pmap1['ImagePyramidSchedule'] = ['32', '8', '32', '16', '4', '16', '8', '2', '8', '4', '1', '4', '2', '1', '2', '1', '1', '1']
# **************** Optimizer *******************************
#pmap1['MaximumNumberOfIterations'] = ['256']
# *************** Image Sampling ***************************
#pmap1['NumberOfSpatialSamples'] = ['2048']
#pmap1['NewSamplesEveryIteration'] = ['true']
#pmap1['ImageSampler'] = ['Random']
# *************** Interpolation and Resampling *************
#pmap1['BSplineInterpolationOrder'] = ['1']
#pmap1['FinalBSplineInterpolationOrder'] = ['3']
#pmap1['DefaultPixelValue'] = ['0']
#pmapvec.append(pmap1)

## --------------- RIGID TRANSFORMATION --------------------
pmap2 = sitk.GetDefaultParameterMap('rigid')
#pmap2['InitialTransformParametersFileName'] = [sample_directory+'TransformParameters.0.txt']
pmap2['FixedInternalImagePixelType'] = ['unsigned int']
pmap2['MovingInternalImagePixelType'] = ['unsigned int']
pmap2['FixedImageDimension'] = ['3']
pmap2['MovingImageDimension'] = ['3']
pmap2['UseDirectionCosines'] = ['true']
# ***************** Main Components ************************
pmap2['Registration'] = ['MultiResolutionRegistration']
pmap2['Interpolator'] = ['BSplineInterpolator']
pmap2['ResampleInterpolator'] = ['FinalBSplineInterpolator']
pmap2['Resampler'] = ['DefaultResampler']

pmap2['FixedImagePyramid'] = ['FixedSmoothingImagePyramid']
pmap2['MovingImagePyramid'] = ['MovingSmoothingImagePyramid']

pmap2['Optimizer'] = ['AdaptiveStochasticGradientDescent']
pmap2['Transform'] = ['EulerTransform']
pmap2['Metric'] = ['AdvancedMattesMutualInformation']
# **************** Transformation **************************
pmap2['AutomaticScalesEstimation'] = ['true']
pmap2['AutomaticTransformInitialization'] = ['true']
pmap2['HowToCombineTransforms'] = ['Compose']
pmap2['AutomaticParameterEstimation'] = ['true']
# **************** MultiResolution *************************
pmap2['NumberOfResolutions'] = ['6']
pmap2['NumberOfHistogramBins'] = ['16','32','64','128','256','512']
pmap2['ErodeMask'] = ['false']
pmap2['FixedImagePyramid'] = ['FixedSmoothingImagePyramid']
pmap2['MovingImagePyramid'] = ['MovingSmoothingImagePyramid']
pmap2['ImagePyramidSchedule'] = ['192', '8', '192', '96', '4', '96', '48', '2', '48', '24', '1', '24', '12', '1', '12', '6', '1', '6']
pmap2['SampleRegionSize'] = ['2', '4', '2']
# **************** Optimizer *******************************
pmap2['MaximumNumberOfIterations'] = ['512']
# *************** Image Sampling ***************************
pmap2['ImageSampler'] = ['RandomCoordinate']
pmap2['UseRandomSampleRegion'] = ['true']
pmap2['NumberOfSpatialSamples'] = ['32096']
pmap2['NewSamplesEveryIteration'] = ['true']
# *************** Interpolation and Resampling *************
pmap2['BSplineInterpolationOrder'] = ['1']
pmap2['FinalBSplineInterpolationOrder'] = ['3']
pmap2['NumberOfSamplesForExactGradient'] = ['16384']
pmap2['MaximumNumberOfIterations'] = ['512']
pmap2['DefaultPixelValue'] = ['0']
pmap2['ResultImagePixelType'] = ['unsigned short']
pmapvec.append(pmap2)

## ----------------- AFFINE TRANSFORMATION ------------------------
pmap3 = sitk.GetDefaultParameterMap('affine')
pmap3['InitialTransformParametersFileName'] = [sample_directory+'TransformParameters.0.txt']
pmap3['FixedInternalImagePixelType'] = ['unsigned int']
pmap3['MovingInternalImagePixelType'] = ['unsigned int']
pmap3['FixedImageDimension'] = ['3']
pmap3['MovingImageDimension'] = ['3']
pmap3['UseDirectionCosines'] = ['true']
# ***************** Main Components ************************
pmap3['Registration'] = ['MultiResolutionRegistration']
pmap3['Interpolator'] = ['BSplineInterpolator']
pmap3['ResampleInterpolator'] = ['FinalBSplineInterpolator']
pmap3['Resampler'] = ['DefaultResampler']

pmap3['FixedImagePyramid'] = ['FixedSmoothingImagePyramid']
pmap3['MovingImagePyramid'] = ['MovingSmoothingImagePyramid']

pmap3['Optimizer'] = ['AdaptiveStochasticGradientDescent']
pmap3['Transform'] = ['AffineTransform']
pmap3['Metric'] = ['AdvancedMattesMutualInformation']
# **************** Transformation **************************
pmap3['HowToCombineTransforms'] = ['Compose']
pmap3['AutomaticScalesEstimation'] = ['true']
pmap3['AutomaticParameterEstimation'] = ['true']
pmap3['AutomaticTransformInitialization'] = ['true']
# **************** MultiResolution *************************
pmap3['NumberOfResolutions'] = ['6']
pmap3['NumberOfHistogramBins'] = ['16','32','64','128','256','512']
pmap3['ErodeMask'] = ['false']
pmap3['FixedImagePyramid'] = ['FixedSmoothingImagePyramid']
pmap3['MovingImagePyramid'] = ['MovingSmoothingImagePyramid']
pmap3['ImagePyramidSchedule'] = ['192', '8', '192', '96', '4', '96', '48', '2', '48', '24', '1', '24', '12', '1', '12', '6', '1', '6']
# **************** Optimizer *******************************
pmap3['MaximumNumberOfIterations'] = ['2048']
# *************** Image Sampling ***************************
pmap3['ImageSampler'] = ['RandomCoordinate']
pmap3['UseRandomSampleRegion'] = ['true']
pmap3['NumberOfSpatialSamples'] = ['121048']
pmap3['NewSamplesEveryIteration'] = ['true']
pmap3['SampleRegionSize'] = ['2', '4', '2']
pmap3['MaximumNumberOfSamplingAttempts'] = ['128']
# *************** Interpolation and Resampling *************
pmap3['BSplineInterpolationOrder'] = ['1']
pmap3['FinalBSplineInterpolationOrder'] = ['3']
pmap3['DefaultPixelValue'] = ['0']
pmap3['ResultImagePixelType'] = ['unsigned short']
pmapvec.append(pmap3)

## -------------------- BSPLINE TRANSFORMATION -------------------------
pmap8 = sitk.GetDefaultParameterMap('bspline')
pmap8['InitialTransformParametersFileName'] = [sample_directory+'TransformParameters.5.txt']
pmap8['FixedInternalImagePixelType'] = ['unsigned int']
pmap8['MovingInternalImagePixelType'] = ['unsigned int']
pmap8['FixedImageDimension'] = ['3']
pmap8['MovingImageDimension'] = ['3']
pmap8['UseDirectionCosines'] = ['true']
# ******************** Main Components ***********************************
pmap8['Registration'] = ['MultiResolutionRegistration']
pmap8['Interpolator'] = ['BSplineInterpolator']
pmap8['ResampleInterpolator'] = ['FinalBSplineInterpolator']
pmap8['Resampler'] = ['DefaultResampler']

pmap8['FixedImagePyramid'] = ['FixedSmoothingImagePyramid']
pmap8['MovingImagePyramid'] = ['MovingSmoothingImagePyramid']

pmap8['Transform'] = ['BSplineTransform']
pmap8['Metric'] = ['AdvancedMattesMutualInformation']
# ******************* Transformation *************************************
pmap8['HowToCombineTransforms'] = ['Compose']
pmap8['AutomaticScalesEstimation'] = ['true']
pmap8['AutomaticParameterEstimation'] = ['true']
pmap8['UseDirectionCosines'] = ['true']
pmap8['AutomaticTransformInitialization'] = ['true']
# ******************** Optimizer *****************************************
pmap8['Optimizer'] = ['AdaptiveStochasticGradientDescent']
pmap8['MaximumNumberOfIterations'] = ['1000']
# ******************* Image Sampling *************************************
pmap8['ImageSampler'] = ['RandomCoordinate']
pmap8['NumberOfSpatialSamples'] = ['241384']
pmap8['NewSamplesEveryIteration'] = ['true']
pmap8['UseRandomSampleRegion'] = ['true']
#pmap8['SampleRegionSize'] = ['2', '4', '2','8', '1', '10', '0.5', '1.5', '12']
pmap8['SampleRegionSize'] = ['2', '4', '2']
pmap8['MaximumNumberOfSamplingAttempts'] = ['256']
pmap8['NumberOfResolutions'] = ['6']
pmap8['ImagePyramidSchedule'] = ['192', '8', '192', '96', '4', '96', '48', '2', '48', '24', '1', '24', '12', '1', '12', '6', '1', '6']
pmap8['FixedImagePyramid'] = ['FixedSmoothingImagePyramid']
pmap8['MovingImagePyramid'] = ['MovingSmoothingImagePyramid']
pmap8['FinalGridSpacingInPhysicalUnits'] = ['.4', '.4', '.4']
pmap8['GridSpacingSchedule'] = ['7', '7', '7', '6', '6', '6', '5', '5', '5', '4', '4', '4', '3', '3', '3', '2', '2', '2']
# ****************** Similarity Measure *********************************
pmap8['NumberOfHistogramBins'] = ['16','32','64','128','256','512']
# ****************** Interpolation and Resampling ***********************
pmap8['BSplineInterpolationOrder'] = ['1']
pmap8['FinalBSplineInterpolationOrder'] = ['3']
pmap8['DefaultPixelValue'] = ['0'] 
pmap8['ResultImagePixelType'] = ['unsigned short']
##del pmap4['FinalGridSpacingInPhysicalUnits'] # (ALREADY COMMENTED OUT 2018_02_13)
pmapvec.append(pmap8)



## -------------------- BSPLINE TRANSFORMATION -------------------------
pmap9 = sitk.GetDefaultParameterMap('bspline')
pmap9['InitialTransformParametersFileName'] = [sample_directory+'TransformParameters.5.txt']
pmap9['FixedInternalImagePixelType'] = ['unsigned int']
pmap9['MovingInternalImagePixelType'] = ['unsigned int']
pmap9['FixedImageDimension'] = ['3']
pmap9['MovingImageDimension'] = ['3']
pmap9['UseDirectionCosines'] = ['true']
# ******************** Main Components ***********************************
pmap9['Registration'] = ['MultiMetricMultiResolutionRegistration']
pmap9['Interpolator'] = ['BSplineInterpolator']
pmap9['ResampleInterpolator'] = ['FinalBSplineInterpolator']
pmap9['Resampler'] = ['DefaultResampler']

pmap9['FixedImagePyramid'] = ['FixedSmoothingImagePyramid']
pmap9['MovingImagePyramid'] = ['MovingSmoothingImagePyramid']

pmap9['Transform'] = ['BSplineTransform']
pmap9["Metric"] = ['AdvancedMattesMutualInformation']
# ******************* Transformation *************************************
pmap9['HowToCombineTransforms'] = ['Compose']
pmap9['AutomaticScalesEstimation'] = ['true']
pmap9['AutomaticParameterEstimation'] = ['true']
pmap9['UseDirectionCosines'] = ['true']
pmap9['AutomaticTransformInitialization'] = ['true']
# ******************** Optimizer *****************************************
pmap9['Optimizer'] = ['AdaptiveStochasticGradientDescent']
pmap9['MaximumNumberOfIterations'] = ['250']
# ******************* Image Sampling *************************************
pmap9['ImageSampler'] = ['RandomCoordinate']
pmap9['NumberOfSpatialSamples'] = ['241384']
pmap9['NewSamplesEveryIteration'] = ['true']
pmap9['UseRandomSampleRegion'] = ['true']
pmap9['SampleRegionSize'] = ['2', '4', '2']
pmap9['MaximumNumberOfSamplingAttempts'] = ['256']
pmap9['NumberOfResolutions'] = ['6']
pmap9['ImagePyramidSchedule'] = ['192', '8', '192', '96', '4', '96', '48', '2', '48', '24', '1', '24', '12', '1', '12', '6', '1', '6']
pmap9['FixedImagePyramid'] = ['FixedSmoothingImagePyramid']
pmap9['MovingImagePyramid'] = ['MovingSmoothingImagePyramid']
pmap9['FinalGridSpacingInPhysicalUnits'] = ['.4', '.4', '.4']
pmap9['GridSpacingSchedule'] = ['7', '7', '7', '6', '6', '6', '5', '5', '5', '4', '4', '4', '3', '3', '3', '2', '2', '2']
# ****************** Similarity Measure *********************************
pmap9['NumberOfHistogramBins'] = ['16','32','64','128','256','512']
# ****************** Interpolation and Resampling ***********************
pmap9['BSplineInterpolationOrder'] = ['1']
pmap9['FinalBSplineInterpolationOrder'] = ['3']
pmap9['DefaultPixelValue'] = ['0'] 
pmap9['ResultImagePixelType'] = ['unsigned short']
##del pmap4['FinalGridSpacingInPhysicalUnits'] # (ALREADY COMMENTED OUT 2018_02_13)
pmapvec.append(pmap9)

""" End Setup Parameter Map """


#%%
""" Setup Image Filter """
imfilter = sitk.ElastixImageFilter()
imfilter.SetFixedImage(static_image)
imfilter.SetMovingImage(moving_image)
imfilter.SetFixedMask(mask)
imfilter.LogToConsoleOn()
""" end setup Image Filter """


""" Register-at-once """
imfilter.SetParameterMap(pmapvec)
imfilter.SetOutputDirectory(sample_directory)
registered_image = imfilter.Execute()
hmif = sitk.HistogramMatchingImageFilter()
hmif.SetNumberOfHistogramLevels(1024)
hmif.SetNumberOfMatchPoints(1024)
hmif.ThresholdAtMeanIntensityOn()
registered_image_scaled = hmif.Execute(\
				sitk.Cast(sitk.RescaleIntensity(registered_image),sitk.sitkUInt16),moving_image)
sitk.WriteImage(registered_image_scaled, moving_img_filename+".registered.nii")
#reg_image = sitk.ReadImage(moving_img_filename+".registered.nii")
#cimg = sitk.Compose(static_image,reg_image)
#sitk.WriteImage(cimg,image_stacks_directory+"Average_template_registered_image_overlay.nii")
imfilter.PrintParameterMap()
""" End Register-at-once """
#%%
""" Export Determinant of Jacobian (local contraction/expansion)"""
#tform = sitk.TransformixImageFilter()
#tmap = imfilter.GetTransformParameterMap()
#tform.SetTransformParameterMap(tmap)
#tform.ComputeDeformationFieldOn()
#tform.ComputeDeterminantOfSpatialJacobianOn()
#tform.SetMovingImage(moving_image)
#tform.SetOutputDirectory(sample_directory+'deformation_field')
#tform.Execute()
#deformationField = tform.GetDeformationField()
#sitk.WriteImage(sitk.Cast(sitk.RescaleIntensity(deformationField),sitk.sitkVectorUInt16), deformation_directory+"deformationField.nii")
""" End Export Determinant of Jacobian (local contraction/expansion)"""
