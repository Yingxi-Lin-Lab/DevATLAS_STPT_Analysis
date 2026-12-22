addpath(genpath('../../../Utilities/matlab_utilities/nifti_and_analyze_tools'));
%% raw_nii_adjust
[~,name,~] = fileparts(pwd);
sample_number = name;
sample_directory = './fullres/';
filenames = {[sample_directory sample_number '_RawCh0_fullres.nii'],...
			[sample_directory sample_number '_RawCh2_fullres.nii'],...
			[sample_directory sample_number '_RawCh1_fullres.nii'],...
};
%%
for i = 1:length(filenames)
	nii = load_nii(filenames{i});
	nii.img = uint16(nii.img);
	nii = rmfield(nii,'original');
	nii.hdr.dime.datatype = 512;
	nii.hdr.dime.scl_inter = 0;
	save_nii(nii,filenames{i});
end

exit;