%% Function to read the Mosaic header file and get [x y z]resolution values
function um_pix = read_header_file(indir)

	um_pix=[];
	if(ischar(indir))
		filepath=strcat(indir,'/*Mosaic_*.txt');
		mosaicfile=dir(filepath);
		mosaicfile_complete=fullfile(mosaicfile.folder,mosaicfile.name);
		fileID=fopen(mosaicfile_complete,'r');
		x=textscan(fileID,'%s');
		A=[x{:}];

		x_index=find(contains(A,'xres:'));
		y_index=find(contains(A,'yres:'));
		
		sectionres_index=find(contains(A,'sectionres:'));
		layers_index=find(contains(A,'layers:'));

		xres=string(A(x_index,1));
		x=strsplit(xres,':');
		x_value=str2double(x(2));
	
		yres=string(A(y_index,1));
		y=strsplit(yres,':');
		y_value=str2double(y(2));

		secres=string(A(sectionres_index,1));
		sectionres=strsplit(secres,':');
		sectionres_value=str2double(sectionres(2));

		layers=string(A(layers_index,1));
		layers_array=strsplit(layers,':');
		layers_value=str2double(layers_array(2));

		z_value=sectionres_value/layers_value;
		
		um_pix=[x_value y_value z_value];
		fclose(fileID);
	end
	um_pix;
end
