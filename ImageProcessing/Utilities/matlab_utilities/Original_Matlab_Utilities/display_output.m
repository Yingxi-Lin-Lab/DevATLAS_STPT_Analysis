function display_output(outdir)
	imFiles = dir(outdir);  % the folder in which ur images exists
	for i = 3 : length(imFiles)
	    filename = fullfile(imFiles(i).folder,imFiles(i).name);
	    I = imread(filename);
	    figure('Name',imFiles(i).name), imshow(I);
	end
end
