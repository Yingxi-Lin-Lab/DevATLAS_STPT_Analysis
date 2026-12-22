//Takes a list of sample numbers an a registration directory as input
//Ouptuts per sample registration directories & raw channel nii files

//Reslices brain samples to the correct shape for registration and saves them as NIFTI files
//NIFTI dimensions are hard coded for brains. Other samples may need adjustment


//***This script is set up to be run on Linux on biohpc. Changes will be required to run it on windowsOS
//So... just run it on biohpc


//directory with copies of the base scripts for registration (registration utilities)
registration_script_dir = getDir("Registration Utilities dir");

//Select the directory to search for the  downsampled_1p5xy max projection directories in
//max_dir_1 = "/project/TIBIR/Ramirez_lab/shared/AutoStitched Data TC1/AutoStitched Data TC1/"; // if you want to hardcode
max_dir_1 = getDir("tissuecyte imgs");
//max_dir_2 = getDir("tissuecyte imgs tc2");  //multi max dir example

//You can add additional "Max dir" directories to search in by getting the directory similar to above,
//and running an additional recurse_data_directories in main. 

//downsample subdirectory names (since sometimes the subdirectory will have a different name ie. downsampled_1p5xy_1 instead )
//If both directories are present, down_dir_1 takes precedence
down_dir_1 = "downsample_1p5xy_1";
down_dir_2 = "downsample_1p5xy";

//***edits here if needed
//Set overwrite to true or false to re-process existing completed files (true) or skip them (false)
set_overwrite = false;
//flag to determine if you want to automatically create elastix, transformix, and slurm job scripts
prepare_scripts_flag = true;
//flag to determine if you want to automatically create ilastik slurm job scripts
prepare_ilastik_files_flag = true;

//Output directory
outdir = getDir("Output Directory");

//main `````````````````
sample_list = get_input();
recurse_data_directories(max_dir_1, sample_list);
//recurse_data_directories(max_dir_2, sample_list); //multi max dir example

run("Close All");
showMessage("Script Complete", "All processing steps are done.");

//functions ``````````````````````

function get_input(){
	//take sample number inputs and return them as an array
	Dialog.create("Sample Numbers");
	Dialog.addMessage("Write sample numbers as a comma separated list, no spaces, no 'S'.\n");
	Dialog.addString("Samples: ", "");
	Dialog.show();

	sample_string = Dialog.getString();
	sample_string_ = split(sample_string, ",");

	print(sample_string);
	return sample_string_;
}

function recurse_data_directories(dir, sample_list){
	//Go through the Max img directories and look for the samples, then prep them
	directory = dir;
	directory_list = getFileList(directory);

	print("Recursing through directories..."+directory);
	if(directory_list.length > 0){
		
		for (i = 0; i < directory_list.length; i++) {
			
			if(File.isDirectory(directory+directory_list[i])){
					new_directory = directory+directory_list[i];
					recurse_data_directories(new_directory, sample_list);
					check_folder_and_process(directory+directory_list[i], directory_list[i], sample_list);
					
			}
				
		}
			
	}
			
}


function check_folder_and_process(path, directory_name, sample_list){
	//Checks to see if the folder is for one of the samples to process, and if so, calls the processing function
	
	//get sample name from directory name
	sample_split = replace(directory_name, "Sample", "*");
	sample_split_ = split(sample_split, "*");
	under_split_ = split(sample_split_[sample_split_.length-1], "_");

	for(j =  0; j < sample_list.length; j++){
		if ( sample_list[j] == under_split_[0] ){
			print(directory_name);
			//Find a sample matching one of the ones in the list
			//Then search for downsample directories

			proj_dir_1 = path + down_dir_1 + "/";
			proj_dir_2 = path + down_dir_2 + "/";
						
			if(File.isDirectory(proj_dir_1)){
				print("Downsample Dir found");
				downsample_path = proj_dir_1;
				//find the name of the first image
				first_image_ = getFileList(proj_dir_1);
				first_image = first_image_[0];
				//send filepath to prepping function
				bioformats_path = proj_dir_1 + first_image;
				prep_registration_images(bioformats_path, sample_list[j],downsample_path);
							
			}
			else if(File.isDirectory(proj_dir_2)){
				print("Downsample Dir found");
				downsample_path = proj_dir_2;
				first_image_ = getFileList(proj_dir_2);
				first_image = first_image_[0];

				bioformats_path = proj_dir_2 + first_image;
				prep_registration_images(bioformats_path, sample_list[j],downsample_path);
			}
			else{
				print("downsample dir not found");
			}
				
		}
	}	
}

function prep_registration_images(path, sample_number,downsample_path){
	
	//Take the filepath to the first downsampled image, run the bioformats importer, and reslice & save the stack as nifti in the correct dimensions
	print("Starting Prep");
	outdir_list = getFileList(outdir);
	sample_dir = outdir+ "/S" + sample_number;
	sample_dir_exists = false;

	for (i = 0; i < outdir_list.length; i++) {
		//check if sample dir exists
		number_only_ = split(outdir_list[i],"S");
		number_only__ = split(number_only_[number_only_.length-1], "/");
		if(number_only__[0] == sample_number){
			if(File.isDirectory(outdir+outdir_list[i])){
				sample_dir_exists = true;
			}
		}
	}

	if(!sample_dir_exists){
		//If it doesn't, make the directory first and then prep files
		print("No existing registration sample found, begininng preparation..");
		File.makeDirectory(sample_dir);
		File.makeDirectory(sample_dir + "/fullres");
		im_H = reslice_images(sample_dir, path);
		if(prepare_scripts_flag){
			prepare_script_files(sample_dir, sample_number, im_H,downsample_path);
		}
		print("Registration file prep for sample completed");
	}
	else if(set_overwrite && sample_dir_exists){
		//If it does, but we have set_overwrite=true, prep the samples and overwrite the existing dir
		print("Existing registration sample found, overwrite is set to true, beggining prep to overwrite existing sample..");
		im_H = reslice_images(sample_dir, path);
		if(prepare_scripts_flag){
			prepare_script_files(sample_dir, sample_number, im_H,downsample_path);
		}
		print("Registration file prep for sample completed");
	}
	else{
		//otherwise, the sample has already been made previously, so we skip the sample
		print("Existing registration sample found, overwrite is set to false, skipping sample");
	}
	
	
	
}

function reslice_images(sample_dir, path){
	// run the reslice functions, returns image height for future use
	
	final_output_dir = sample_dir + "/fullres/";

	bioformats_string = "open=[" + path + "] color_mode=Default group_files rois_import=[ROI manager] split_channels view=Hyperstack stack_order=XYCZT axis_1_number_of_images=190 axis_1_axis_first_image=1 axis_1_axis_increment=1 contains=[]";
	run("Bio-Formats Importer", bioformats_string);
	
	im_H = toString(getHeight());

	//reslice files
	for (i = 0; i < 3; i++) {
		title = getTitle();
		ch = replace(title, "C=", "*");
		ch_ = split(ch,"*");
		ch = ch_[1];
		sample_ = split(title,"_");
		sample_ = split(sample_[1],"e");
		sample = sample_[1];
	
		new_name = "S"+sample+"_"+"RawCh"+ch+"_fullres";
		rename(new_name);
		outfile = final_output_dir + new_name + ".nii";
	
		Stack.setXUnit("px");
		width = getWidth();
		height = getHeight();
		//It is important to make sure properties are set correctly, registration will fail otherwise
		run("Properties...", "channels=1 slices=" + toString(nSlices) + " frames=1 pixel_width=1 pixel_height=1 voxel_depth=1.0000");
		run("Reslice [/]...", "output=1.000 start=Bottom");
		run("Properties...", "channels=1 slices=" + toString(height) + " frames=1 pixel_width=0.0015 pixel_height=0.075 voxel_depth=0.0015");
		
		run("NIfTI-1", "save="+outfile);
		close();
		close();
	}
	return im_H;
}

function find_index_in_array(array, value){
	for (i = 0; i < array.length; i++) {
		if (array[i] == value){
			return i;
		}
	}

	return -1;
}

function prepare_script_files(sample_dir, sample_number, im_H,downsample_path){
	//Copies relevent registration scripts to the correct location, and modifies them for the correct sample
	//Uses Linux commands
	print("Preparing elastix files...");
	exec("cp", 	registration_script_dir+"Python/simple_elastix.py", sample_dir);
	exec("cp", 	registration_script_dir+"Python/transformix_apply.py", sample_dir);
	exec("cp", 	registration_script_dir+"Fullres_Folder/raw_nii_adjust_script.m", sample_dir);
	
	if(prepare_ilastik_files_flag){
		//check if ilastik directory exists, if not make the ilastik folder
		if(!File.isDirectory(File.getParent(outdir)+"/Ilastik")){
			if(!File.isDirectory(File.getParent(outdir)+"/ilastik")){
				print("No existing ilastik folder found, creating folder now..");
				File.makeDirectory(File.getParent(outdir)+"/Ilastik");
				ilastik_folder = "/Ilastik/";
				ilastik_dir = File.getParent(outdir)+ilastik_folder;
			}
			else{
				ilastik_folder = "/ilastik/";
				ilastik_dir = File.getParent(outdir)+ilastik_folder;
			}
		}
		else{
			ilastik_folder = "/Ilastik/";
			ilastik_dir = File.getParent(outdir)+ilastik_folder;
		}
		exec("cp", 	registration_script_dir+"BASH/BASH_Ilastik/Slurm-Export-Ilastik1p4p1-S###.txt", ilastik_dir);
		exec("cp", 	registration_script_dir+"BASH/BASH_Ilastik/execution_ilastik1p4p1.sh", ilastik_dir);	
	}

	sample_dir_ = split(sample_dir, "/");
	analysis_index = find_index_in_array(sample_dir_, "analysis");
	analysis_folder_ = Array.slice(sample_dir_, analysis_index+1, sample_dir_.length-2);
	analysis_folder = String.join(analysis_folder_, "/");
	
	
	//update elastix file
	simple_elastix = File.openAsString(sample_dir + "/simple_elastix.py");
	simple_elastix = replace(simple_elastix, "\\[\\[INPUT SAMPLE NUMBER ONLY\\]\\]", sample_number);
	simple_elastix = replace(simple_elastix, "\\[\\[ANALYSIS PROJECT DIRECTORY\\]\\]", analysis_folder);
	
	if (im_H == 4023){
		simple_elastix = replace(simple_elastix, "5657x3923x190", "5801x4023x190");
	}
	
	File.saveString(simple_elastix, sample_dir + "/simple_elastix.py");
	
	//update transformix file
	transformix_apply = File.openAsString(sample_dir + "/transformix_apply.py");	
	transformix_apply = replace(transformix_apply, "\\[\\[INPUT SAMPLE NUMBER ONLY\\]\\]", sample_number);
	transformix_apply = replace(transformix_apply, "\\[\\[ANALYSIS PROJECT DIRECTORY\\]\\]", analysis_folder);
	
	if (im_H == 4023){
		transformix_apply = replace(transformix_apply, "5657x3923x190", "5801x4023x190");
	}
	
	File.saveString(transformix_apply, sample_dir + "/transformix_apply.py");

	//run rawnii adjust script
	print("running external matlab script...");
	exec(registration_script_dir+"/BASH/BASH-Utility/run_rawniiadjust.sh", sample_dir);

	print("external matlab process completed. creating SLURM job scripts..");
	//create SLURM job scripts

	slurm_script = File.openAsString(registration_script_dir+"/BASH/wbmf_image_registration&transformix-S###.txt");
	slurm_script = replace(slurm_script, "###", sample_number);
	slurm_script = replace(slurm_script, "\\[\\[ANALYSIS DIRECTORY HERE\\]\\]", analysis_folder);

	File.saveString(slurm_script, File.getParent(sample_dir) + "/wbmf_image_registration&transformix-S"+sample_number+".txt");

	if(prepare_ilastik_files_flag){
		tc_folder=substring(downsample_path,indexOf(downsample_path,"TC"));
		tc_folder_number=substring(tc_folder,0,indexOf(tc_folder,"/"));
		downsample_folder=substring(downsample_path,lastIndexOf(downsample_path,tc_folder_number)+lengthOf(tc_folder_number),lastIndexOf(downsample_path,"/"));

		ilastik_slurm=File.openAsString(ilastik_dir + "Slurm-Export-Ilastik1p4p1-S###.txt");
		ilastik_slurm = replace(ilastik_slurm, "\\[\\[ILP FILE DIRECTORY HERE\\]\\]", analysis_folder+ilastik_folder);
		ilastik_slurm = replace(ilastik_slurm, "\\[\\[S###\\]\\]", "S"+sample_number);
		ilastik_slurm = replace(ilastik_slurm, "\\[\\[ANALYSIS DIRECTORY NAME HERE\\]\\]", analysis_folder);
		ilastik_slurm = replace(ilastik_slurm, "\\[\\[TC#\\]\\]", tc_folder_number);
		ilastik_slurm = replace(ilastik_slurm, "/\\[\\[EX_DOWNSAMPLE_FOLDER\\]\\]", downsample_folder+"/");
		File.saveString(ilastik_slurm, File.getParent(sample_dir) + "/Slurm-Export-Ilastik1p4p1-S"+sample_number+".txt");
	}

	print("Finished preparing files.");
}
