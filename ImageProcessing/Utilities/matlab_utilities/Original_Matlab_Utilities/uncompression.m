function uncompression(varargin)

	input_directory=varargin{1};
	cb1val=varargin{2};
	cb2val=varargin{3};
	cb3val=varargin{4};
	cb4val=varargin{5};

	homedir = pwd;
	
	uncompressed_dir = strcat(input_directory,'/uncompressed');
	bkup_dir = strcat(input_directory,'/backup_unflipped');
	
	chans = [1 2 3];
	cd(input_directory);

	% ----- PARALLEL POOL SETUP -----------------------------------------------
	npools = floor(feature('numCores')*0.9); % defaults to 9/10 of available cores on this machine
	warning('off','all');
 	parpool(npools);
	warning('on','all');
	% ----- END PARALLEL POOL SETUP -------------------------------------------

	% Performing flip operation 
	if(cb1val == 1)

		% make backup directory if not already exist
		if ~exist(bkup_dir,'dir')
			mkdir(bkup_dir);
			if isunix
				eval(['!chmod g+rwx ' '''' bkup_dir '''' ';']);
			end
		end

		template = '*_ch*.tif';
        	allfiles = dirbyname(template);
		strArr = string(allfiles);
		
		% Start progressbar
		%prog.what = 'Flipping Sections';
		%prog.max=length(cat(1,allfiles{:}));
		%prog.progress=0;
		%prog = progress_bar(prog);

        	pbar = parfor_progressbar(length(allfiles),'Please wait','Name',['Flipping Sections']);
		parfor i=1:length(strArr)	
			given_input=char(strArr(i));
			bkup_file = strcat(bkup_dir,'/',given_input);
			copyfile([given_input],[bkup_file]);
			a = imread(given_input);
			a = flipdim(a,2);
			outfile = given_input;
			imwrite(a,outfile,'tiff');

			%prog.progress = prog.progress+1;
			%prog = progress_bar(prog);
			pbar.iterate;
		end
		close(pbar);
	end

	if(cb4val == 1)
		
		% make uncompressed directory if not already exist
		if ~exist(uncompressed_dir,'dir')
			mkdir(uncompressed_dir);
			if isunix
				eval(['!chmod g+rwx ' '''' uncompressed_dir '''' ';']);
			end
		end

		for i = 1:length(chans)
			% Get files for each channel
			template = sprintf('*ch%02d*.tif', chans(i));	
			files{i} = dirbyname(template);	
		
			% Create directory for each channel to copy Stitched sections
			dirname_template = sprintf('Ch%d_Stitched_Section',chans(i));
			if ~exist(dirname_template,'dir')
				mkdir(dirname_template);
				if isunix
					eval(['!chmod g+rwx ' '''' dirname_template '''' ';']);
				end
			end

			% Gets the name of input folder. Each input file is of the format
			% foldername_SectionNumber_LayerNumber_ChannelNumber
			[pathstr,infolder,ext] = fileparts(input_directory);

			% Start progressbar
			%prog_template = 'Uncompressing and Copying images from ch%d to folder %s';
			%prog.what=sprintf(prog_template, chans(i), dirname_template);
			%prog.max=length(cat(2,files{:}));
			%prog.progress=0;
			%prog = progress_bar(prog);

        		pbar = parfor_progressbar(length(files{1}),'Please wait','Name',['Uncompressing and Copying images from ch' chans(i) ' to folder ' dirname_template]);
			% This part of the code performs uncompression and copied input tiff files
			% to respective channel folders
			strArr = string(files{i});
			parfor j = 1:length(strArr)
				given_input=char(strArr(j));
				[path,name,ext]=fileparts(given_input);

				% Splits input filename as "foldername"+"_SectionNumber_LayerNumber_ChannelNumber"
				C=strsplit(name,infolder);
				C1=strsplit(C{2},'_');

				formatSpec='%1$s_%4$s_';
				section_number = sprintf('S%06d',j);
				formatted_input = sprintf(formatSpec,C1{:});

				% formatted file /foldername_ChannelNumber_SectionNumber
				formatted_file = strcat('/',infolder,formatted_input,section_number,'.tif');

				% To be copied to individual channel directory
				to_copy=strcat(dirname_template,formatted_file);

				a = imread(given_input);
				outfile = strcat('uncompressed/',given_input);
				imwrite(a,outfile,'tiff','Compression','none');

				copyfile([outfile],[to_copy]);

				%prog.progress = prog.progress+length(files);
				%prog = progress_bar(prog);

				pbar.iterate;
			end
			close(pbar);
		end
	else
		if(cb2val == 1)
			% make uncompressed directory if not already exist
			if ~exist(uncompressed_dir,'dir')
				mkdir(uncompressed_dir);
				if isunix
					eval(['!chmod g+rwx ' '''' uncompressed_dir '''' ';']);
				end
			end
			template = '*_ch*.tif';
            		allfiles = dirbyname(template);
			strArr = string(allfiles);
		
			% Start progressbar
			%prog.what = 'Uncompressing input files';
			%prog.max=length(cat(1,allfiles{:}));
			%prog.progress=0;
			%prog = progress_bar(prog);

        		pbar = parfor_progressbar(length(allfiles),'Please wait','Name',['Uncompressing input files']);
			parfor i=1:length(strArr)	
				given_input=char(strArr(i));
				a = imread(given_input);
				outfile = strcat('uncompressed/',given_input);
				imwrite(a,outfile,'tiff','Compression','none');

				%prog.progress = prog.progress+1;
				%prog = progress_bar(prog);
				
				pbar.iterate;
			end
			close(pbar);
		end

		if(cb3val == 1)
			for i = 1:length(chans)
				% Get files for each channel
				template = sprintf('*ch%02d*.tif', chans(i));	
				files{i} = dirbyname(template);	
		
				% Create directory for each channel to copy Stitched sections
				dirname_template = sprintf('Ch%d_Stitched_Section',chans(i));
				if ~exist(dirname_template,'dir')
					mkdir(dirname_template);
					if isunix
						eval(['!chmod g+rwx ' '''' dirname_template '''' ';']);
					end
				end

				% Gets the name of input folder. Each input file is of the format
				% foldername_SectionNumber_LayerNumber_ChannelNumber
				[pathstr,infolder,ext] = fileparts(input_directory);
	
				% Start progressbar
				prog_template = 'Copying images from ch%d to folder %s';
				%prog.what=sprintf(prog_template, chans(i), dirname_template);
				%prog.max=length(cat(2,files{:}));
				%prog.progress=0;
				%prog = progress_bar(prog);

        			pbar = parfor_progressbar(length(files{1}),'Please wait','Name',[sprintf(prog_template, chans(i), dirname_template)]);
				
				% This part of the code performs uncompression and copies input tiff files
				% to respective channel folders
				strArr = string(files{i});
				parfor j = 1:length(strArr)
					given_input=char(strArr(j));
					[path,name,ext]=fileparts(given_input);
	
					% Splits input filename as "foldername"+"_SectionNumber_LayerNumber_ChannelNumber"
					C=strsplit(name,infolder);
					C1=strsplit(C{2},'_');

					formatSpec='%1$s_%4$s_';
					section_number = sprintf('S%06d',j);
					formatted_input = sprintf(formatSpec,C1{:});

					% formatted file /foldername_ChannelNumber_SectionNumber
					formatted_file = strcat('/',infolder,formatted_input,section_number,'.tif');

					% To be copied to individual channel directory
					outfile=strcat(dirname_template,formatted_file);

					a = imread(given_input);
					imwrite(a,outfile,'tiff','Compression','none');

					%prog.progress = prog.progress+length(files);
					%prog = progress_bar(prog);
					pbar.iterate;
				end
			end
			close(pbar);
		end
		
	end

	delete(gcp('nocreate'));
	cd(homedir);
end
