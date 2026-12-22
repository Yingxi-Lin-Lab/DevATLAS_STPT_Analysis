% If loading old dataset, start here.
load('master_lut_Cellcount.mat');

addpath(genpath('/project/TIBIR/Ramirez_lab/shared/analysis/Registration_Utilities/Scripts/Matlab'))
addpath(genpath('/project/TIBIR/Ramirez_lab/shared/analysis/Registration_Utilities/Structure Lists'))
addpath(genpath('Z:/shared/analysis/Registration_Utilities/Scripts/Matlab'))
addpath(genpath('Z:/shared/analysis/Registration_Utilities/Structure Lists'))

addpath(genpath('Z:/project/TIBIR/Ramirez_lab/shared/analysis/JXue_2025_Batch1/Templates'))

%  Use metadata about regions to assign region definitions to IDs
idx_lookup_file = 'CCFv3_Ontology_Structure_u16.xlsx';
%[~,~,tmp] = xlsread(idx_lookup_file); % should have variable "ANO_lookup"
tmp = readtable(idx_lookup_file);
tmp = table2cell(tmp);
lookup_headers = tmp(1,:);
lookup_table = tmp(1:end,:);
clear tmp;
%idx_our_annotation_col = find(strcmp(lookup_headers,'INTEGER VALUE IN ANNOTATION FILE')); % has info about indices in OUR annotation file
%idx_allen_id_col = find(strcmp(lookup_headers,'INTEGER VALUE IN ALLEN
%NOMENCLATURE')); % has info about Allen IDs1
%idx_allen_atlasid_col = find(strcmp(lookup_headers,'ATLAS ID')); % has info about Allen's internal atlas ID (not typically used)
%labels_full_col = find(strcmp(lookup_headers,'name')); % has full names of regions associated with Allen IDs
%allen_acronym_cols = find(strncmp(lookup_headers,'ACRONYM',7)); % has acronyms (shorthand) of regions associated with Allen IDs
%integerid_cols = find(strcmp(lookup_headers,'acronym')); % has acronyms (shorthand) of regions associated with Allen IDs
master_norm = master_cell_count./master_vol;
%breakout_norm = zeros([size(master_lut,1) size(master_lut,2) size(master_lut,3) size(master_lut,4)]);
region_names = lookup_table(:,5);
region_ids = lookup_table(:,2);
region_acrs = lookup_table(:,5);

%% [[CHANGE PROBABILITY CHANNEL LABELS]]
probability_channels = {'Positive'};

%% Adjust structure lists here:
breakout_region_acronyms = structures_of_interest_all_P7atlas();
%breakout_region_acronyms = structures_of_interest_level2();%uses "" instead of ''
%breakout_region_acronyms = {'IC'};

%% Assemble list of contributing areas to these macro descriptors "common parents"
parent_id=lookup_table(:,11); %region's parent column

[~, region_id_idx] = ismember(breakout_region_acronyms, region_acrs);
breakout_region_ids = region_ids(region_id_idx); %for each region acronym, get its corresponding region id

% 1) compile list of direct children for ea region -> use this to form a
% directed graph representing the hierarchy
% 2) for each breakout region, dfs, for ea node you encounter, check if it has a
% quantification in the master LUT (ie, is present in the regions matrix)
% -> if so grab the index in the regions matrix and add it to the list for
% that breakout region


children_region_ids = breakout_region_ids; %After looping children_region_ids does not contain parent ids
for i = 1:size(breakout_region_ids, 1)
    child_regions = region_ids(cell2mat(parent_id) == breakout_region_ids{i});
    children_region_ids{i} = [child_regions{:}];
end

%%Construct a hierarchy graph to parse
breakout_graph_region_ids = repelem(breakout_region_ids, cellfun(@numel, children_region_ids));
flattened_child_region_ids = [children_region_ids{:}];

hierarchy_graph = digraph([breakout_graph_region_ids{:}], flattened_child_region_ids);
%plot(hierarchy_graph);

aggregate_regions = [];
for i = 1:size(breakout_region_ids, 1)
    full_child_node_list = dfsearch(hierarchy_graph, breakout_region_ids{i});
    [~, quantified_region_idxs] = ismember(full_child_node_list, regions);
    aggregate_regions{i} = quantified_region_idxs(quantified_region_idxs ~= 0);

end

breakout_region_indices = aggregate_regions;

%% MUST BE IN SAME ORDER AS TC_AUTOSEGMENT SAMPLES
sample_numbers = "405,406";
sample_number_array = split(sample_numbers,",");
input_brain_sample = {};
for i = 1:size(sample_number_array,1)
    input_brain_sample{i} = join(['Sample',sample_number_array(i)],"");
end

%% Aggregate data within each breakout_region
breakout_norm = zeros([length(breakout_region_acronyms) size(master_lut,2) size(master_lut,3) size(master_lut,4)]);
breakout_num = zeros([length(breakout_region_acronyms) size(master_lut,2) size(master_lut,3) size(master_lut,4)]);
breakout_denom = zeros([length(breakout_region_acronyms) size(master_lut,2) size(master_lut,3) size(master_lut,4)]);

%scaling_factor = 1000;
scaling_factor = 1;
for i = 1:length(breakout_region_acronyms)
    this_num = [];
    this_denom = [];
    this_norm = [];   
    this_num = master_cell_count(breakout_region_indices{i},:,:,:);
    %this_num = master_cell_count(breakout_region_indices{i},:,:,:);
    this_num = squeeze(sum(this_num,1));
    breakout_num(i,:,:,:) = this_num; %% Added to export this data to the excel spreadsheet
    this_denom = master_vol(breakout_region_indices{i},:,:,:);
    this_denom = squeeze(sum(this_denom,1));
    breakout_denom(i,:,:,:) = this_denom; %% Added to export this data to the excel spreadsheet
   
    this_norm = this_num./this_denom;
    %this_norm = this_num;
    breakout_norm(i,:,:,:) = this_norm*scaling_factor;
end


%% Arrange data into a vector with appropriate group labels
for p = 1:size(probability_channels(:),1)
    g1 = cell(size(breakout_norm)); % hemisphere
    g1(:,1,:,:) = deal({'L'});
    g1(:,2,:,:) = deal({'R'});
    g1 = cat(1,g1(:));
    g2 = cell(size(breakout_norm)); % brain breakout region assembly
    for i = 1:length(breakout_region_acronyms)
        g2(i,:,:,:) = deal(breakout_region_acronyms(i));
    end
    g2 = cat(1,g2(:));
    
    % g3 = cell(size(breakout_norm)); % treatment group
    % for i = 1:length(groups)
    %     g3(:,:,i,:) = deal(group_labels(groups(i)));
    % end
    % g3 = cat(1,g3(:));
    g4 = cell(size(breakout_norm)); % probability channels (machine learning)
    for i = 1:size(master_cell_count,4)
        g4(:,:,:,i) = deal(probability_channels(i));
    end
    g4 = cat(1,g4(:));
    g5 = cell(size(breakout_norm));
    for i = 1:size(master_cell_count,3)
        g5(:,:,i,:) = deal(input_brain_sample(i));
    end
    g5 = cat(1,g5(:));
    arranged_norm = breakout_norm;
    arranged_norm = cat(1,arranged_norm(:));
    
    g6 = cat(1,breakout_num(:));
    
    g7 = cat(1,breakout_denom(:));
    
    %% Perform statistical tests (3-way ANOVA {hemisphere, brain region assembly, treatment group}) on all data
    % p = cell([1 3]); % one per probability channel
    % tbl = cell([1 3]); % one per probability channel
    % stats = cell([1 3]); % one per probability channel
    % for i = 1:2
    %     these = strcmp(probability_channels{i}, g4);
    %     [p{i},tbl{i},stats{i}]=anovan(arranged_norm(these),{g1(these), g2(these), g3(these)},'model','interaction','varnames', {'Hemisphere', 'Brain Region','Treatment group'});
    % end
    
    
    %%Perform statistical tests (2-way ANOVA {hemisphere, brain region assembly}) on all data
    % p = cell([1 2]); % one per probability channel
    % tbl = cell([1 2]); % one per probability channel
    % stats = cell([1 2]); % one per probability channel
    % for i = 1:2
    %     these = strcmp(probability_channels{i}, g4);
    %     [p{i},tbl{i},stats{i}]=anovan(arranged_norm(these),{g1(these), g2(these)},'model','interaction','varnames', {'Hemisphere', 'Brain Region'});
    % end
    %% Write output to .csv file
    filename = ['AtlasP7_' probability_channels{p} '_cellcount_parents_all.xls'];
    %for i = 1:2 % hack - hard coded
    %    sheetname = probability_channels{i};
        these = find(strcmp(probability_channels{p}, g4));
        
        thisarray = cell([length(these) 1]);
        
        thisarray(:,1) = g5(these);
        thisarray(:,2) = g2(these);
        thisarray(:,3) = g1(these);
        %thisarray(:,4) = g3(these);
        
        for j = 1:length(these)
            thisarray(j,4) = {g6(these(j))};
        end
        
        for j = 1:length(these)
            thisarray(j,5) = {g7(these(j))};
        end
        
        for j = 1:length(these)
            thisarray(j,6) = {arranged_norm(these(j))};
        end
        
        
        thisarray(:,7) = g4(these);
        
    %     thisarray(:,2) = g1(these);
    %     thisarray(:,3) = g2(these);
    %     thisarray(:,4) = g3(these);
        %xlswrite(filename,thisarray,sheetname);
        T = cell2table(thisarray,...
            'VariableNames',{'Sample' 'Region_Acronym' 'L_R_Hemisphere' 'Cell_Count' 'Volume' 'Normalized_Cell_Count' 'Probability_channel'});
        writetable(T,filename);
    %end
    
    
    %% Plot in a heatmap
    figure;
    sample_id_order = [405,406];
    sample_order = [1,2];

    channel = p;
    if ndims(breakout_norm)==4
	choice = squeeze(breakout_num(:,:,:,channel));
    else
       choice = breakout_num;
    end
    %choice = squeeze(breakout_norm(:,:,:,channel));
    %choice(isnan(choice))=0;
    for h = 1:3
        hemi=h;
        if hemi==3
            img = choice(:,:,sample_order);
            img = squeeze(mean(img,2,'omitnan'));
        else
            img = squeeze(choice(:,hemi,sample_order));
        end
        %clims = [0 1000000];
        %imagesc(img,clims);
        imagesc(img);
        colormap(colorize_asymmetric(get(gca,'clim')));
        set(gca,'ColorScale','log');
        if hemi==1
            hemi_txt = 'Left Hemisphere, ';
        elseif hemi==2
            hemi_txt = 'Right Hemisphere, ';
        elseif hemi==3
            hemi_txt = 'Combined Hemisphere, ';
        end

        channel_txt = [probability_channels{p} ' Cell Count '];
        title([hemi_txt channel_txt 'Aggregated regions']);

        title([hemi_txt channel_txt 'Aggregated regions']);

        colorbar;
        xlabel('Sample #');
        ylabel('Brain region');
        set(gca,'box','off','tickdir','out');
        hold on;

        set(gca,'ytick',1:1:length(breakout_region_acronyms));
        set(gca,'Yticklabel',breakout_region_acronyms);
        set(gca,'xtick',1:1:length(sample_id_order));
        set(gca,'xticklabel',sample_id_order,'xticklabelrotation',90);
        set(gcf,'Position',[100 100 800 800])
        saveas(gcf,['../Heatmap_CellCount_' probability_channels{p} '_' hemi_txt '.png'])
        close
       
    end
end
