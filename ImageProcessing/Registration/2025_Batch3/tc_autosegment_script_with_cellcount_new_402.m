% tc autosegment takes in a single average template brain, the associated
% segmentation (indexed image, same dimensons as the template brain) and a
% list of input images to process.
% Its output is an array of n brain areas (from segmentation) by X brains
% (same length as input array).

% NOTE: initial design is to have a single "RGB" file for each brain rather
% than individual channels (which is probably better long-term)

% input_brains is a cell array of strings containing FULL PATH to the
% registered input brains

addpath(genpath('../../Utilities/matlab_utilities/Original_Matlab_Utilities'));
homedir = pwd
average_template = '../../Templates/T_P08_STPT_7071x4904x153_u16.tif';
atlas_segmentation = '../../Templates/L_P08_STPT_7071x4904x153_u16.tif';

sample_numbers = "402";
sample_number_array = split(sample_numbers,",");

%Parameters for Voronoi-Otsu labeling (without the voronoi part because,
%strictly, we don't need full masks for counts... But if we wanted other
%cell shape stats then it might be useful to add that in in the future :))
cell_detection_sigma = 2.0;
cell_outline_sigma = 2.0;


input_brain_dirs = {};

for i = 1:size(sample_number_array)
    
    sample_path = fullfile(homedir,join(['S',sample_number_array(i)],""),'fullres'); %assumes pwd is in registration folder for given samples
    input_brain_dirs{i} = char(sample_path);

end

input_chans = { 'Probabilities_3_crop_registered.tif'};
%disp(length(input_chans))           
%img_template = loadTiffStack(average_template);
img_segmentation = loadTiffStack(atlas_segmentation);

regions = unique(img_segmentation(:));% unique indices in 3d template image
n_regions = length(regions);
n_inputbrains = length(input_brain_dirs);
master_lut_sz = [n_regions,2,n_inputbrains];
master_cellarray_raw = cell([1 size(img_segmentation,4)]);
master_cellarray_vol = cell([1 size(img_segmentation,4)]);
master_cellarray_normalized = cell([1 size(img_segmentation,4)]);
master_cellarray_cell_count = cell([1 size(img_segmentation,4)]);
lr_dim = 2; % dimesion with l/r symmetry
lr_point = floor(size(img_segmentation,lr_dim)/2); % midway point defining l/r


%npools = floor(feature('numCores')*0.9); % defaults to 9/10 of available cores on this machine
%warning('off','all');
parpool(10);
warning('on','all');
pbar = parfor_progressbar(size(img_segmentation,3),'Please wait','Name',['Calculating segmentation']);
parfor i = 1:size(img_segmentation,3) %number of 2d frames
    
    tic
    this_im = zeros([size(img_segmentation,1) size(img_segmentation,2) length(input_chans)]);
    this_lut = NaN([n_regions,2,n_inputbrains,length(input_chans)]);
    this_vol = NaN([n_regions,2,n_inputbrains,length(input_chans)]);
    this_vol_mm3 = NaN([n_regions,2,n_inputbrains,length(input_chans)]);
    this_normalized_lut = NaN([n_regions,2,n_inputbrains,length(input_chans)]);
    this_cell_count = NaN([n_regions,2,n_inputbrains,length(input_chans)]);

    for j = 1:n_inputbrains
        for k = 1:length(input_chans)                   
            filestr = dirbyname([input_brain_dirs{j} filesep input_chans{k}]);
            this_im(:,:,k) = loadTiffStack([input_brain_dirs{j} filesep filestr{1}],i);

        end
        for m = 1:n_regions
            region_mask = img_segmentation(:,:,i) == regions(m);
            if sum(region_mask(:))==0
                this_lut(m,:,j,:) = 0;
                this_normalized_lut(m,:,j,:) = 0;
                continue
            end
            for n = 1:2 % for l/r
                region_mask = img_segmentation(:,:,i) == regions(m);
                if n == 1
                    if lr_dim == 2
                        region_mask(:,lr_point+1:end)=0;
                    elseif lr_dim == 1
                        region_mask(lr_point+1:end,:)=0;
                    end
                else
                    if lr_dim == 2
                        region_mask(:,1:lr_point) = 0;
                    elseif lr_dim == 1
                        region_mask(1:lr_point,:) = 0;
                    end
                end

                for kk = 1:length(input_chans)

                    tmp = this_im(:,:,kk); %Image slice to perform analysis on
                    
                    %Compute mask statistics
                    thesevals = squeeze(tmp(region_mask(:))); % raw pixel intensity
                    this_lut(m,n,j,kk) = nansum(thesevals)/(2^8-1);
                    this_vol(m,n,j,kk) = numel(thesevals);
                    this_vol_mm3(m,n,j,kk) = numel(thesevals)*0.0015*0.0015*0.075; % Convert voxels to cubic mm
                    this_normalized_lut(m,n,j,kk) = this_lut(m,n,j,kk)/this_vol_mm3(m,n,j,kk);
                    
                    %%Start "Voronoi"-Otsu labeling
                    %1) Spot detection:
                    cell_maxima_image = imgaussfilt(tmp, cell_detection_sigma);
                    cell_maxima_image = imboxfilt(cell_maxima_image);
                    cell_maxima_image = imregionalmax(cell_maxima_image);
                    %2) Spot filtering:
                    cell_outline_image = imgaussfilt(tmp, cell_outline_sigma);
                    %graythresh uses the function imhist which is not
                    %outputting the correct counts (3x larger)
                    %th = graythresh(cell_outline_image);

                    %get the threshold value
                    bins = [0 0.5:1:254.5 255];
                    counts = histcounts(cell_outline_image,bins)';
                    th = otsuthresh(counts);
                    
                    %threshold the image
                    cell_outline_image_bin = cell_outline_image > th*255;
                    %cell_outline_image_bin = imbinarize(cell_outline_image, th);

                    cell_maxima_image = cell_maxima_image .* cell_outline_image_bin;
                    %%End labeling

                    apply_mask_blank = cell_maxima_image .* region_mask;
                    this_cell_count(m,n,j,kk) = sum(apply_mask_blank, 'all');
                end
            end 
        end
    end
    master_cellarray_raw{i} = this_lut;
    master_cellarray_vol{i} = this_vol_mm3;
    master_cellarray_normalized{i} = this_normalized_lut;
    master_cellarray_cell_count{i} = this_cell_count;
    toc
    pbar.iterate();
end
delete(gcp('nocreate'));
delete(pbar);

%% Assemble basic arrays from assemblys
master_lut = cat(5, master_cellarray_raw{:});
master_lut = nansum(master_lut,5);
master_vol = cat(5, master_cellarray_vol{:});
master_vol = nansum(master_vol,5);
master_norm = master_lut./master_vol;

norm_master_lut = bsxfun(@rdivide, master_norm, nanmax(master_norm,[],1));
norm_master_lut(isnan(norm_master_lut))=0;

master_cell_count = cat(5, master_cellarray_cell_count{:});
master_cell_count = nansum(master_cell_count,5);

save('master_lut_Cellcount_402.mat', 'regions','master_lut','master_norm','master_vol','master_cell_count');

