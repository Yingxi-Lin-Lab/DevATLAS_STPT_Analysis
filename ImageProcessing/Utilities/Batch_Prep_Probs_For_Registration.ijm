//Script to transform probability maps to nifti files that have the correct attributes for registration

//Gets the location where probability maps and registration directories are stored from the user,
//Searches for matches between samples in the probability map dir and the registration dir.
//If a sample exists in both directories, it is processed, otherwise it is not.

//Nifti metadata parameters are for brain samples, other tissues may need adjustment

//Main
prob_dir = getDir("Probability map directory");
reg_dir = getDir("Registration directory");

save_tif_flag = false; //flag on whether to save the probs as tif

//Set overwrite to true or false to re-process existing completed files (true) or skip them (false)
set_overwrite = false;

process_registration_dirs(reg_dir);
print("Registration file prep completed");
//End main


//functions
function ats(array, delimiter){
	string = "";
	for (i = 0; i < array.length; i++) {
		string = string + delimiter + array[i];
	}
	return string;
}
function in(element,list){
	//implementation of Array.filter for versions older than 1.53f
	listString = "o" + ats(list,",");
	listString = replace(listString,element,"*");
	list_ = split(listString,"*");
	if(list_.length < 2){
		return false;
	}
	else{
		return true;
	}
}

function get_labels(probmap_dir){
	//compile a list of all probability channels by searching through the directory
	probmap_list = getFileList(probmap_dir);
	labels = ""; //store as a string so size is dynamic..
	for(i=0; i < probmap_list.length; i++){
		filepath = probmap_dir + probmap_list[i];
		fName = split(probmap_list[i], "_");
		index = fName.length - 1;
		probLabel =  fName[index];
		labels_ = split(labels,",");
		probLabel_int = split(probLabel,".");
		plInt = probLabel_int[0];
		is_int = parseInt(plInt);
		if(!in(probLabel, labels_)&& !isNaN(is_int)){
			labels = labels + probLabel + ",";
		}
	}
	print(labels);
	labels_ = split(labels,",");
	labels_ = Array.deleteIndex(labels_, labels_.length-1); //last index is blank
	return labels_;
}
function stack_probs(label, probmap_dir){
	//get list of all individual prob map slices for each predicted class and stack them
	probmap_list = getFileList(probmap_dir);
	//filename_string_ = split(probmap_list[0],"_");
	//filename_string_ = Array.deleteIndex(filename_string_, filename_string_.length-1);
	//filename_string = ats(filename_string_, "_");
	stackName = "/Probabilities_" + toString(label)+ ".tif";
	strlabel = toString(label);
	for(i=0; i <probmap_list.length; i++){
		filepath = probmap_dir + probmap_list[i];
		fName = split(probmap_list[i], "_");
		index = fName.length - 1;
		probLabel =  fName[index];
		print(strlabel);
		if(probLabel == strlabel){
			open(filepath);
			}

	}
	
	run("Images to Stack");
}

function prob_to_nii(outfile){
	//converts probstack to nii and saves it
	if(save_tif_flag){
		saveAs("TIFF", outfile);
	}
	run("Select None");
	run("8-bit");
	im_h = getHeight();
	run("Properties...", "channels=1 slices=" + toString(nSlices) + " frames=1 pixel_width=1 pixel_height=1 voxel_depth=1.0000");
	run("Reslice [/]...", "output=1.000 start=Bottom");
	run("Properties...", "channels=1 slices="+toString(im_h)+" frames=1 pixel_width=0.0015 pixel_height=0.075 voxel_depth=0.0015");


	run("NIfTI-1", "save="+outfile);
	run("Close All");
}

function process_registration_dirs(reg_dir){
	reg_list = getFileList(reg_dir);
	for (i = 0; i < reg_list.length; i++) {
		if(File.isDirectory(reg_dir+reg_list[i]) && lengthOf(reg_list[i]) == 5){
			output_dir = reg_dir + reg_list[i] + "/fullres/";
			probmap_dir = prob_dir + reg_list[i];
			if(File.exists(probmap_dir)){
				labels = get_labels(probmap_dir);
				prob_files = newArray(labels.length);
				for (j = 0; j < labels.length; j++){
					print(labels[j]);
					label = split(labels[j],".");
					outfile = output_dir + "Probabilities_" + label[0] + ".nii";
					if(!File.exists(outfile)){
						//overwrite is off
						stack_probs(labels[j], probmap_dir);						
						prob_to_nii(outfile);
					}
					else if(set_overwrite){
						//overwrite is true
						print("Existing file found, overwrite is set to true, begining to overwrite existing file..");
						stack_probs(labels[j], probmap_dir);
						prob_to_nii(outfile);
					}
					else {
						//overwrite is off
						print("EXISTING FILE ALREADY MADE, overwrite is set to false, skipping file");
					}


					prob_files[j] = "Probabilities_" + label[0] + ".nii";
				}

				transformix_prob_string = "filenames8 = [";
				for (k=0; k<prob_files.length; k++){
					transformix_prob_string = transformix_prob_string + "\n    sample_directory+\""+prob_files[k]+"\", \\";
				}
				transformix_prob_string = transformix_prob_string + "]";

				transformix_script = File.openAsString(File.getParent(output_dir)+"/transformix_apply.py");
				//hack to reassign filenames 8 to the correct values for the sample. Basically done this way to avoid some really annoying string logic
				//while allowing the default transformix file to have some info about the correct structure
				transformix_script = replace(transformix_script, "'''End Specify Input Files'''", transformix_prob_string);

				File.saveString(transformix_script, File.getParent(output_dir)+"/transformix_apply.py");
			}
		}

	}
}

