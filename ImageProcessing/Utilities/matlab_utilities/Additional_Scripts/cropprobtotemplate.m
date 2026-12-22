myimg=niftiread("Probabilities_3.nii");
myimginfo=niftiinfo("Probabilities_3.nii");
padimg=myimg(:,1:160,:);%(182:end,1:160,:126:end);%for398,401(:,1:153,:);%for396/7,400
myimginfo.ImageSize=[size(padimg),1];
myimginfo.raw.dim(2:4)=[size(padimg)];
niftiwrite(padimg,"Probabilities_3_crop.nii",myimginfo);